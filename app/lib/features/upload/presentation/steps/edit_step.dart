import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../feed/presentation/video/feed_video.dart';
import '../../../feed/presentation/widgets/post_images.dart';
import '../../../feed/presentation/widgets/video_text_overlay.dart';
import '../../domain/upload_draft.dart';
import '../upload_controller.dart';
import '../upload_labels.dart';

/// Schritt 2: Ausschnitt (Start/Ende), Cover, Text-Overlay, Beschreibung.
/// Geschnitten wird beim Video-Dienst, die App speichert nur die Marken.
class EditStep extends ConsumerStatefulWidget {
  const EditStep({super.key});

  @override
  ConsumerState<EditStep> createState() => _EditStepState();
}

class _EditStepState extends ConsumerState<EditStep> {
  FeedVideoHandle? _preview;
  late final TextEditingController _overlay;
  late final TextEditingController _caption;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(uploadControllerProvider).draft;
    _overlay = TextEditingController(text: draft.overlayText);
    _caption = TextEditingController(text: draft.caption);
    final source = draft.source;
    if (source != null) {
      _preview = ref.read(feedVideoFactoryProvider)(Uri.file(source.path))
        ..initialize().then((_) => _preview?.seekTo(draft.cover));
    }
  }

  @override
  void dispose() {
    _preview?.dispose();
    _overlay.dispose();
    _caption.dispose();
    super.dispose();
  }

  double _sec(Duration d) => d.inMilliseconds / 1000;
  Duration _dur(double s) => Duration(milliseconds: (s * 1000).round());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final draft = ref.watch(uploadControllerProvider.select((s) => s.draft));
    final controller = ref.read(uploadControllerProvider.notifier);
    final source = draft.source;
    if (source == null) return _PhotoEdit(overlay: _overlay, caption: _caption);
    final total = _sec(source.duration);
    final preview = _preview;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 280,
              child: AspectRatio(
                aspectRatio: source.width / source.height,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Colors.black),
                    if (preview != null)
                      ValueListenableBuilder(
                        valueListenable: preview.phase,
                        builder: (_, phase, _) => phase == FeedVideoPhase.ready
                            ? preview.buildView()
                            : const SizedBox.shrink(),
                      ),
                    if (draft.overlayText.trim().isNotEmpty)
                      VideoTextOverlay(text: draft.overlayText.trim()),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _Heading(title: l10n.uploadTrimTitle, hint: l10n.uploadTrimHint),
        RangeSlider(
          key: const Key('upload-trim'),
          min: 0,
          max: total,
          values: RangeValues(_sec(draft.trimStart), _sec(draft.trimEnd)),
          labels: RangeLabels(
            formatClock(draft.trimStart),
            formatClock(draft.trimEnd),
          ),
          onChanged: (v) => controller.setTrim(_dur(v.start), _dur(v.end)),
          onChangeEnd: (_) => _preview?.seekTo(
            ref.read(uploadControllerProvider).draft.trimStart,
          ),
        ),
        Row(
          children: [
            Text(formatClock(draft.trimStart)),
            const Spacer(),
            Text(
              l10n.uploadClipLength(formatClock(draft.clipLength)),
              key: const Key('upload-clip-length'),
              style: theme.textTheme.labelLarge,
            ),
            const Spacer(),
            Text(formatClock(draft.trimEnd)),
          ],
        ),
        const SizedBox(height: 16),
        _Heading(title: l10n.uploadCoverTitle, hint: l10n.uploadCoverHint),
        Slider(
          key: const Key('upload-cover'),
          min: _sec(draft.trimStart),
          max: _sec(draft.trimEnd),
          value: _sec(draft.cover),
          label: formatClock(draft.cover),
          onChanged: (v) {
            controller.setCover(_dur(v));
            _preview?.seekTo(_dur(v));
          },
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('upload-overlay'),
          controller: _overlay,
          maxLength: UploadLimits.overlayMax,
          decoration: InputDecoration(
            labelText: l10n.uploadOverlayLabel,
            hintText: l10n.uploadOverlayHint,
          ),
          onChanged: controller.setOverlay,
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('upload-caption'),
          controller: _caption,
          maxLength: UploadLimits.captionMax,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(labelText: l10n.uploadCaptionLabel),
          onChanged: controller.setCaption,
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(hint, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Foto-Beitrag: Vorschau zum Durchwischen, Reihenfolge, Text.
class _PhotoEdit extends ConsumerWidget {
  const _PhotoEdit({required this.overlay, required this.caption});

  final TextEditingController overlay;
  final TextEditingController caption;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(uploadControllerProvider.select((s) => s.draft));
    final controller = ref.read(uploadControllerProvider.notifier);
    final images = [for (final i in draft.images) i.path];
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 320,
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PostCarousel(
                      key: ValueKey(images.join('|')),
                      images: images,
                    ),
                    if (draft.overlayText.trim().isNotEmpty)
                      IgnorePointer(
                        child: VideoTextOverlay(text: draft.overlayText.trim()),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _Heading(
          title: l10n.uploadPhotosTitle(images.length),
          hint: l10n.uploadPhotosHint,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 76,
          child: ReorderableListView(
            scrollDirection: Axis.horizontal,
            buildDefaultDragHandles: false,
            onReorderItem: (from, to) {
              final list = [...draft.images];
              list.insert(to, list.removeAt(from));
              controller.reorderImages(list);
            },
            footer: draft.images.length < UploadLimits.imagesMax
                ? Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: SizedBox(
                      width: 64,
                      child: OutlinedButton(
                        key: const Key('upload-photos-more'),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: controller.addImages,
                        child: const Icon(Icons.add_photo_alternate_outlined),
                      ),
                    ),
                  )
                : null,
            children: [
              for (var i = 0; i < draft.images.length; i++)
                ReorderableDragStartListener(
                  key: ValueKey('${draft.images[i].path}#$i'),
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: SizedBox(
                      width: 64,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: PostImage(src: draft.images[i].path),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: InkWell(
                              key: Key('upload-photo-remove-$i'),
                              onTap: () => controller.removeImage(i),
                              child: const CircleAvatar(
                                radius: 10,
                                backgroundColor: Colors.black54,
                                child: Icon(
                                  Icons.close,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 4,
                            bottom: 2,
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('upload-overlay'),
          controller: overlay,
          maxLength: UploadLimits.overlayMax,
          decoration: InputDecoration(
            labelText: l10n.uploadOverlayLabelPhoto,
            hintText: l10n.uploadOverlayHint,
          ),
          onChanged: controller.setOverlay,
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('upload-caption'),
          controller: caption,
          maxLength: UploadLimits.captionMax,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(labelText: l10n.uploadCaptionLabel),
          onChanged: controller.setCaption,
        ),
      ],
    );
  }
}
