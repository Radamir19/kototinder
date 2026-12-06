import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kototinder/atlas_controller.dart';
import 'package:kototinder/data/cats.dart';
import 'package:kototinder/data/models.dart';
import 'package:kototinder/main.dart';
import 'package:kototinder/ui/profile.dart';

class ScriptedApi extends CatApi {
  ScriptedApi()
    : super(MockClient((_) async => http.Response('[]', 200)), key: 'fixture');
  final bytes = File('assets/field_notes/ragd.webp').readAsBytesSync();
  final names = ['Abyssinian', 'Bengal', 'Ragdoll', 'British Shorthair'];
  var cards = 0, photos = 0;
  String? forcedId;
  Trouble? cardFailure, photoFailure, catalogFailure;
  Completer<List<Breed>>? pendingCatalog;
  Breed makeBreed(String name) => Breed.fromJson({
    'name': name,
    'id': name,
    'description': 'Description of $name',
    'origin': 'Egypt',
    'life_span': '10-15',
    'weight': {'metric': '3 - 5'},
    'temperament': 'Playful',
    'energy_level': 3,
  })!;
  @override
  Future<CatRecord> nextCat() async {
    if (cardFailure case final f?) throw AtlasError(f);
    final i = cards++;
    return CatRecord(
      id: forcedId ?? '$i',
      breed: makeBreed(names[i % names.length]),
      image: Uri.https('photos.example', '/$i.png'),
    );
  }

  @override
  Future<Uint8List> photo(CatRecord record) async {
    photos++;
    if (photoFailure case final f?) throw AtlasError(f);
    return bytes;
  }

