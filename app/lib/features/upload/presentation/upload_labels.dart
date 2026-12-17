import '../../../core/i18n/generated/app_localizations.dart';
import '../domain/my_video.dart';
import '../domain/shop_link.dart';
import '../domain/tagging.dart';

String occasionLabel(AppLocalizations l10n, Occasion o) => switch (o) {
  Occasion.birthday => l10n.occasionBirthday,
  Occasion.christmas => l10n.occasionChristmas,
  Occasion.easter => l10n.occasionEaster,
  Occasion.communion => l10n.occasionCommunion,
  Occasion.wedding => l10n.occasionWedding,
  Occasion.other => l10n.occasionOther,
};

String priceRangeLabel(AppLocalizations l10n, PriceRange r) => switch (r) {
  PriceRange.under25 => l10n.priceRangeUnder25,
  PriceRange.from25 => l10n.priceRange25to50,
  PriceRange.from50 => l10n.priceRange50to100,
  PriceRange.from100 => l10n.priceRange100to250,
  PriceRange.from250 => l10n.priceRangeFrom250,
};

/// Hinweis, warum ein Shop-Link nicht gelesen werden konnte.
String linkErrorLabel(AppLocalizations l10n, LinkError? e, VideoKind kind) =>
    switch (e) {
      LinkError.invalidUrl => l10n.uploadLinkInvalid,
      LinkError.noPrice => l10n.uploadLinkNoPrice,
      LinkError.amazonNotConfigured => l10n.uploadLinkAmazonNotReady,
      LinkError.amazonUnknownItem => l10n.uploadLinkAmazonUnknown,
      LinkError.timeout => l10n.uploadLinkTimeout,
      // Gesponsert: Link bleibt trotzdem gültig, nur ohne Vorschau
      _ when kind == VideoKind.sponsored => l10n.uploadLinkSponsoredUnreadable,
      _ => l10n.uploadLinkUnreadable,
    };

String videoStatusLabel(AppLocalizations l10n, VideoStatus s) => switch (s) {
  VideoStatus.processing => l10n.videoStatusProcessing,
  VideoStatus.review => l10n.videoStatusReview,
  VideoStatus.live => l10n.videoStatusLive,
  VideoStatus.removed => l10n.videoStatusRemoved,
};

/// Verständliche Begründung zur Prüfung. Das Backend speichert technische
/// Gründe (kommagetrennt); angezeigt wird der wichtigste.
String? moderationLabel(AppLocalizations l10n, MyVideo video) {
  final reason = video.moderationReason?.split(',').first.trim();
  if (video.status == VideoStatus.live ||
      video.status == VideoStatus.processing) {
    return null;
  }
  // Nach mehreren Meldungen offline, Prüfung läuft
  if (video.status == VideoStatus.review && video.reviewReason == 'reported') {
    return l10n.moderationReported;
  }
  // Entscheidung des Wishlo-Teams (mit Grund) hat Vorrang
  if (video.status == VideoStatus.removed && video.reviewReason != null) {
    final note = video.moderationReason?.trim();
    final text = switch (video.reviewReason) {
      'too_dark' => l10n.reviewReasonTooDark,
      'product_unclear' => l10n.reviewReasonProductUnclear,
      'link_mismatch' => l10n.reviewReasonLinkMismatch,
      'missing_label' => l10n.reviewReasonMissingLabel,
      _ => l10n.reviewReasonOther,
    };
    return note == null || note.isEmpty ? text : '$text – $note';
  }
  return switch (reason) {
    'processing_failed' => l10n.moderationFailed,
    _ when video.status == VideoStatus.removed => l10n.moderationRemoved,
    'edited' => l10n.moderationEdited,
    'not_portrait' => l10n.moderationNotPortrait,
    'too_long' => l10n.moderationTooLong,
    _ => l10n.moderationContent,
  };
}

/// 0:07 / 1:05 – für Längen und Schnittmarken.
String formatClock(Duration d) {
  final s = d.inSeconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}
