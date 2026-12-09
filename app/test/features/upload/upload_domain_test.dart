import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/core/i18n/generated/app_localizations_de.dart';
import 'package:wishlo/features/profile/domain/age_group.dart';
import 'package:wishlo/features/upload/domain/my_video.dart';
import 'package:wishlo/features/upload/domain/tagging.dart';
import 'package:wishlo/features/upload/domain/upload_draft.dart';
import 'package:wishlo/features/upload/domain/upload_product.dart';
import 'package:wishlo/features/upload/presentation/upload_labels.dart';

import '../../support/upload_fakes.dart';

Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

void main() {
  group('Quellvideo', () {
    test('nur Hochformat, 1 s bis 10 min', () {
      expect(checkSource(portraitVideo), isNull);
      expect(checkSource(landscapeVideo), SourceProblem.landscape);
      expect(
        checkSource(
          const PickedVideo(
            path: 'x',
            duration: Duration(milliseconds: 500),
            width: 9,
            height: 16,
          ),
        ),
        SourceProblem.tooShort,
      );
      expect(
        checkSource(
          const PickedVideo(
            path: 'x',
            duration: Duration(minutes: 11),
            width: 9,
            height: 16,
          ),
        ),
        SourceProblem.tooLong,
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

    test('mindestens 1 s, auch am Rand', () {
      final d = base.withTrim(s(20), s(20.2));
      expect(d.clipLength, s(1));
      final atEnd = base.withTrim(s(119.8), s(120));
      expect((atEnd.trimStart, atEnd.trimEnd), (s(119), s(120)));
    });

    test('Cover bleibt im Ausschnitt', () {
      final d = base.withCover(s(50)).withTrim(s(0), s(30));
      expect(d.cover, s(30));
      expect(d.withCover(s(-3)).cover, Duration.zero);
    });
  });

  test('Produkt schlägt Kategorie und Preisspanne vor, ohne Eingaben zu überschreiben', () {
    final d = const UploadDraft().withProduct(kopfhoerer);
    expect(d.categorySlug, 'tech');
    expect(d.priceRange, PriceRange.from50);
    final kept = const UploadDraft(categorySlug: 'music')
        .withProduct(kopfhoerer);
    expect(kept.categorySlug, 'music');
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

  test('EAN mit Prüfziffer', () {
    expect(isValidGtin('4000000000068'), isTrue);
    expect(isValidGtin('4006381333931'), isTrue);
    expect(isValidGtin('4006381333932'), isFalse);
    expect(isValidGtin('96385074'), isTrue);
    expect(isValidGtin('123'), isFalse);
  });

  test('Anfrage an create-upload', () {
    final d = const UploadDraft()
        .withSource(portraitVideo)
        .withTrim(s(5), s(35))
        .withCover(s(10))
        .withProduct(kopfhoerer)
        .copyWith(
          caption: '  Mein Tipp ',
          overlayText: '',
          occasions: {Occasion.christmas, Occasion.birthday},
          ageGroups: {AgeGroup.age6to9},
          tags: ['kaffee'],
          isAd: true,
        );
    expect(d.isComplete, isTrue);
    expect(d.toRequest(), {
      'productId': 'prod-1',
      'sourceMs': 45000,
      'trimStartMs': 5000,
      'trimEndMs': 35000,
      'coverTimeMs': 10000,
      'caption': 'Mein Tipp',
      'overlayText': null,
      'categorySlug': 'tech',
      'occasions': ['birthday', 'christmas'],
      'ageGroups': ['age_6_9'],
      'priceRange': 'r50_100',
      'tags': ['kaffee'],
      'isAd': true,
      'width': 1080,
      'height': 1920,
    });
    expect(d.copyWith().isAd, isTrue);
    expect(
      const UploadDraft()
          .withSource(portraitVideo)
          .withProduct(kopfhoerer)
          .isComplete,
      isFalse,
      reason: 'Werbe-Frage muss beantwortet sein',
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
