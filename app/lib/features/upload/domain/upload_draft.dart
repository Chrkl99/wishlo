import '../../profile/domain/age_group.dart';
import 'shop_link.dart';
import 'tagging.dart';

/// Ausgewähltes Quellvideo (Aufnahme oder Galerie) mit den Eckdaten, die die
/// App vor dem Hochladen prüft.
class PickedVideo {
  const PickedVideo({
    required this.path,
    required this.duration,
    required this.width,
    required this.height,
    this.sizeBytes,
  });

  final String path;
  final Duration duration;
  final int width;
  final int height;
  final int? sizeBytes;

  bool get isPortrait => height > width;
}

/// Ein ausgewähltes Foto für einen Foto-Beitrag.
class PickedImage {
  const PickedImage({required this.path, this.width = 0, this.height = 0});

  final String path;
  final int width;
  final int height;
}

/// Warum ein Quellvideo nicht genommen werden kann.
enum SourceProblem { landscape, lowResolution, tooShort, tooLong }

/// Regeln für die Länge (Spiegel der Werte im Backend, das verbindlich prüft).
abstract final class UploadLimits {
  static const minClip = Duration(seconds: 10);

  /// Mindestens 720p (kürzere Seite).
  static const minShortSide = 720;
  static const maxClip = Duration(seconds: 60);
  static const maxSource = Duration(minutes: 10);
  static const captionMax = 300;
  static const overlayMax = 80;
  static const tagsMax = 10;
  static const brandMax = 80;
  static const discountCodeMax = 40;
  static const imagesMax = 10;
}

SourceProblem? checkSource(PickedVideo video) {
  if (!video.isPortrait) return SourceProblem.landscape;
  if (video.width < UploadLimits.minShortSide) {
    return SourceProblem.lowResolution;
  }
  if (video.duration < UploadLimits.minClip) return SourceProblem.tooShort;
  if (video.duration > UploadLimits.maxSource) return SourceProblem.tooLong;
  return null;
}

/// Alles, was der Nutzer beim Upload einstellt. Unveränderlich; der
/// Controller ersetzt den Entwurf bei jeder Änderung.
class UploadDraft {
  const UploadDraft({
    this.source,
    this.images = const [],
    this.trimStart = Duration.zero,
    this.trimEnd = Duration.zero,
    this.cover = Duration.zero,
    this.caption = '',
    this.overlayText = '',
    this.kind,
    this.links = const [''],
    this.checks = const {},
    this.brand = '',
    this.discountCode = '',
    this.categorySlug,
    this.occasions = const {},
    this.ageGroups = const {},
    this.tags = const [],
  });

  final PickedVideo? source;

  /// Fotos eines Foto-Beitrags (statt Video), in Anzeigereihenfolge.
  final List<PickedImage> images;

  bool get isPhotoPost => source == null && images.isNotEmpty;
  final Duration trimStart;
  final Duration trimEnd;

  /// Zeitpunkt für das Cover, absolut im Quellvideo (liegt im Schnitt).
  final Duration cover;
  final String caption;
  final String overlayText;

  /// Videoart – muss gewählt sein (null = offen).
  final VideoKind? kind;

  /// Eingegebene Shop-Links (Position 1 = Link des Creators).
  final List<String> links;

  /// Ergebnisse der Link-Prüfung, nach eingegebenem Link.
  final Map<String, ShopLinkCheck> checks;
  final String brand;
  final String discountCode;
  final String? categorySlug;
  final Set<Occasion> occasions;
  final Set<AgeGroup> ageGroups;
  final List<String> tags;

  Duration get clipLength => trimEnd - trimStart;

  bool get isTrimmed =>
      source != null &&
      (trimStart > Duration.zero || trimEnd < source!.duration);

  /// Neues Quellvideo: Schnitt auf die ersten 60 s, Cover an den Anfang.
  UploadDraft withSource(PickedVideo video) {
    final end = video.duration > UploadLimits.maxClip
        ? UploadLimits.maxClip
        : video.duration;
    return copyWith(
      source: video,
      images: const [],
      trimStart: Duration.zero,
      trimEnd: end,
      cover: Duration.zero,
    );
  }

  /// Schnittmarken setzen. Hält den Ausschnitt zwischen 10 und 60 s, bewegt
  /// dabei die Marke, die der Nutzer nicht gezogen hat, und das Cover mit.
  UploadDraft withTrim(Duration start, Duration end) {
    final total = source?.duration ?? Duration.zero;
    var s = _clamp(start, Duration.zero, total);
    var e = _clamp(end, Duration.zero, total);
    if (e < s) (s, e) = (e, s);
    final movedStart = s != trimStart;
    if (e - s > UploadLimits.maxClip) {
      if (movedStart) {
        e = s + UploadLimits.maxClip;
      } else {
        s = e - UploadLimits.maxClip;
      }
    }
    if (e - s < UploadLimits.minClip) {
      if (movedStart) {
        s = e - UploadLimits.minClip;
        if (s < Duration.zero) (s, e) = (Duration.zero, UploadLimits.minClip);
      } else {
        e = s + UploadLimits.minClip;
        if (e > total) (s, e) = (total - UploadLimits.minClip, total);
      }
    }
    return copyWith(trimStart: s, trimEnd: e, cover: _clamp(cover, s, e));
  }

