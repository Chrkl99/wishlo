import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/core/i18n/generated/app_localizations_de.dart';
import 'package:wishlo/features/profile/domain/age_group.dart';
import 'package:wishlo/features/upload/domain/my_video.dart';
import 'package:wishlo/features/upload/domain/tagging.dart';
import 'package:wishlo/features/upload/domain/upload_draft.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';
import 'package:wishlo/features/upload/presentation/upload_labels.dart';

import '../../support/upload_fakes.dart';

Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

void main() {
  group('Quellvideo', () {
    test('nur Hochformat, ab 720p, 10 s bis 10 min', () {
      expect(checkSource(portraitVideo), isNull);
      expect(checkSource(landscapeVideo), SourceProblem.landscape);
      expect(
        checkSource(
          const PickedVideo(
            path: 'x',
            duration: Duration(milliseconds: 9500),
            width: 720,
            height: 1280,
          ),
        ),
        SourceProblem.tooShort,
      );
      expect(
        checkSource(
          const PickedVideo(
            path: 'x',
            duration: Duration(minutes: 11),
            width: 720,
            height: 1280,
          ),
        ),
        SourceProblem.tooLong,
      );
      expect(
        checkSource(
          const PickedVideo(
            path: 'x',
            duration: Duration(seconds: 20),
            width: 540,
            height: 960,
          ),
        ),
        SourceProblem.lowResolution,
      );
    });

    test('lange Videos starten mit den ersten 60 s', () {
      const long = PickedVideo(
        path: 'x',
        duration: Duration(minutes: 3),
        width: 9,
        height: 16,
      );
      final d = const UploadDraft().withSource(long);
      expect((d.trimStart, d.trimEnd), (Duration.zero, s(60)));
      expect(d.isTrimmed, isTrue);
      expect(const UploadDraft().withSource(portraitVideo).isTrimmed, isFalse);
    });
  });

  group('Schnittmarken', () {
    const long = PickedVideo(
      path: 'x',
      duration: Duration(minutes: 2),
      width: 9,
      height: 16,
    );
    final base = const UploadDraft().withSource(long);

    test('Ende ziehen über 60 s schiebt den Start mit', () {
      final d = base.withTrim(Duration.zero, s(90));
      expect((d.trimStart, d.trimEnd), (s(30), s(90)));
    });

    test('Start ziehen über 60 s schiebt das Ende mit', () {
      final d = base.withTrim(s(10), s(100)).withTrim(s(5), s(100));
      expect((d.trimStart, d.trimEnd), (s(5), s(65)));
    });

    test('mindestens 10 s, auch am Rand', () {
      final d = base.withTrim(s(20), s(22));
      expect(d.clipLength, s(10));
      final atEnd = base.withTrim(s(119.8), s(120));
      expect((atEnd.trimStart, atEnd.trimEnd), (s(110), s(120)));
    });

    test('Cover bleibt im Ausschnitt', () {
      final d = base.withCover(s(50)).withTrim(s(0), s(30));
      expect(d.cover, s(30));
      expect(d.withCover(s(-3)).cover, Duration.zero);
    });
  });

  group('Videoart und Shop-Links', () {
    const ok = ShopLinkCheck(
      inputUrl: shopLink,
      status: LinkCheckStatus.ok,
      priceCents: 7999,
      currency: 'EUR',
    );
    const broken = ShopLinkCheck(
      inputUrl: brokenLink,
      status: LinkCheckStatus.failed,
      error: LinkError.unreadablePage,
    );

    test('Wishlo: 1–3 Links, alle geprüft, mindestens einer lesbar', () {
      const d = UploadDraft(kind: VideoKind.wishlo);
      expect(d.hasValidLinks, isFalse, reason: 'kein Link');
      final one = d.copyWith(links: [' $shopLink ']);
      expect(one.hasValidLinks, isFalse, reason: 'noch nicht geprüft');
      expect(one.copyWith(checks: {shopLink: ok}).hasValidLinks, isTrue);

      final two = d.copyWith(
        links: [brokenLink, shopLink, shopLink, ''],
        checks: {shopLink: ok, brokenLink: broken},
      );
      expect(two.cleanLinks, [brokenLink, shopLink]);
      expect(two.hasValidLinks, isTrue, reason: 'einer lesbar genügt');
      expect(
        two.copyWith(checks: {brokenLink: broken}).hasValidLinks,
        isFalse,
        reason: 'neuer Link ist ungeprüft',
      );
      expect(
        d
            .copyWith(links: [brokenLink], checks: {brokenLink: broken})
            .hasValidLinks,
        isFalse,
        reason: 'kein lesbarer Link',
      );
      expect(
        d
            .copyWith(
              links: [
                'a.example',
                'b',
                'c',
                'd',
              ].map((x) => 'https://$x').toList(),
            )
            .hasValidLinks,
        isFalse,
      );
    });

    test('Gesponsert: Marke Pflicht, ein Link, auch ohne Vorschau', () {
      final d = const UploadDraft(links: [brandLink, shopLink])
          .withKind(VideoKind.sponsored);
      expect(d.links, [brandLink]);
      final checked = d.copyWith(
        checks: {
          brandLink: const ShopLinkCheck(
            inputUrl: brandLink,
            status: LinkCheckStatus.failed,
          ),
        },
      );
      expect(checked.hasValidLinks, isFalse, reason: 'Marke fehlt');
      expect(checked.copyWith(brand: 'Klangwerk').hasValidLinks, isTrue);
    });
  });

  test('Preisspannen und Tags', () {
    expect(PriceRange.forCents(2499), PriceRange.under25);
    expect(PriceRange.forCents(2500), PriceRange.from25);
    expect(PriceRange.forCents(30000), PriceRange.from250);
    expect(PriceRange.forCents(null), isNull);
    expect(parseTags('#Kaffee, küche  #kaffee ##Backen'), [
      'kaffee',
      'küche',
      'backen',
    ]);
    expect(parseTags(List.generate(15, (i) => 't$i').join(' ')).length, 10);
  });

  test('Anfrage an create-upload', () {
    final d = const UploadDraft()
        .withSource(portraitVideo)
        .withTrim(s(5), s(35))
        .withCover(s(10))
        .withKind(VideoKind.sponsored)
        .copyWith(
          links: [' $brandLink'],
          checks: {brandLink: linkResults[brandLink]!},
          brand: ' Klangwerk ',
          discountCode: 'EVA10',
          caption: '  Mein Tipp ',
          overlayText: '',
          categorySlug: 'tech',
          occasions: {Occasion.christmas, Occasion.birthday},
          ageGroups: {AgeGroup.age6to9},
          tags: ['kaffee'],
        );
    expect(d.isComplete, isTrue);
    expect(d.toRequest(), {
      'kind': 'sponsored',
      'links': [brandLink],
      'brand': 'Klangwerk',
      'discountCode': 'EVA10',
      'sourceMs': 45000,
      'trimStartMs': 5000,
      'trimEndMs': 35000,
      'coverTimeMs': 10000,
      'caption': 'Mein Tipp',
      'overlayText': null,
      'categorySlug': 'tech',
      'occasions': ['birthday', 'christmas'],
      'ageGroups': ['age_6_9'],
      'tags': ['kaffee'],
      'width': 1080,
      'height': 1920,
    });
    final wishlo = d
        .withKind(VideoKind.wishlo)
        .copyWith(
          links: [shopLink],
          checks: {shopLink: linkResults[shopLink]!},
        );
    expect(wishlo.toRequest()['brand'], isNull, reason: 'Marke nur gesponsert');
    expect(wishlo.toRequest()['discountCode'], isNull);
    expect(
      const UploadDraft().withSource(portraitVideo).isComplete,
      isFalse,
      reason: 'Videoart und Links fehlen',
    );
  });

  test('Begründungen aus der Prüfung', () {
    final l10n = AppLocalizationsDe();
    MyVideo v(VideoStatus status, String? reason) => MyVideo(
      id: 'v',
      status: status,
      createdAt: DateTime(2026),
      productTitle: 'x',
      moderationReason: reason,
    );
    expect(moderationLabel(l10n, v(VideoStatus.live, null)), isNull);
    expect(
      moderationLabel(l10n, v(VideoStatus.review, 'not_portrait, too_long')),
      l10n.moderationNotPortrait,
    );
    expect(
      moderationLabel(l10n, v(VideoStatus.review, 'weapons')),
      l10n.moderationContent,
    );
    expect(
      moderationLabel(l10n, v(VideoStatus.removed, 'weapons')),
      l10n.moderationRemoved,
    );
    expect(
      moderationLabel(l10n, v(VideoStatus.removed, 'processing_failed')),
      l10n.moderationFailed,
    );
    MyVideo rejected(String reason, String? note) => MyVideo(
      id: 'v',
      status: VideoStatus.removed,
      createdAt: DateTime(2026),
      productTitle: 'x',
      reviewReason: reason,
      moderationReason: note,
    );
    expect(
      moderationLabel(l10n, rejected('too_dark', null)),
      l10n.reviewReasonTooDark,
    );
    expect(
      moderationLabel(l10n, rejected('other', 'Ton fehlt')),
      'Abgelehnt – Ton fehlt',
    );
    expect(
      moderationLabel(
        l10n,
        MyVideo(
          id: 'v',
          status: VideoStatus.review,
          createdAt: DateTime(2026),
          productTitle: 'x',
          reviewReason: 'reported',
        ),
      ),
      startsWith('Gemeldet – wird geprüft'),
    );
    expect(formatClock(s(65)), '1:05');
  });

  test('Fehler aus Edge Functions', () {
    expect(
      AppFailure.from(
        const FunctionException(status: 429, details: {'code': 'WL429'}),
      ),
      isA<RateLimitedFailure>(),
    );
    final f = AppFailure.from(
      const FunctionException(
        status: 422,
        details: {'code': '22023', 'hint': 'unreadable_page'},
      ),
    );
    expect((f as InvalidInputFailure).hint, 'unreadable_page');
    expect(
      AppFailure.from(const FunctionException(status: 403)),
      isA<NotAllowedFailure>(),
    );
    expect(
      AppFailure.from(const FunctionException(status: 500)),
      isA<UnexpectedFailure>(),
    );
  });
}
