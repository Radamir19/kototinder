import 'package:flutter/material.dart';
import '../atlas_controller.dart';
import '../data/models.dart';
import 'states.dart';
import 'style.dart';

class Catalog extends StatefulWidget {
  const Catalog({
    required this.atlas,
    required this.onOpen,
    required this.onConnect,
    super.key,
  });
  final AtlasController atlas;
  final ValueChanged<Breed> onOpen;
  final VoidCallback onConnect;
  @override
  State<Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<Catalog> {
  final search = TextEditingController();
  String query = '';
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final atlas = widget.atlas;
    final breeds = atlas.catalog
        .where((b) => b.name.toLowerCase().contains(query.trim().toLowerCase()))
        .toList();
    return PageWidth(
      child: RefreshIndicator(
        onRefresh: () => atlas.loadCatalog(refresh: true),
        child: CustomScrollView(
          key: const PageStorageKey('catalog-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('Каталог пород', style: titleStyle(32)),
                        ),
                        IconButton(
                          tooltip: 'Обновить каталог',
                          icon: const Icon(Icons.refresh),
                          onPressed: atlas.catalogBusy
                              ? null
                              : () => atlas.loadCatalog(refresh: true),
                        ),
                      ],
                    ),
                    if (atlas.catalog.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: search,
                        onChanged: (s) => setState(() => query = s),
                        decoration: InputDecoration(
                          hintText: 'Найти породу',
                          filled: true,
                          fillColor: sheet,
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Очистить поиск',
                                  onPressed: () {
                                    search.clear();
                                    setState(() => query = '');
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: rule),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: ink),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (atlas.catalogError != null || atlas.catalog.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                sliver: SliverToBoxAdapter(
                  child: StatePanel(
                    loading: 'Открываем каталог…',
                    error: atlas.catalogError,
                    onRetry: () => atlas.loadCatalog(refresh: true),
                    onConnect: atlas.catalogError == Trouble.access
                        ? widget.onConnect
                        : null,
                  ),
                ),
              ),
            if (atlas.catalogBusy && atlas.catalog.isNotEmpty)
              const SliverToBoxAdapter(
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (atlas.catalog.isNotEmpty && breeds.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.all(24),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Совпадений нет. Попробуйте другое название.',
                    style: TextStyle(color: muted),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              sliver: SliverList.builder(
                itemCount: breeds.length,
                itemBuilder: (context, index) {
                  final b = breeds[index];
                  return Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 5,
                        ),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 54,
                            height: 54,
                            child: atlas.offline
                                ? Image.asset(
                                    'assets/field_notes/${b.id}.webp',
                                    fit: BoxFit.cover,
                                    cacheWidth: 140,
                                    excludeFromSemantics: true,
                                  )
                                : ColoredBox(
                                    color: sage,
                                    child: Center(
                                      child: ExcludeSemantics(
                                        child: Text(
                                          b.name.characters.first,
                                          style: titleStyle(27),
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        title: Text(b.name, style: titleStyle(22)),
                        subtitle: b.origin.isEmpty
                            ? null
                            : Text(
                                b.origin,
                                style: const TextStyle(color: muted),
                              ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: muted,
                        ),
                        onTap: () => widget.onOpen(b),
                      ),
                      const Divider(height: 1, color: rule),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
