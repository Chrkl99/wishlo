import 'package:flutter_test/flutter_test.dart';
import 'package:wishlo/features/upload/domain/tagging.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

void main() {
  test('Wish.fromJson liest Status, Anlass und Preis', () {
    final w = Wish.fromJson({
      'item_id': 'i1',
      'product_id': 'p1',
      'title': 'Mixer',
      'price_from_cents': 12994,
      'currency': 'EUR',
      'priority': 2,
      'note': 'in Rot',
      'occasion': 'birthday',
      'hidden': false,
      'sort_order': 3,
      'created_at': '2026-12-01T10:00:00Z',
      'status': 'reserved_by_me',
      'reserved_by_name': 'Carla',
    });
    expect(w.status, WishStatus.reservedByMe);
    expect(w.occasion, Occasion.birthday);
    expect(w.isTopWish, isTrue);
    expect(w.priceFromCents, 12994);
    expect(w.reservedByName, 'Carla');
  });

  test('Ohne Status (Inhaber) bleibt status null', () {
    final w = Wish.fromJson({
      'item_id': 'i1',
      'product_id': 'p1',
      'title': 'Mixer',
      'occasion': 'any',
      'created_at': '2026-12-01T10:00:00Z',
      'status': null,
    });
    expect(w.status, isNull);
    expect(w.occasion, isNull);
    expect(w.currency, 'EUR');
  });

  test('copyWith kann Felder bewusst auf null setzen', () {
    final w = Wish(
      itemId: 'i',
      productId: 'p',
      title: 't',
      createdAt: DateTime(2026),
      note: 'x',
      status: WishStatus.reserved,
    );
    final c = w.copyWith(note: null, priority: 1);
    expect(c.note, isNull);
    expect(c.priority, 1);
    expect(c.status, WishStatus.reserved);
  });

  test('WishFilter: Parameter und Gleichheit', () {
    const f = WishFilter(
      priceRange: PriceRange.from25,
      categorySlug: 'books',
      occasion: Occasion.christmas,
    );
    expect(f.toParams(), {
      'p_price_range': 'r25_50',
      'p_category': 'books',
      'p_occasion': Occasion.christmas.dbValue,
    });
    expect(
      f,
      const WishFilter(
        priceRange: PriceRange.from25,
        categorySlug: 'books',
        occasion: Occasion.christmas,
      ),
    );
    expect(const WishFilter().isEmpty, isTrue);
    expect(
      const WishFilter().toParams().values.every((v) => v == null),
      isTrue,
    );
  });

  test('Teilen-Link und Ablauf', () {
    expect(
      shareLink('https://wishlo.app/', 'abc').toString(),
      'https://wishlo.app/l/abc',
    );
    final now = DateTime(2026, 12, 9);
    expect(
      Wishlist(
        id: 'l',
        kind: WishlistKind.custom,
        shareToken: 't',
      ).isShared(now),
      isTrue,
    );
    expect(
      Wishlist(
        id: 'l',
        kind: WishlistKind.custom,
        shareToken: 't',
        shareExpiresAt: DateTime(2026, 12, 1),
      ).isShared(now),
      isFalse,
    );
    expect(
      const Wishlist(id: 'l', kind: WishlistKind.standard).isShared(now),
      isFalse,
    );
  });

  test('Wishlist.fromJson erkennt die Standardliste', () {
    final l = Wishlist.fromJson({
      'id': 'l1',
      'kind': 'default',
      'title': null,
      'item_count': 4,
      'budget_cents': null,
    });
    expect(l.isDefault, isTrue);
    expect(l.itemCount, 4);
  });
}
