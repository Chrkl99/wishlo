import '../../profile/domain/age_group.dart';
import 'tagging.dart';
import 'upload_product.dart';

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
enum SourceProblem { landscape, tooShort, tooLong }

/// Regeln für die Länge (Spiegel der Werte im Backend, das verbindlich prüft).
abstract final class UploadLimits {
  static const minClip = Duration(seconds: 1);
  static const maxClip = Duration(seconds: 60);
  static const maxSource = Duration(minutes: 10);
  static const captionMax = 300;
  static const overlayMax = 80;
  static const tagsMax = 10;
  static const imagesMax = 10;
}

SourceProblem? checkSource(PickedVideo video) {
  if (!video.isPortrait) return SourceProblem.landscape;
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
    this.product,
    this.categorySlug,
    this.occasions = const {},
    this.ageGroups = const {},
    this.priceRange,
    this.tags = const [],
    this.isAd,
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
  final UploadProduct? product;
  final String? categorySlug;
  final Set<Occasion> occasions;
  final Set<AgeGroup> ageGroups;
  final PriceRange? priceRange;
  final List<String> tags;

  /// "Bezahlte Partnerschaft?" – muss beantwortet sein (null = offen).
  final bool? isAd;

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

  /// Schnittmarken setzen. Hält den Ausschnitt zwischen 1 und 60 s, bewegt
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
    product: product,
    categorySlug: categorySlug,
    occasions: occasions,
    ageGroups: ageGroups,
    priceRange: priceRange,
    tags: tags,
    isAd: isAd,
  );

  UploadDraft withCover(Duration at) =>
      copyWith(cover: _clamp(at, trimStart, trimEnd));

  /// Produkt wählen; Kategorie und Preisspanne werden vorgeschlagen, wenn noch
  /// nichts gesetzt ist.
  UploadDraft withProduct(UploadProduct p) => copyWith(
    product: p,
    categorySlug: categorySlug ?? p.categorySlug,
    priceRange: priceRange ?? PriceRange.forCents(p.priceFromCents),
  );

  bool get hasValidSource =>
      isPhotoPost || (source != null && checkSource(source!) == null);
  bool get hasValidEdit =>
      hasValidSource &&
      (isPhotoPost ||
          (clipLength >= UploadLimits.minClip &&
              clipLength <= UploadLimits.maxClip)) &&
      caption.length <= UploadLimits.captionMax &&
      overlayText.length <= UploadLimits.overlayMax;
  bool get hasProduct => product != null;
  bool get hasValidDetails =>
      categorySlug != null &&
      tags.length <= UploadLimits.tagsMax &&
      isAd != null;
  bool get isComplete => hasValidEdit && hasProduct && hasValidDetails;

  /// Anfrage an die Edge Function `create-upload`.
  Map<String, Object?> toRequest() {
    String? text(String v) => v.trim().isEmpty ? null : v.trim();
    final common = <String, Object?>{
      'productId': product!.id,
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
      'priceRange': priceRange?.dbValue,
      'tags': tags,
      'isAd': isAd ?? false,
    };
    // TODO(backend): Foto-Beiträge in `create-upload` annehmen.
    if (isPhotoPost) {
      return {...common, 'mediaType': 'photos', 'imageCount': images.length};
    }
    final s = source!;
    return {
      'productId': product!.id,
      'sourceMs': s.duration.inMilliseconds,
      'trimStartMs': trimStart.inMilliseconds,
      'trimEndMs': trimEnd.inMilliseconds,
      'coverTimeMs': cover.inMilliseconds,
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
      'priceRange': priceRange?.dbValue,
      'tags': tags,
      'isAd': isAd ?? false,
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
    UploadProduct? product,
    Object? categorySlug = _keep,
    Set<Occasion>? occasions,
    Set<AgeGroup>? ageGroups,
    Object? priceRange = _keep,
    List<String>? tags,
    bool? isAd,
  }) => UploadDraft(
    source: source ?? this.source,
    images: images ?? this.images,
    trimStart: trimStart ?? this.trimStart,
    trimEnd: trimEnd ?? this.trimEnd,
    cover: cover ?? this.cover,
    caption: caption ?? this.caption,
    overlayText: overlayText ?? this.overlayText,
    product: product ?? this.product,
    categorySlug: identical(categorySlug, _keep)
        ? this.categorySlug
        : categorySlug as String?,
    occasions: occasions ?? this.occasions,
    ageGroups: ageGroups ?? this.ageGroups,
    priceRange: identical(priceRange, _keep)
        ? this.priceRange
        : priceRange as PriceRange?,
    tags: tags ?? this.tags,
    isAd: isAd ?? this.isAd,
  );
}

Duration _clamp(Duration v, Duration min, Duration max) =>
    v < min ? min : (v > max ? max : v);
