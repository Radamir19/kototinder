import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'models.dart';

const defaultApiUrl = 'https://api.thecatapi.com/v1';
const configuredUrl = String.fromEnvironment(
  'CAT_API_BASE_URL',
  defaultValue: defaultApiUrl,
);
const configuredKey = String.fromEnvironment('CAT_API_KEY');

abstract interface class CatSource {
  Future<CatRecord> nextCat();
  Future<Uint8List> photo(CatRecord record);
  Future<List<Breed>> breeds();
}

class CatApi implements CatSource {
  CatApi(
    this.client, {
    this.baseUrl = configuredUrl,
    this.key = configuredKey,
    this.deadline = const Duration(seconds: 10),
  });
  final http.Client client;
  final String baseUrl;
  String key;
  final Duration deadline;

  bool get needsApiKey =>
      key.trim().isEmpty &&
      Uri.tryParse(baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')) ==
          Uri.parse(defaultApiUrl);

  Uri _endpoint(String path, [Map<String, String>? query]) {
    final base = Uri.tryParse(baseUrl.trim());
    if (base == null ||
        base.scheme != 'https' ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment) {
      throw const AtlasError(Trouble.config);
    }
    return base.replace(
      pathSegments: [
        ...base.pathSegments.where((s) => s.isNotEmpty),
        ...path.split('/'),
      ],
      queryParameters: query,
    );
  }

  Future<Uint8List> _get(Uri url, {required bool image}) async {
    final abort = Completer<void>();
    final token = key.trim();
    if (!image && (needsApiKey || RegExp(r'[^!-~]').hasMatch(token))) {
      throw const AtlasError(Trouble.access);
    }

    Future<Uint8List> read(Uri target, int redirectsLeft) async {
      final request = http.AbortableRequest(
        'GET',
        target,
        abortTrigger: abort.future,
      )..followRedirects = false;
      if (!image) {
        request.headers['accept'] = 'application/json';
        if (token.isNotEmpty) request.headers['x-api-key'] = token;
      }
      final response = await client.send(request);
      final status = response.statusCode;
      if (status >= 200 && status < 300) return response.stream.toBytes();
      await response.stream.listen(null).cancel();
      if (image) {
        final location = response.headers['location'];
        if (redirectsLeft > 0 &&
            const {301, 302, 303, 307, 308}.contains(status) &&
            location != null &&
            location.isNotEmpty) {
          final relative = Uri.tryParse(location);
          final next = relative == null ? null : target.resolveUri(relative);
          if (next != null &&
              next.scheme == 'https' &&
              next.host.isNotEmpty &&
              next.userInfo.isEmpty) {
            return read(next, redirectsLeft - 1);
          }
        }
        throw const AtlasError(Trouble.photo);
      }
      if (status == 401 || status == 403) {
        throw const AtlasError(Trouble.access);
      }
      throw const AtlasError(Trouble.server);
    }

    try {
      return await read(url, 5).timeout(deadline);
    } on TimeoutException {
      abort.complete();
      throw const AtlasError(Trouble.timeout);
    } on http.ClientException {
      throw const AtlasError(Trouble.connection);
    } on IOException {
      throw const AtlasError(Trouble.connection);
    }
  }

  Future<List<dynamic>> _list(String path, [Map<String, String>? query]) async {
    final bytes = await _get(_endpoint(path, query), image: false);
    if (bytes.isEmpty) throw const AtlasError(Trouble.empty);
    try {
      final data = jsonDecode(utf8.decode(bytes));
      if (data is! List) throw const AtlasError(Trouble.format);
      if (data.isEmpty) throw const AtlasError(Trouble.empty);
      return data;
    } on FormatException {
      throw const AtlasError(Trouble.format);
    }
  }

  @override
  Future<CatRecord> nextCat() async {
    final items = await _list('images/search', {
      'has_breeds': '1',
      'limit': '1',
    });
    final data = items.first;
    if (data is! Json) throw const AtlasError(Trouble.format);
    final raw = data['breeds'];
    final breed = raw is List
        ? raw
              .whereType<Json>()
              .map(Breed.fromJson)
              .whereType<Breed>()
              .firstOrNull
        : null;
    if (breed == null) throw const AtlasError(Trouble.breed);
    final url = Uri.tryParse(data['url'] is String ? data['url'] : '');
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty) {
      throw const AtlasError(Trouble.photo);
    }
    return CatRecord(
      id: data['id']?.toString() ?? url.toString(),
      breed: breed,
      image: url,
    );
  }

  @override
  Future<Uint8List> photo(CatRecord record) async {
    final bytes = await _get(record.image, image: true);
    if (bytes.isEmpty) throw const AtlasError(Trouble.photo);
    try {
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 1,
        targetHeight: 1,
      );
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
        return bytes;
      } finally {
        codec.dispose();
      }
    } on Exception {
      throw const AtlasError(Trouble.photo);
    }
  }

  @override
  Future<List<Breed>> breeds() async {
    final list = await _list('breeds', {'limit': '100'});
    final result = list
        .whereType<Json>()
        .map(Breed.fromJson)
        .whereType<Breed>()
        .toList();
    if (result.isEmpty) throw const AtlasError(Trouble.format);
    result.sort((a, b) => a.name.compareTo(b.name));
    return result;
  }
}

class FieldNotes implements CatSource {
  Future<List<CatRecord>>? _cache;
  final _deck = <CatRecord>[];
  final _random = Random();
  String? _lastId;

  Future<List<CatRecord>> _records() => _cache ??= _load();
  Future<List<CatRecord>> _load() async {
    final rows =
        jsonDecode(await rootBundle.loadString('assets/field_notes/index.json'))
            as List;
    return rows.cast<Json>().map((row) {
      final breed = Breed.fromJson(row['breed'] as Json);
      if (breed == null) throw const AtlasError(Trouble.format);
      return CatRecord(
        id: breed.id,
        breed: breed,
        image: Uri.parse(row['asset']),
        credit: row['credit'],
        photoSource: (
          label: 'Wikimedia Commons',
          url: Uri.parse(row['source']),
        ),
        license: (
          label: row['license'] as String,
          url: Uri.parse(row['licenseUrl']),
        ),
      );
    }).toList();
  }

  @override
  Future<CatRecord> nextCat() async {
    final records = await _records();
    if (_deck.isEmpty) {
      _deck.addAll(records);
      _deck.shuffle(_random);
      if (_deck.length > 1 && _deck.last.id == _lastId) {
        _deck.insert(0, _deck.removeLast());
      }
    }
    final result = _deck.removeLast();
    _lastId = result.id;
    return result;
  }

  @override
  Future<Uint8List> photo(CatRecord record) async {
    final data = await rootBundle.load(record.image.path);
    return Uint8List.sublistView(data);
  }

  @override
  Future<List<Breed>> breeds() async =>
      (await _records()).map((c) => c.breed).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
}