  @override
  Future<List<Breed>> breeds() async {
    if (catalogFailure case final f?) throw AtlasError(f);
    return pendingCatalog?.future ?? names.map(makeBreed).toList();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Finder id(String value) => find.byKey(ValueKey(value));
  late ScriptedApi api;
  late AtlasController atlas;
  setUp(() {
    api = ScriptedApi();
    atlas = AtlasController(api);
  });
  Future<void> start(WidgetTester t, {Size size = const Size(390, 844)}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(AtlasApp(controller: atlas));
    await t.pumpAndSettle();
  }

  testWidgets(
    'Buttons and swipes count once and keep the same cat across navigation',
    (t) async {
      await start(t);
      expect(find.text('Abyssinian'), findsOneWidget);
      final original = atlas.cat;
      await t.tap(id('cat_card'));
      await t.pumpAndSettle();
      expect(find.text('Description of Abyssinian'), findsOneWidget);
      expect(api.cards, 1);
      expect(atlas.cat, same(original));
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.tap(id('like_button'));
      await t.tap(id('like_button'));
      await t.pumpAndSettle();
      expect(atlas.likes, 1);
      expect(api.cards, 2);
      expect(find.text('Bengal'), findsOneWidget);
      await t.drag(id('cat_card'), const Offset(-140, 0));
      await t.pumpAndSettle();
      expect(atlas.likes, 1);
      expect(api.cards, 3);
      await t.drag(id('cat_card'), const Offset(145, 0));
      await t.pumpAndSettle();
      expect(atlas.likes, 2);
      expect(api.cards, 4);
      await t.tap(id('dislike_button'));
      await t.pumpAndSettle();
      expect(atlas.likes, 2);
      expect(api.cards, 5);
      await t.drag(id('cat_card'), const Offset(25, 2));
      await t.pumpAndSettle();
      expect(api.cards, 5);
      await t.tap(id('breeds_tab'));
      await t.pumpAndSettle();
      await t.tap(find.text('Ragdoll'));
      await t.pumpAndSettle();
      expect(find.text('Description of Ragdoll'), findsOneWidget);
      expect(find.text('Паспорт породы'), findsOneWidget);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.tap(find.text('Коты'));
      await t.pumpAndSettle();
      expect(find.text('Abyssinian'), findsOneWidget);
      expect(atlas.likes, 2);
    },
  );
  testWidgets(
    'At startup and between cats, recovery preserves the accepted like and retries the same photo',
    (t) async {
      api.cardFailure = Trouble.connection;
      await start(t);
      expect(find.text('Нет связи'), findsOneWidget);
      api.cardFailure = null;
      await t.tap(id('retry_button'));
      await t.pumpAndSettle();
      api.photoFailure = Trouble.photo;
      await t.tap(id('like_button'));
      await t.pumpAndSettle();
      expect(find.text('Фото не открылось'), findsOneWidget);
      expect(atlas.likes, 1);
      expect(api.cards, 2);
      api.photoFailure = null;
      await t.tap(id('retry_button'));
      await t.pumpAndSettle();
      expect(atlas.cat?.record.breed.name, 'Bengal');
      expect(api.cards, 2);
      expect(atlas.likes, 1);
    },
  );
  testWidgets(
    'A catalog refresh error preserves loaded breeds and a pending request can outlive the screen',
    (t) async {
      await start(t);
      await t.tap(id('breeds_tab'));
      await t.pumpAndSettle();
      api.catalogFailure = Trouble.connection;
      await t.tap(find.byTooltip('Обновить каталог'));
      await t.pumpAndSettle();
      expect(find.text('Нет связи'), findsOneWidget);
      expect(find.text('Bengal'), findsOneWidget);
      api.catalogFailure = null;
      api.pendingCatalog = Completer();
      await t.tap(id('retry_button'));
      await t.pump();
      await t.tap(find.text('Коты'));
      await t.pump();
      await t.pumpWidget(const SizedBox());
      api.pendingCatalog!.complete([api.makeBreed('Bengal')]);
      await t.pump();
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('Narrow screen fits large text and actions remain reachable', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await start(t, size: const Size(320, 600));
    await t.scrollUntilVisible(
      id('like_button'),
      130,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(id('like_button'));
    await t.pumpAndSettle();
    expect(atlas.likes, 1);
    expect(t.takeException(), isNull);
  });
  test(
    'The packaged collection opens without a key and covers four distinct breeds',
    () async {
      final api = CatApi(
        MockClient((_) async => throw StateError('unexpected network request')),
        key: '',
      );
      final collection = AtlasController(api);
      addTearDown(collection.dispose);
      await collection.start();
      await collection.loadCatalog();
      expect(collection.offline, isTrue);
      expect(collection.catalog.length, 4);
      final seen = <String>{};
      for (var i = 0; i < 4; i++) {
        final shown = collection.cat!;
        expect(shown.bytes, isNotEmpty);
        expect(shown.record.credit, isNotEmpty);
        expect(seen.add(shown.record.id), isTrue);
        await collection.vote(shown, like: true);
      }
      expect(collection.likes, 4);
      expect(collection.cat!.record.id, isNot(seen.last));
    },
  );
  test(
    'A pending live catalog cannot overwrite a different data source',
    () async {
      api.pendingCatalog = Completer();
      final old = atlas.loadCatalog();
      atlas.selectSource(useNotes: true, catalogOpen: true);
      api.pendingCatalog!.complete([api.makeBreed('Stale live data')]);
      await old;
      await Future<void>.delayed(Duration.zero);
      expect(atlas.catalog.any((b) => b.name == 'Stale live data'), isFalse);
      atlas.dispose();
    },
  );
  test('Repeating a photo from the API never charges twice', () async {
    await atlas.start();
    api.forcedId = atlas.cat!.record.id;
    await atlas.vote(atlas.cat!, like: true);
    expect(atlas.feedError, Trouble.repeat);
    expect(atlas.likes, 1);
    api.forcedId = null;
    await atlas.retryFeed();
    expect(atlas.cat, isNotNull);
    expect(atlas.likes, 1);
    atlas.dispose();
  });

  testWidgets('A user can correct an API key from the access error', (t) async {
    api.cardFailure = Trouble.access;
    await start(t);
    await t.tap(find.text('Настроить доступ'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'sample-for-test');
    api.cardFailure = null;
    await t.tap(find.text('Открыть TheCatAPI'));
    await t.pumpAndSettle();
    expect(api.key, 'sample-for-test');
    expect(find.text('Abyssinian'), findsOneWidget);
    expect(atlas.offline, isFalse);
  });

  testWidgets(
    'A permanently unavailable photo can be skipped without another like',
    (t) async {
      await start(t);
      api.photoFailure = Trouble.photo;
      await t.tap(id('like_button'));
      await t.pumpAndSettle();
      expect(atlas.likes, 1);
      expect(api.cards, 2);
      api.photoFailure = null;
      await t.tap(find.text('Другой кот'));
      await t.pumpAndSettle();
      expect(find.text('Ragdoll'), findsOneWidget);
      expect(api.cards, 3);
      expect(atlas.likes, 1);
      expect(atlas.canSkipPhoto, isFalse);
    },
  );

  testWidgets(
    'The breed catalog picks four traits and the cat keeps its full profile',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(600, 2200);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final breed = api.makeBreed('Bengal');
      await t.pumpWidget(MaterialApp(home: BreedProfile(breed)));
      expect(find.text('Родина'), findsOneWidget);
      expect(find.text('Продолжительность жизни'), findsOneWidget);
      expect(find.text('Вес'), findsOneWidget);
      expect(find.text('Активность'), findsOneWidget);
      expect(find.text('Темперамент'), findsNothing);
      final cat = CatCardData(
        CatRecord(
          id: '1',
          breed: breed,
          image: Uri.https('photos.example', '/1'),
        ),
        api.bytes,
      );
      await t.pumpWidget(MaterialApp(home: BreedProfile(breed, cat: cat)));
      expect(find.text('Темперамент'), findsOneWidget);
      expect(find.text('Playful'), findsOneWidget);
    },
  );
}