  /// Fotos statt Video (höchstens [UploadLimits.imagesMax]).
  UploadDraft withImages(List<PickedImage> list) => UploadDraft(
    images: list.take(UploadLimits.imagesMax).toList(),
    caption: caption,
    overlayText: overlayText,
    kind: kind,
    links: links,
    checks: checks,
    brand: brand,
    discountCode: discountCode,
    categorySlug: categorySlug,
    occasions: occasions,
    ageGroups: ageGroups,
    tags: tags,
  );

  UploadDraft withCover(Duration at) =>
      copyWith(cover: _clamp(at, trimStart, trimEnd));

  /// Videoart wählen. Gesponsert hat genau einen Link.
  UploadDraft withKind(VideoKind k) => copyWith(
    kind: k,
    links: k == VideoKind.sponsored
        ? [links.isEmpty ? '' : links.first]
        : links,
  );

  /// Links ohne Leerzeichen am Rand, ohne leere und doppelte (wie im Backend).
  List<String> get cleanLinks {
    final seen = <String>{};
    return [
      for (final l in links)
        if (l.trim().isNotEmpty && seen.add(l.trim())) l.trim(),
    ];
  }

  /// Prüfergebnis zu einem eingegebenen Link (null = noch nicht geprüft).
  ShopLinkCheck? checkFor(String link) => checks[link.trim()];

  /// Alle Links geprüft (nach der letzten Änderung).
  bool get linksChecked =>
      cleanLinks.isNotEmpty && cleanLinks.every(checks.containsKey);

  bool get hasValidLinks {
    final k = kind;
    final l = cleanLinks;
    if (k == null || l.isEmpty || l.length > maxLinks(k)) return false;
    if (!l.every(looksLikeUrl) || !linksChecked) return false;
    return switch (k) {
      // mindestens ein lesbarer Link mit Preis
      VideoKind.wishlo => l.any((u) => checks[u]!.isOk),
      VideoKind.sponsored =>
        brand.trim().isNotEmpty &&
            brand.trim().length <= UploadLimits.brandMax &&
            discountCode.trim().length <= UploadLimits.discountCodeMax,
    };
  }

  bool get hasValidSource =>
      isPhotoPost || (source != null && checkSource(source!) == null);
  bool get hasValidEdit =>
      hasValidSource &&
      (isPhotoPost ||
          (clipLength >= UploadLimits.minClip &&
              clipLength <= UploadLimits.maxClip)) &&
      caption.length <= UploadLimits.captionMax &&
      overlayText.length <= UploadLimits.overlayMax;
  bool get hasValidDetails =>
      categorySlug != null && tags.length <= UploadLimits.tagsMax;
  bool get isComplete => hasValidEdit && hasValidLinks && hasValidDetails;

  /// Anfrage an die Edge Function `create-upload`.
  Map<String, Object?> toRequest() {
    String? text(String v) => v.trim().isEmpty ? null : v.trim();
    final sponsored = kind == VideoKind.sponsored;
    final common = <String, Object?>{
      'kind': kind!.dbValue,
      'links': cleanLinks,
      'brand': sponsored ? text(brand) : null,
      'discountCode': sponsored ? text(discountCode) : null,
      'caption': text(caption),
      'overlayText': text(overlayText),
      'categorySlug': categorySlug,
      'occasions': [
        for (final o in Occasion.values)
          if (occasions.contains(o)) o.dbValue,
      ],
      'ageGroups': [
        for (final g in AgeGroup.values)
          if (ageGroups.contains(g)) g.dbValue,
      ],
      'tags': tags,
    };
    // TODO(backend): Foto-Beiträge in `create-upload` annehmen.
    if (isPhotoPost) {
      return {...common, 'mediaType': 'photos', 'imageCount': images.length};
    }
    final s = source!;
    return {
      ...common,
      'sourceMs': s.duration.inMilliseconds,
      'trimStartMs': trimStart.inMilliseconds,
      'trimEndMs': trimEnd.inMilliseconds,
      'coverTimeMs': cover.inMilliseconds,
      'width': s.width,
      'height': s.height,
    };
  }

  static const _keep = Object();

  UploadDraft copyWith({
    PickedVideo? source,
    List<PickedImage>? images,
    Duration? trimStart,
    Duration? trimEnd,
    Duration? cover,
    String? caption,
    String? overlayText,
    VideoKind? kind,
    List<String>? links,
    Map<String, ShopLinkCheck>? checks,
    String? brand,
    String? discountCode,
    Object? categorySlug = _keep,
    Set<Occasion>? occasions,
    Set<AgeGroup>? ageGroups,
    List<String>? tags,
  }) => UploadDraft(
    source: source ?? this.source,
    images: images ?? this.images,
    trimStart: trimStart ?? this.trimStart,
    trimEnd: trimEnd ?? this.trimEnd,
    cover: cover ?? this.cover,
    caption: caption ?? this.caption,
    overlayText: overlayText ?? this.overlayText,
    kind: kind ?? this.kind,
    links: links ?? this.links,
    checks: checks ?? this.checks,
    brand: brand ?? this.brand,
    discountCode: discountCode ?? this.discountCode,
    categorySlug: identical(categorySlug, _keep)
        ? this.categorySlug
        : categorySlug as String?,
    occasions: occasions ?? this.occasions,
    ageGroups: ageGroups ?? this.ageGroups,
    tags: tags ?? this.tags,
  );
}

Duration _clamp(Duration v, Duration min, Duration max) =>
    v < min ? min : (v > max ? max : v);
