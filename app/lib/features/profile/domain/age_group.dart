import 'birthday.dart';

/// Alterskategorien für Kinderprofile. Die Datenbank berechnet den
/// verbindlichen Wert (`app.age_group_for`); diese Kopie dient nur der Vorschau.
enum AgeGroup {
  age0to2('age_0_2', 0, 2),
  age3to5('age_3_5', 3, 5),
  age6to9('age_6_9', 6, 9),
  age10to13('age_10_13', 10, 13),
  age14to17('age_14_17', 14, 17);

  const AgeGroup(this.dbValue, this.minAge, this.maxAge);

  final String dbValue;
  final int minAge;
  final int maxAge;

  static AgeGroup? fromDb(String? value) {
    for (final g in values) {
      if (g.dbValue == value) return g;
    }
    return null;
  }

  static AgeGroup? forAge(int? age) {
    if (age == null) return null;
    for (final g in values) {
      if (age >= g.minAge && age <= g.maxAge) return g;
    }
    return null;
  }

  static AgeGroup? forBirthday(Birthday birthday, DateTime today) =>
      forAge(birthday.ageOn(today));
}
