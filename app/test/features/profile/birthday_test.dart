import 'package:flutter_test/flutter_test.dart';
import 'package:wishlo/features/profile/domain/age_group.dart';
import 'package:wishlo/features/profile/domain/birthday.dart';

void main() {
  group('Birthday', () {
    test('gültige und ungültige Daten', () {
      expect(Birthday.isValid(31, 1), isTrue);
      expect(Birthday.isValid(31, 4), isFalse);
      expect(Birthday.isValid(29, 2), isTrue, reason: 'ohne Jahr erlaubt');
      expect(Birthday.isValid(29, 2, 2024), isTrue);
      expect(Birthday.isValid(29, 2, 2023), isFalse);
      expect(Birthday.isValid(0, 5), isFalse);
      expect(Birthday.isValid(1, 13), isFalse);
    });

    test('Alter nur mit Jahr, Geburtstag noch nicht erreicht zählt nicht', () {
      final today = DateTime(2026, 12, 9);
      expect(const Birthday(day: 14, month: 1).ageOn(today), isNull);
      expect(const Birthday(day: 9, month: 12, year: 2016).ageOn(today), 10);
      expect(const Birthday(day: 10, month: 12, year: 2016).ageOn(today), 9);
    });

    test('Tage bis zum nächsten Geburtstag', () {
      final today = DateTime(2026, 12, 9);
      expect(const Birthday(day: 9, month: 12).daysUntilNext(today), 0);
      expect(const Birthday(day: 10, month: 12).daysUntilNext(today), 1);
      expect(const Birthday(day: 8, month: 12).daysUntilNext(today), 364);
      expect(const Birthday(day: 1, month: 1).daysUntilNext(today), 23);
    });

    test('29. Februar wird in Nicht-Schaltjahren am 28. gefeiert', () {
      expect(
        const Birthday(day: 29, month: 2).daysUntilNext(DateTime(2027, 2, 27)),
        1,
      );
      expect(
        const Birthday(day: 29, month: 2).daysUntilNext(DateTime(2028, 2, 27)),
        2,
      );
    });
  });

  group('AgeGroup', () {
    final today = DateTime(2026, 12, 9);

    test('Grenzen wie in der Datenbank (0–2, 3–5, 6–9, 10–13, 14–17)', () {
      expect(AgeGroup.forAge(0), AgeGroup.age0to2);
      expect(AgeGroup.forAge(2), AgeGroup.age0to2);
      expect(AgeGroup.forAge(3), AgeGroup.age3to5);
      expect(AgeGroup.forAge(9), AgeGroup.age6to9);
      expect(AgeGroup.forAge(13), AgeGroup.age10to13);
      expect(AgeGroup.forAge(17), AgeGroup.age14to17);
      expect(AgeGroup.forAge(18), isNull);
      expect(AgeGroup.forAge(-1), isNull);
    });

    test('aus dem Geburtstag', () {
      expect(
        AgeGroup.forBirthday(
          const Birthday(day: 5, month: 3, year: 2019),
          today,
        ),
        AgeGroup.age6to9,
      );
      expect(
        AgeGroup.forBirthday(const Birthday(day: 5, month: 3), today),
        isNull,
      );
    });

    test('Datenbankwerte', () {
      expect(AgeGroup.fromDb('age_10_13'), AgeGroup.age10to13);
      expect(AgeGroup.fromDb('quatsch'), isNull);
    });
  });
}
