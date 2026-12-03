import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/models.dart';
import 'feed.dart';
import 'style.dart';

class BreedProfile extends StatelessWidget {
  const BreedProfile(this.breed, {this.cat, super.key});
  final Breed breed;
  final CatCardData? cat;

  @override
  Widget build(BuildContext context) {
    final photo = cat;
    final highlights = breed.facts
        .where(
          (f) => {
            'Родина',
            'Продолжительность жизни',
            'Группа',
            'Вес',
            'Темперамент',
          }.contains(f.label),
        )
        .take(4)
        .toList();
    final rest = breed.facts.where((f) => !highlights.contains(f)).toList();
    final source = photo?.record;
    return Scaffold(
      appBar: AppBar(
        title: Text(photo == null ? 'Профиль породы' : 'Профиль кота'),
        centerTitle: false,
      ),
      body: SafeArea(
        top: false,
        child: PageWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              if (photo != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Hero(
                    tag: 'cat-photo-${photo.record.id}',
                    child: CatPhoto(
                      photo,
                      height: (MediaQuery.sizeOf(context).width * .77).clamp(
                        210,
                        390,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],
              Text(breed.name, style: titleStyle(38)),
              const SizedBox(height: 12),
              Text(
                breed.description.isEmpty
                    ? 'У источника пока нет описания этой породы.'
                    : breed.description,
                style: const TextStyle(fontSize: 16, height: 1.55, color: ink),
              ),
              if (highlights.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text('Паспорт породы', style: titleStyle(25)),
                const SizedBox(height: 10),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: sage,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        for (var i = 0; i < highlights.length; i++) ...[
                          _FactRow(highlights[i]),
                          if (i + 1 < highlights.length)
                            const Divider(height: 1, color: rule),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
              if (breed.ratings.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text('Характер и уход', style: titleStyle(25)),
                const SizedBox(height: 8),
                for (final item in breed.ratings) _RatingRow(item),
              ],
              if (rest.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text('Подробнее о породе', style: titleStyle(25)),
                for (final item in rest) ...[
                  _FactRow(item),
                  const Divider(height: 1, color: rule),
                ],
              ],
              if (breed.references.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: breed.references
                      .map((link) => _SourceLink(link))
                      .toList(),
                ),
              ],
              if (source?.credit != null) ...[
                const SizedBox(height: 22),
                const Divider(color: rule),
                Text(
                  'Фото: ${source?.credit}',
                  style: const TextStyle(color: muted, fontSize: 13),
                ),
                Wrap(
                  children: [
                    if (source?.photoSource case final link?) _SourceLink(link),
                    if (source?.license case final link?) _SourceLink(link),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow(this.item);
  final Fact item;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          item.label,
          style: const TextStyle(
            color: muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          item.value,
          style: const TextStyle(color: ink, height: 1.4, fontSize: 16),
        ),
      ],
    ),
  );
}

class _RatingRow extends StatelessWidget {
  const _RatingRow(this.item);
  final Rating item;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '${item.label}: ${item.value} из 5',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(item.label)),
          const SizedBox(width: 8),
          for (var i = 1; i <= 5; i++)
            Container(
              width: 12,
              height: 7,
              margin: const EdgeInsets.only(left: 3),
              decoration: BoxDecoration(
                color: i <= item.value ? ink : rule,
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          const SizedBox(width: 8),
          Text(
            '${item.value}/5',
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _SourceLink extends StatelessWidget {
  const _SourceLink(this.reference);
  final Reference reference;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () async {
      final messenger = ScaffoldMessenger.of(context);
      bool opened;
      try {
        opened = await launchUrl(
          reference.url,
          mode: LaunchMode.externalApplication,
        );
      } on Exception {
        opened = false;
      }
      if (!opened && messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Не удалось открыть ${reference.url.host}')),
        );
      }
    },
    icon: const Icon(Icons.open_in_new, size: 15),
    label: Text(reference.label),
  );
}
