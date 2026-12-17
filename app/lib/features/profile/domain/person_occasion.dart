import 'birthday.dart';

/// Wiederkehrender Anlass im Abschnitt "Für Freunde": Geburtstage von
/// Freunden (automatisch) und selbst eingetragene Anlässe (z. B. Hochzeitstag
/// der Eltern). Nur der Eintragende sieht seine eigenen Anlässe.
class PersonOccasion {
  const PersonOccasion({
    required this.id,
    required this.name,
    required this.date,
    this.title,
    this.profileId,
    this.avatarPreset,
    this.isBirthday = false,
    this.isCustom = false,
    this.yearly = true,
    this.year,
    this.listId,
  });

  factory PersonOccasion.fromJson(Map<String, dynamic> j) => PersonOccasion(
    id: j['id'] as String,
    name: j['name'] as String,
    title: j['title'] as String?,
    profileId: j['profile_id'] as String?,
    avatarPreset: j['avatar_preset'] as String?,
    date: Birthday(day: j['day'] as int, month: j['month'] as int),
    isBirthday: j['kind'] == 'birthday',
    isCustom: j['is_custom'] as bool? ?? false,
    yearly: j['yearly'] as bool? ?? true,
    year: j['year'] as int?,
    listId: j['list_id'] as String?,
  );

  final String id;

  /// Für wen (Freund oder frei eingegebener Name).
  final String name;

  /// Eigener Titel; null bei Geburtstagen.
  final String? title;

  /// Gesetzt, wenn die Person in der App ist.
  final String? profileId;
  final String? avatarPreset;

  /// Tag und Monat; wiederholt sich jährlich.
  final Birthday date;
  final bool isBirthday;

  /// Selbst eingetragen (löschbar).
  final bool isCustom;

  /// Geburtstag, Hochzeitstag: jedes Jahr. Hochzeit: einmal ([year]).
  final bool yearly;
  final int? year;

  /// Verknüpfte Wunschliste (z. B. Hochzeitsliste eines Freundes).
  final String? listId;

  int daysUntil(DateTime today) {
    if (yearly || year == null) return date.daysUntilNext(today);
    final start = DateTime.utc(today.year, today.month, today.day);
    return DateTime.utc(year!, date.month, date.day).difference(start).inDays;
  }

  /// Einmalige Anlässe verschwinden, wenn sie vorbei sind.
  bool isPast(DateTime today) => daysUntil(today) < 0;
}

/// Nächste zuerst; vergangene einmalige Anlässe fallen raus.
List<PersonOccasion> sortByNext(List<PersonOccasion> all, DateTime today) => [
  for (final o in all)
    if (!o.isPast(today)) o,
]..sort((a, b) => a.daysUntil(today).compareTo(b.daysUntil(today)));
