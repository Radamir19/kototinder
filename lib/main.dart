import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'atlas_controller.dart';
import 'data/cats.dart';
import 'ui/catalog.dart';
import 'ui/feed.dart';
import 'ui/profile.dart';
import 'ui/states.dart';
import 'ui/style.dart';

void main() => runApp(const AtlasApp());

class AtlasApp extends StatelessWidget {
  const AtlasApp({this.controller, super.key});
  final AtlasController? controller;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Усатый атлас',
    debugShowCheckedModeBanner: false,
    theme: atlasTheme(),
    locale: const Locale('ru'),
    supportedLocales: const [Locale('ru')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: _Home(controller: controller),
  );
}

class _Home extends StatefulWidget {
  const _Home({this.controller});
  final AtlasController? controller;
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  late final AtlasController atlas;
  var tab = 0;
  @override
  void initState() {
    super.initState();
    atlas = widget.controller ?? AtlasController(CatApi(http.Client()));
    unawaited(atlas.start());
  }

  @override
  void dispose() {
    atlas.dispose();
    super.dispose();
  }

  void _select(int value) {
    if (tab == value) return;
    setState(() => tab = value);
    if (value == 1) unawaited(atlas.loadCatalog());
  }

  Future<void> _source() async {
    final result = await sourceSheet(context, offline: atlas.offline);
    if (!mounted || result == null) return;
    atlas.selectSource(
      useNotes: result.offline,
      key: result.key,
      catalogOpen: tab == 1,
    );
  }

  void _open(BreedProfile page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: atlas,
    builder: (context, _) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: paper,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PageWidth(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/mark.png',
                          width: 44,
                          height: 44,
                          excludeFromSemantics: true,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('Усатый атлас', style: titleStyle(27)),
                      ),
                      const SizedBox(width: 6),
                      Marker(
                        'like_counter',
                        child: Semantics(
                          liveRegion: true,
                          label: 'Лайков: ${atlas.likes}',
                          excludeSemantics: true,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xfff6e5db),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.favorite,
                                    size: 17,
                                    color: rust,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${atlas.likes}',
                                    style: const TextStyle(
                                      color: rust,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              PageWidth(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _source,
                      style: TextButton.styleFrom(
                        foregroundColor: muted,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        minimumSize: const Size(0, 44),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(
                        atlas.offline
                            ? Icons.menu_book_outlined
                            : Icons.language_outlined,
                        size: 16,
                      ),
                      label: Text(
                        atlas.offline
                            ? 'Офлайн-подборка · Подключить API'
                            : 'TheCatAPI · Доступ',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: tab,
                  children: [
                    TickerMode(
                      enabled: tab == 0,
                      child: Feed(
                        atlas: atlas,
                        onOpen: (cat) =>
                            _open(BreedProfile(cat.record.breed, cat: cat)),
                        onConnect: _source,
                      ),
                    ),
                    TickerMode(
                      enabled: tab == 1,
                      child: Catalog(
                        key: ValueKey(atlas.offline),
                        atlas: atlas,
                        onOpen: (breed) => _open(BreedProfile(breed)),
                        onConnect: _source,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: rule)),
          ),
          child: NavigationBar(
            backgroundColor: paper,
            elevation: 0,
            indicatorColor: sage,
            height: 66,
            selectedIndex: tab,
            onDestinationSelected: _select,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.style_outlined),
                selectedIcon: Icon(Icons.style),
                label: 'Коты',
              ),
              Marker(
                'breeds_tab',
                child: NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book),
                  label: 'Породы',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
