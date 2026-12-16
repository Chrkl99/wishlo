import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../data/media_picker.dart';
import '../../domain/upload_draft.dart';
import '../upload_controller.dart';
import '../upload_labels.dart';

/// Schritt 1: Aufnahme oder Galerie.
class SourceStep extends ConsumerWidget {
  const SourceStep({super.key});

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    VideoOrigin origin,
  ) async {
    try {
      await ref.read(uploadControllerProvider.notifier).pick(origin);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(uploadControllerProvider);
    final source = state.draft.source;
    final problem = state.sourceProblem;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(
          Icons.videocam_outlined,
          size: 56,
          color: theme.colorScheme.secondary,
        ),
        const SizedBox(height: 16),
        Text(
          l10n.uploadSourceIntroMedia,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          key: const Key('upload-record'),
          onPressed: () => _pick(context, ref, VideoOrigin.camera),
          icon: const Icon(Icons.fiber_manual_record),
          label: Text(l10n.uploadRecord),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('upload-gallery'),
          onPressed: () => _pick(context, ref, VideoOrigin.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(
            source == null ? l10n.uploadFromGallery : l10n.uploadSourceChange,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('upload-photos'),
          onPressed: () async {
            try {
              await ref.read(uploadControllerProvider.notifier).pickImages();
            } catch (e) {
              if (context.mounted) showFailure(context, e);
            }
          },
          icon: const Icon(Icons.collections_outlined),
          label: Text(l10n.uploadPhotos(UploadLimits.imagesMax)),
        ),
        if (state.draft.isPhotoPost) ...[
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              key: const Key('upload-photos-info'),
              leading: Icon(
                Icons.check_circle,
                color: theme.colorScheme.primary,
              ),
              title: Text(l10n.uploadPhotosInfo(state.draft.images.length)),
            ),
          ),
        ],
        if (source != null) ...[
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              key: const Key('upload-source-info'),
              leading: Icon(
                problem == null ? Icons.check_circle : Icons.error_outline,
                color: problem == null
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
              ),
              title: Text(
                problem == null
                    ? l10n.uploadSourceInfo(formatClock(source.duration))
                    : switch (problem) {
                        SourceProblem.landscape => l10n.uploadSourceLandscape,
                        SourceProblem.lowResolution =>
                          l10n.uploadSourceLowResolution,
                        SourceProblem.tooShort => l10n.uploadSourceTooShort,
                        SourceProblem.tooLong => l10n.uploadSourceTooLong,
                      },
              ),
            ),
          ),
        ],
      ],
    );
  }
}
