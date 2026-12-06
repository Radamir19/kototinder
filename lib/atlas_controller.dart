import 'dart:async';
import 'package:flutter/foundation.dart';
import 'data/cats.dart';
import 'data/models.dart';

class AtlasController extends ChangeNotifier {
  AtlasController(this.api) : offline = api.needsApiKey;

  final CatApi api;
  final FieldNotes _notes = FieldNotes();
  bool offline;
  CatSource get _source => offline ? _notes : api;
  bool get canSkipPhoto => feedError != null && _photoToRetry != null;

  CatCardData? cat;
  CatRecord? _photoToRetry;
  String? _lastCard;
  List<Breed> catalog = const [];
  Trouble? feedError, catalogError;
  bool feedBusy = false, catalogBusy = false;
  int likes = 0;
  int _revision = 0;
  bool _closed = false;
  bool _current(int revision) => !_closed && revision == _revision;

  Future<void> start() => _loadCard();

  Future<void> vote(CatCardData shown, {required bool like}) async {
    if (_closed || feedBusy || !identical(shown, cat)) return;
    if (like) likes++;
    _photoToRetry = null;
    await _loadCard(afterVote: true);
  }

  Future<void> retryFeed() => _loadCard();

  Future<void> skipFailedPhoto() async {
    final failed = _photoToRetry;
    if (failed == null || !canSkipPhoto) return;
    _photoToRetry = null;
    await _loadCard(skipId: failed.id);
  }

  Future<void> _loadCard({bool afterVote = false, String? skipId}) async {
    if (feedBusy || _closed) return;
    final revision = _revision;
    final source = _source;
    final animation = afterVote
        ? Future<void>.delayed(const Duration(milliseconds: 320))
        : null;
    cat = null;
    feedBusy = true;
    feedError = null;
    notifyListeners();
    try {
      var record = _photoToRetry ?? await source.nextCat();
      if (!_current(revision)) return;
      if (record.id == _lastCard || record.id == skipId) {
        record = await source.nextCat();
        if (record.id == _lastCard || record.id == skipId) {
          throw const AtlasError(Trouble.repeat);
        }
      }
      if (!_current(revision)) return;
      _photoToRetry = record;
      final bytes = await source.photo(record);
      if (animation != null) await animation;
      if (!_current(revision)) return;
      cat = CatCardData(record, bytes);
      _lastCard = record.id;
      _photoToRetry = null;
    } on AtlasError catch (error) {
      if (_current(revision)) feedError = error.trouble;
    } finally {
      if (_current(revision)) {
        feedBusy = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadCatalog({bool refresh = false}) async {
    if (_closed || catalogBusy || (!refresh && catalog.isNotEmpty)) return;
    final revision = _revision;
    catalogBusy = true;
    catalogError = null;
    notifyListeners();
    try {
      final breeds = await _source.breeds();
      if (_current(revision)) catalog = breeds;
    } on AtlasError catch (error) {
      if (_current(revision)) catalogError = error.trouble;
    } finally {
      if (_current(revision)) {
        catalogBusy = false;
        notifyListeners();
      }
    }
  }

  void selectSource({
    required bool useNotes,
    String? key,
    required bool catalogOpen,
  }) {
    _revision++;
    if (key != null) api.key = key.trim();
    if (offline != useNotes) {
      catalog = const [];
      _lastCard = null;
    }
    offline = useNotes;
    cat = null;
    _photoToRetry = null;
    feedError = catalogError = null;
    feedBusy = catalogBusy = false;
    unawaited(start());
    if (catalogOpen) unawaited(loadCatalog(refresh: true));
  }

  @override
  void dispose() {
    _closed = true;
    api.client.close();
    super.dispose();
  }
}
