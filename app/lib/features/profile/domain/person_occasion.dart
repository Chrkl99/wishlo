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

  int daysUntil(DateTime today) => date.daysUntilNext(today);
}

/// Nächste zuerst.
List<PersonOccasion> sortByNext(List<PersonOccasion> all, DateTime today) =>
    [...all]..sort((a, b) => a.daysUntil(today).compareTo(b.daysUntil(today)));
