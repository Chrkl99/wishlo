import 'package:flutter_test/flutter_test.dart';
import 'package:wishlo/features/gift_group/domain/gift_group.dart';
import 'package:wishlo/features/payments/domain/checkout.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

import '../../support/group_fakes.dart';

void main() {
  group('parseEuroToCents', () {
    test('übliche Eingaben', () {
      expect(parseEuroToCents('25'), 2500);
      expect(parseEuroToCents('25,5'), 2550);
      expect(parseEuroToCents('25,50 €'), 2550);
      expect(parseEuroToCents('1.299,99'), 129999);
      expect(parseEuroToCents('1.299'), 129900);
      expect(parseEuroToCents('12.5'), 1250);
      expect(parseEuroToCents(' 0,01 '), 1);
    });

    test('ungültig', () {
      expect(parseEuroToCents(''), isNull);
      expect(parseEuroToCents('abc'), isNull);
      expect(parseEuroToCents('1,234'), isNull);
      expect(parseEuroToCents('-5'), isNull);
    });
  });

  group('suggestDeadline', () {
    final now = DateTime(2026, 12, 9, 18);

    test('5 Tage vor dem Geburtstag, wenn er bald ist', () {
      expect(
        suggestDeadline(now, birthDay: 14, birthMonth: 1),
        DateTime(2027, 1, 9, 12),
      );
    });

    test('Geburtstag zu nah oder zu weit: in 14 Tagen', () {
      expect(
        suggestDeadline(now, birthDay: 12, birthMonth: 12),
        DateTime(2026, 12, 23, 12),
      );
      expect(
        suggestDeadline(now, birthDay: 1, birthMonth: 8),
        DateTime(2026, 12, 23, 12),
      );
      expect(suggestDeadline(now), DateTime(2026, 12, 23, 12));
    });
  });

  test('Auszahlungskosten im Ziel: 297,15 € werden 300 €', () {
    expect(targetFor(29715), (target: 30000, fee: 285));
  });

  test('Gruppe aus der Datenbank-Antwort', () {
    final g = GiftGroup.fromJson({
      'id': 'g1',
      'title': null,
      'status': 'open',
      'recipient': {'id': 'p1', 'name': 'Ben', 'type': 'child'},
      'product': {'id': 'x', 'title': 'Fernglas', 'image_url': null},
      'currency': 'EUR',
      'gift_cents': 2298,
      'buffer_cents': 0,
      'payout_fee_cents': 217,
      'target_cents': 2515,
      'collected_cents': 1257,
      'split_mode': 'equal',
      'deadline': '2027-01-01T11:00:00+00:00',
      'organizer_name': 'David',
      'members_count': 2,
      'is_member': true,
      'is_organizer': false,
      'my_member_id': 'm2',
      'my_share_cents': 1258,
      'my_paid': false,
      'my_processing': false,
      'my_refunded_cents': 0,
      'invite_token': 'tok',
      'payout_account': null,
      'payout': null,
      'methods': [
        {'method': 'card', 'fee_cents': 46},
        {'method': 'sepa_debit', 'fee_cents': 35},
        {'method': 'paypal', 'fee_cents': 90},
      ],
      'members': [
        {
          'id': 'm1',
          'profile_id': 'pd',
          'name': 'David',
          'is_guest': false,
          'is_me': false,
          'role': 'organizer',
          'share_cents': 1257,
          'paid': true,
          'processing': false,
        },
        {
          'id': 'm2',
          'profile_id': 'pc',
          'name': 'Carla',
          'is_guest': false,
          'is_me': true,
          'role': 'member',
          'share_cents': 1258,
          'paid': false,
          'processing': false,
        },
      ],
    });
    expect(g.recipient.isChild, isTrue);
    expect(g.displayTitle, 'Fernglas');
    expect(g.progress, closeTo(0.4998, 0.001));
    expect(g.remainingCents, 1258);
    expect(g.paidCount, 1);
    expect(g.canPay, isTrue);
    expect(g.payoutAccount, isNull);
    expect(g.methods.map((m) => m.method), [
      PayMethod.card,
      PayMethod.sepaDebit,
    ], reason: 'unbekannte Zahlungsarten fallen weg');
    expect(totalWithFee(1258, g.methods.first), 1304);
    expect(g.members.first.isOrganizer, isTrue);
    expect(g.members.last.profileId, 'pc');
    expect(g.daysLeft(DateTime.utc(2026, 12, 30, 11)), 2);
    expect(g.daysLeft(DateTime.utc(2027, 2, 1)), 0);
  });

  test('Bezahlt, Lastschrift läuft oder geschlossen: nicht nochmal zahlen', () {
    expect(giftGroup().canPay, isTrue);
    expect(giftGroup(myPaid: true).canPay, isFalse);
    expect(giftGroup(myProcessing: true).canPay, isFalse);
    expect(giftGroup(status: GroupStatus.funded).canPay, isFalse);
    expect(GroupStatus.funded.isActive, isTrue);
    expect(GroupStatus.refunded.isClosed, isTrue);
  });

  test('Wunsch mit Gruppe (eigene Liste und geteilte Liste)', () {
    final w = Wish.fromJson({
      'item_id': 'i1',
      'product_id': 'p1',
      'title': 'Fernglas',
      'created_at': '2026-12-01T00:00:00Z',
      'status': 'group',
      'group_id': 'g1',
      'group_collected_cents': 500,
      'group_target_cents': 2000,
      'group_is_member': true,
    });
    expect(w.status, WishStatus.group);
    expect(w.group!.progress, 0.25);
    expect(w.group!.isMember, isTrue);

    final shared = SharedWishlist.fromJson({
      'wishlist': {'id': 'l1'},
      'profile': {'name': 'Ben', 'type': 'child'},
      'items': [
        {
          'id': 'i1',
          'product': {'id': 'p1', 'title': 'Fernglas'},
          'status': 'group',
          'group': {
            'id': 'g1',
            'collected_cents': 0,
            'target_cents': 2515,
            'status': 'open',
            'is_member': false,
          },
        },
      ],
    });
    expect(shared.items.single.group!.id, 'g1');
    expect(shared.items.single.group!.isMember, isFalse);
  });

  test('Hinweis aus der Datenbank', () {
    final n = GroupNotice.fromJson({
      'id': 'n1',
      'kind': 'group_nudge',
      'group_id': 'g1',
      'data': {'title': 'Fernglas', 'by': 'David', 'share_cents': 1258},
      'created_at': '2026-12-09T10:00:00Z',
      'read': false,
    });
    expect(n.by, 'David');
    expect(n.shareCents, 1258);
  });
}
