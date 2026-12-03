import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kototinder/data/cats.dart';
import 'package:kototinder/data/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const base = 'https://test.example/prefix/v1/';
  const record = {
    'id': 'same-cat',
    'url': 'https://photos.example/1.webp',
    'breeds': [
      {'id': 'abys', 'name': 'Abyssinian'},
    ],
  };
  const breed = {
    'id': 'abys',
    'name': 'Abyssinian',
    'origin': 'Egypt',
    'affection_level': 5,
    'weight': {'metric': '3 - 5'},
  };
  Matcher trouble(Trouble expected) =>
      throwsA(isA<AtlasError>().having((e) => e.trouble, 'причина', expected));
  final bytes = File('assets/field_notes/abys.webp').readAsBytesSync();
  test('Honours prefixed API URL and sends the key only to the API', () async {
    final calls = <http.Request>[];
    final api = CatApi(
      MockClient((request) async {
        calls.add(request);
        if (request.url.host == 'photos.example') {
          return http.Response.bytes(bytes, 200);
        }
        return http.Response(
          jsonEncode(request.url.path.endsWith('/breeds') ? [breed] : [record]),
          200,
        );
      }),
      baseUrl: base,
      key: 'test-fixture',
    );
    final cat = await api.nextCat();
    expect((await api.photo(cat)).length, bytes.length);
    final breeds = await api.breeds();
    expect(breeds.single.ratings.single.value, 5);
    expect(breeds.single.facts.last.value, '3 - 5 кг');
    expect(calls[0].url.path, '/prefix/v1/images/search');
    expect(calls[0].url.queryParameters['has_breeds'], '1');
    expect(calls[2].url.path, '/prefix/v1/breeds');
    expect(calls[0].headers['x-api-key'], 'test-fixture');
    expect(calls[1].headers.containsKey('x-api-key'), false);
    expect(calls[2].headers['x-api-key'], 'test-fixture');
  });
  for (final entry in [
    ('forbidden', '{}', 403, Trouble.access),
    ('unauthorized', '{}', 401, Trouble.access),
    ('server', '{}', 500, Trouble.server),
    ('empty list', '[]', 200, Trouble.empty),
    ('empty body', '', 200, Trouble.empty),
    ('malformed', '{', 200, Trouble.format),
    ('unexpected shape', '{}', 200, Trouble.format),
    (
      'missing breed',
      '[{"id":"x","url":"https://photo.example/cat","breeds":[]}]',
      200,
      Trouble.breed,
    ),
    (
      'missing photo',
      '[{"id":"x","breeds":[{"name":"Rex"}]}]',
      200,
      Trouble.photo,
    ),
  ]) {
    test('Readable failure for ${entry.$1}', () async {
      final api = CatApi(
        MockClient((_) async => http.Response(entry.$2, entry.$3)),
        baseUrl: base,
      );
      await expectLater(api.nextCat(), trouble(entry.$4));
    });
  }
  test('Timeout and network drop have distinct outcomes', () async {
    final wait = Completer<http.Response>();
    final slow = CatApi(
      MockClient((_) => wait.future),
      deadline: const Duration(milliseconds: 20),
    );
    await expectLater(slow.nextCat(), trouble(Trouble.timeout));
    wait.complete(http.Response('[]', 200));
    final down = CatApi(
      MockClient((_) async => throw http.ClientException('offline')),
    );
    await expectLater(down.breeds(), trouble(Trouble.connection));
  });
  test('Unavailable or corrupt photo is retryable', () async {
    final cat = CatRecord(
      id: 'x',
      image: Uri.https('photo.example', '/image'),
      breed: Breed.fromJson(breed)!,
    );
    for (final status in [503, 200]) {
      final api = CatApi(
        MockClient((_) async => http.Response('not a photo', status)),
      );
      await expectLater(api.photo(cat), trouble(Trouble.photo));
    }
  });
  test(
    'Malformed catalog and insecure configurations surface errors',
    () async {
      final api = CatApi(MockClient((_) async => http.Response('[{}]', 200)));
      await expectLater(api.breeds(), trouble(Trouble.format));
      final insecure = CatApi(api.client, baseUrl: 'http://example.test/v1');
      await expectLater(insecure.nextCat(), trouble(Trouble.config));
    },
  );
}
