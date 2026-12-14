import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/analytics/analytics.dart';
import '../../profile/domain/age_group.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../data/media_picker.dart';
import '../data/upload_repository.dart';
import '../domain/my_video.dart';
import '../domain/tagging.dart';
import '../domain/upload_draft.dart';
import '../domain/upload_product.dart';

part 'upload_controller.g.dart';

/// Schritte des Upload-Ablaufs.
enum UploadStep { source, edit, product, details, publish }

enum PublishPhase { idle, uploading, done, failed }

class UploadState {
  const UploadState({
    this.draft = const UploadDraft(),
    this.step = UploadStep.source,
    this.sourceProblem,
    this.phase = PublishPhase.idle,
    this.progress = 0,
    this.started,
    this.result,
    this.error,
  });

  final UploadDraft draft;
  final UploadStep step;
  final SourceProblem? sourceProblem;
  final PublishPhase phase;

  /// Fortschritt des Datei-Uploads (0..1).
  final double progress;

  /// Bereits angelegtes Video – bei einem neuen Versuch nur die Datei erneut
  /// senden, kein zweites Video anlegen.
  final UploadStart? started;
  final VideoStatus? result;
  final Object? error;

  bool canLeave(UploadStep s) => switch (s) {
    UploadStep.source => draft.hasValidSource,
    UploadStep.edit => draft.hasValidEdit,
    UploadStep.product => draft.hasProduct,
    UploadStep.details => draft.hasValidDetails,
    UploadStep.publish => false,
  };

  UploadState copyWith({
    UploadDraft? draft,
    UploadStep? step,
    SourceProblem? sourceProblem,
    bool clearProblem = false,
    PublishPhase? phase,
    double? progress,
    UploadStart? started,
    VideoStatus? result,
    Object? error,
  }) => UploadState(
    draft: draft ?? this.draft,
    step: step ?? this.step,
    sourceProblem: clearProblem ? null : (sourceProblem ?? this.sourceProblem),
    phase: phase ?? this.phase,
    progress: progress ?? this.progress,
    started: started ?? this.started,
    result: result ?? this.result,
    error: error,
  );
}

@riverpod
class UploadController extends _$UploadController {
  @override
  UploadState build() => const UploadState();

  void _draft(UploadDraft Function(UploadDraft d) change) {
    if (state.phase == PublishPhase.uploading) return;
    state = state.copyWith(draft: change(state.draft));
  }

  Future<void> pick(VideoOrigin origin) async {
    final video = await ref.read(mediaPickerProvider).pick(origin);
    if (!ref.mounted || video == null) return;
    final problem = checkSource(video);
    state = UploadState(
      draft: state.draft.withSource(video),
      sourceProblem: problem,
    );
  }

  /// Fotos statt Video wählen (mehrere, zum Durchwischen).
  Future<void> pickImages() async {
    final images = await ref.read(mediaPickerProvider).pickImages();
    if (!ref.mounted || images.isEmpty) return;
    state = UploadState(draft: state.draft.withImages(images));
  }

  /// Weitere Fotos anhängen (bis zur Höchstzahl).
  Future<void> addImages() async {
    final more = await ref.read(mediaPickerProvider).pickImages();
    if (!ref.mounted || more.isEmpty) return;
    _draft((d) => d.withImages([...d.images, ...more]));
  }

  void reorderImages(List<PickedImage> list) =>
      _draft((d) => d.withImages(list));

  void removeImage(int index) => _draft((d) {
    final list = [...d.images]..removeAt(index);
    return list.isEmpty ? const UploadDraft() : d.withImages(list);
  });

  void setTrim(Duration start, Duration end) =>
      _draft((d) => d.withTrim(start, end));
  void setCover(Duration at) => _draft((d) => d.withCover(at));
  void setCaption(String v) => _draft((d) => d.copyWith(caption: v));
  void setOverlay(String v) => _draft((d) => d.copyWith(overlayText: v));
  void selectProduct(UploadProduct p) => _draft((d) => d.withProduct(p));
  void setCategory(String? slug) =>
      _draft((d) => d.copyWith(categorySlug: slug));
  void setPriceRange(PriceRange? r) => _draft((d) => d.copyWith(priceRange: r));
  void setTags(String text) => _draft((d) => d.copyWith(tags: parseTags(text)));
  void setAd(bool v) => _draft((d) => d.copyWith(isAd: v));

  void toggleOccasion(Occasion o) =>
      _draft((d) => d.copyWith(occasions: _toggle(d.occasions, o)));
  void toggleAgeGroup(AgeGroup g) =>
      _draft((d) => d.copyWith(ageGroups: _toggle(d.ageGroups, g)));

  /// Zum nächsten Schritt, wenn der aktuelle vollständig ist.
  bool next() {
    if (!state.canLeave(state.step)) return false;
    state = state.copyWith(step: UploadStep.values[state.step.index + 1]);
    return true;
  }

  void back() {
    if (state.step == UploadStep.source ||
        state.phase == PublishPhase.uploading) {
      return;
    }
    state = state.copyWith(step: UploadStep.values[state.step.index - 1]);
  }

  /// Video anlegen, Datei hochladen. Status (processing/review/live) setzt
  /// das Backend; im Mock-Modus steht er sofort fest.
  Future<void> publish() async {
    final draft = state.draft;
    if (!draft.isComplete || state.phase == PublishPhase.uploading) return;
    final repo = ref.read(uploadRepositoryProvider);
    state = state.copyWith(phase: PublishPhase.uploading, progress: 0);
    try {
      final started = state.started ?? await repo.start(draft);
      if (!ref.mounted) return;
      state = state.copyWith(started: started);
      final url = started.uploadUrl;
      void progress(double p) {
        if (ref.mounted) state = state.copyWith(progress: p);
      }

      if (url != null) {
        draft.isPhotoPost
            ? await repo.sendImages(url, draft.images, onProgress: progress)
            : await repo.sendFile(url, draft.source!, onProgress: progress);
      }
      if (!ref.mounted) return;
      state = state.copyWith(
        phase: PublishPhase.done,
        progress: 1,
        result: started.status ?? VideoStatus.processing,
      );
      ref.read(analyticsProvider).capture(AnalyticsEvent.uploadPublished);
      ref.invalidate(myVideosProvider);
    } catch (e) {
      if (ref.mounted) {
        state = state.copyWith(phase: PublishPhase.failed, error: e);
      }
    }
  }

  void reset() => state = const UploadState();
}

Set<T> _toggle<T>(Set<T> set, T value) =>
    set.contains(value) ? ({...set}..remove(value)) : {...set, value};

/// Eigene Videos (Hauptprofil) mit Status und Begründung.
@riverpod
class MyVideos extends _$MyVideos {
  @override
  Future<List<MyVideo>> build() async {
    final main = (await ref.watch(myProfilesControllerProvider.future)).main;
    return ref.watch(uploadRepositoryProvider).myVideos(main.id);
  }

  Future<void> delete(String videoId) async {
    await ref.read(uploadRepositoryProvider).delete(videoId);
    if (!ref.mounted) return;
    final list = state.value;
    if (list != null) {
      state = AsyncData(list.where((v) => v.id != videoId).toList());
    }
  }
}

/// Produktsuche im Katalog (Titel, Marke, EAN). Unter 2 Zeichen keine Suche.
@riverpod
Future<List<UploadProduct>> productSearch(Ref ref, String query) async {
  final q = query.trim();
  if (q.length < 2) return const [];
  return ref.watch(uploadRepositoryProvider).searchProducts(q);
}
