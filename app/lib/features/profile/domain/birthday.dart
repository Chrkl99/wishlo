/// Geburtstag: Tag + Monat Pflicht, Jahr optional (SPEC).
class Birthday {
  const Birthday({required this.day, required this.month, this.year});

  final int day;
  final int month;
  final int? year;

  /// Gültiges Kalenderdatum? (29.02. nur mit Schaltjahr bzw. ohne Jahr)
  static bool isValid(int day, int month, [int? year]) {
    if (month < 1 || month > 12 || day < 1) return false;
    final y = year ?? 2000; // Schaltjahr, damit 29.02. ohne Jahr erlaubt ist
    final daysInMonth = DateTime.utc(y, month + 1, 0).day;
    return day <= daysInMonth;
  }

  bool get valid => isValid(day, month, year);

  /// Alter in ganzen Jahren am Tag [today]; null ohne Geburtsjahr.
  int? ageOn(DateTime today) {
    final y = year;
    if (y == null) return null;
    var age = today.year - y;
    if (today.month < month || (today.month == month && today.day < day)) {
      age--;
    }
    return age;
  }

  /// Tage bis zum nächsten Geburtstag (0 = heute). 29.02. zählt in
  /// Nicht-Schaltjahren am 28.02.
  int daysUntilNext(DateTime today) {
    final start = DateTime.utc(today.year, today.month, today.day);
    DateTime occurrence(int y) {
      final d = (month == 2 && day == 29 && !_isLeap(y)) ? 28 : day;
      return DateTime.utc(y, month, d);
    }

    var next = occurrence(today.year);
    if (next.isBefore(start)) next = occurrence(today.year + 1);
    return next.difference(start).inDays;
  }

  static bool _isLeap(int y) => (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;

  @override
  bool operator ==(Object other) =>
      other is Birthday &&
      other.day == day &&
      other.month == month &&
      other.year == year;

  @override
  int get hashCode => Object.hash(day, month, year);
}
