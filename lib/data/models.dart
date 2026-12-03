import 'dart:typed_data';

typedef Json = Map<String, dynamic>;
typedef Fact = ({String label, String value});
typedef Rating = ({String label, int value});
typedef Reference = ({String label, Uri url});

enum Trouble {
  connection('Нет связи', 'Проверьте интернет и попробуйте ещё раз.'),
  timeout('Ответ задержался', 'Сервис не ответил вовремя. Попробуйте ещё раз.'),
  access(
    'Нужен ключ TheCatAPI',
    'Введите действующий учебный ключ и повторите запрос.',
  ),
  server(
    'Сервис недоступен',
    'Сервер не смог выполнить запрос. Попробуйте ещё раз.',
  ),
  empty(
    'Ничего не нашлось',
    'Сервис вернул пустой список. Можно запросить его ещё раз.',
  ),
  repeat(
    'Снова тот же кот',
    'Сервис прислал предыдущую карточку. Попробуйте запросить другую.',
  ),
  breed(
    'Порода неизвестна',
    'У этой карточки нет породы. Запросите следующего кота.',
  ),
  photo('Фото не открылось', 'Попробуйте загрузить этот снимок ещё раз.'),
  format(
    'Не удалось прочитать данные',
    'В ответе сервиса не хватает сведений для показа.',
  ),
  config(
    'Проверьте адрес сервиса',
    'Для API нужен корректный базовый адрес HTTPS.',
  );

  const Trouble(this.title, this.message);
  final String title;
  final String message;
}

class AtlasError implements Exception {
  const AtlasError(this.trouble);
  final Trouble trouble;
}

String? _text(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value.trim();
}

class Breed {
  Breed._(
    this.id,
    this.name,
    this.description,
    this.origin,
    this.facts,
    this.ratings,
    this.references,
  );

  final String id, name, description, origin;
  final List<Fact> facts;
  final List<Rating> ratings;
  final List<Reference> references;

  static const _scales = {
    'affection_level': 'Ласковость',
    'energy_level': 'Активность',
    'intelligence': 'Сообразительность',
    'adaptability': 'Адаптивность',
    'child_friendly': 'С детьми',
    'dog_friendly': 'С собаками',
    'cat_friendly': 'С кошками',
    'grooming': 'Потребность в уходе',
    'health_issues': 'Склонность к болезням',
    'shedding_level': 'Линька',
    'social_needs': 'Общительность',
    'stranger_friendly': 'С незнакомцами',
    'vocalisation': 'Разговорчивость',
  };
  static const _attributes = {
    'origin': 'Родина',
    'life_span': 'Продолжительность жизни',
    'breed_group': 'Группа',
    'weight': 'Вес',
    'temperament': 'Темперамент',
    'alt_names': 'Другие названия',
    'history': 'История',
    'bred_for': 'Назначение',
    'perfect_for': 'Кому подходит',
    'natural': 'Естественная порода',
    'rare': 'Редкая порода',
    'rex': 'Кудрявая шерсть',
    'hairless': 'Бесшёрстность',
    'hypoallergenic': 'Гипоаллергенность по данным API',
    'short_legs': 'Короткие лапы',
    'suppressed_tail': 'Короткий хвост',
    'indoor': 'Домашнее содержание',
    'experimental': 'Экспериментальная порода',
    'lap': 'Любит сидеть на руках',
  };
  static const _links = {
    'wikipedia_url': 'Википедия',
    'cfa_url': 'Cat Fanciers’ Association',
    'vcahospitals_url': 'VCA Animal Hospitals',
    'vetstreet_url': 'Vetstreet',
  };
  static const _technical = {
    'id',
    'name',
    'description',
    'image',
    'reference_image_id',
    'country_code',
    'country_codes',
    'species_id',
    'created_at',
    'updated_at',
  };

  static Breed? fromJson(Json data) {
    final name = _text(data['name']);
    if (name == null) return null;
    final facts = <Fact>[];
    final ratings = <Rating>[];
    final references = <Reference>[];
    for (final entry in _attributes.entries) {
      final raw = data[entry.key];
      String? value;
      if (entry.key == 'weight' && raw is Map) {
        final metric = _text(raw['metric']);
        if (metric != null) value = '$metric кг';
      } else if (raw is bool || raw == 0 || raw == 1) {
        value = raw == true || raw == 1 ? 'Да' : 'Нет';
      } else {
        value = _text(raw);
        if (value != null &&
            entry.key == 'life_span' &&
            !RegExp('[a-zа-я]', caseSensitive: false).hasMatch(value)) {
          value = '$value лет';
        }
      }
      if (value != null) facts.add((label: entry.value, value: value));
    }
    for (final entry in _scales.entries) {
      final n = int.tryParse('${data[entry.key]}');
      if (n != null && n >= 1 && n <= 5) {
        ratings.add((label: entry.value, value: n));
      }
    }
    for (final entry in _links.entries) {
      final url = Uri.tryParse(_text(data[entry.key]) ?? '');
      if (url != null && url.scheme == 'https' && url.host.isNotEmpty) {
        references.add((label: entry.value, url: url));
      }
    }
    for (final entry in data.entries) {
      if (_technical.contains(entry.key) ||
          _attributes.containsKey(entry.key) ||
          _scales.containsKey(entry.key) ||
          _links.containsKey(entry.key)) {
        continue;
      }
      final value = entry.value;
      if (value is String && value.trim().isNotEmpty ||
          value is num ||
          value is bool) {
        facts.add((label: entry.key.replaceAll('_', ' '), value: '$value'));
      }
    }
    return Breed._(
      _text(data['id']) ?? name,
      name,
      _text(data['description']) ?? '',
      _text(data['origin']) ?? '',
      facts,
      ratings,
      references,
    );
  }
}

class CatRecord {
  const CatRecord({
    required this.id,
    required this.breed,
    required this.image,
    this.credit,
    this.photoSource,
    this.license,
  });
  final String id;
  final Breed breed;
  final Uri image;
  final String? credit;
  final Reference? photoSource, license;
}

class CatCardData {
  const CatCardData(this.record, this.bytes);
  final CatRecord record;
  final Uint8List bytes;
}
