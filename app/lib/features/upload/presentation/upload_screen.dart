import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../creator/domain/creator_status.dart';
import '../../creator/presentation/creator_controller.dart';
import '../../profile/domain/profile.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import 'steps/details_step.dart';
import 'steps/edit_step.dart';
import 'steps/links_step.dart';
import 'steps/publish_step.dart';
import 'steps/source_step.dart';
import 'upload_controller.dart';

/// Geschenkidee als Video teilen – fünf kurze Schritte.
class UploadScreen extends ConsumerWidget {
  const UploadScreen({super.key});

  String _stepLabel(AppLocalizations l10n, UploadStep s) => switch (s) {
    UploadStep.source => l10n.uploadStepSource,
    UploadStep.edit => l10n.uploadStepEdit,
    UploadStep.links => l10n.uploadStepLinks,
    UploadStep.details => l10n.uploadStepDetails,
    UploadStep.publish => l10n.uploadStepPublish,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final active = ref.watch(activeProfileProvider);

    // Kinderprofile laden nichts hoch (das Backend lehnt es ohnehin ab)
    if (active?.type == ProfileType.child) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.uploadTitle)),
        body: EmptyState(
          key: const Key('upload-kids-blocked'),
          icon: Icons.child_care,
          message: l10n.uploadKidsBlocked,
          action: FilledButton(
            key: const Key('upload-switch-main'),
            onPressed: () => ref.read(activeProfileIdProvider.notifier).reset(),
            child: Text(l10n.uploadSwitchToMain),
          ),
        ),
      );
    }

    // Nur Creator und das Wishlo-Team (falls jemand per Link hierher kommt)
    final creator = ref.watch(creatorStatusControllerProvider).value;
    if (creator == null || !creator.canUpload) {
      final pending = creator?.state == CreatorApplicationState.pending;
      return Scaffold(
        appBar: AppBar(title: Text(l10n.uploadTitle)),
        body: EmptyState(
          key: const Key('upload-creators-only'),
          icon: Icons.videocam_off_outlined,
          message: pending
              ? l10n.uploadCreatorPending
              : l10n.uploadCreatorsOnly,
          action: creator != null && creator.canApply
              ? FilledButton(
                  key: const Key('upload-apply-creator'),
                  onPressed: () => context.push(AppRoutes.creatorApply),
                  child: Text(l10n.creatorApplyButton),
                )
              : null,
        ),
      );
    }

    final state = ref.watch(uploadControllerProvider);
    final controller = ref.read(uploadControllerProvider.notifier);
    final step = state.step;
    final done = state.phase == PublishPhase.done;
    final canGoBack =
        step != UploadStep.source &&
        !done &&
        state.phase != PublishPhase.uploading;
    final total = UploadStep.values.length;

    return PopScope(
      canPop: !canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.uploadTitle),
          leading: canGoBack
              ? IconButton(
                  key: const Key('upload-back'),
                  tooltip: l10n.uploadBack,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: controller.back,
                )
              : null,
          bottom: done
              ? null
              : PreferredSize(
                  preferredSize: const Size.fromHeight(36),
                  child: _StepHeader(
                    index: step.index,
                    total: total,
                    label: l10n.uploadStepOf(step.index + 1, total),
                    title: step == UploadStep.edit && state.draft.isPhotoPost
                        ? l10n.uploadStepPhotos
                        : _stepLabel(l10n, step),
                  ),
                ),
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: KeyedSubtree(
            key: ValueKey(step),
            child: switch (step) {
              UploadStep.source => const SourceStep(),
              UploadStep.edit => const EditStep(),
              UploadStep.links => const LinksStep(),
              UploadStep.details => const DetailsStep(),
              UploadStep.publish => const PublishStep(),
            },
          ),
        ),
        bottomNavigationBar: step == UploadStep.publish
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                  child: FilledButton(
                    key: const Key('upload-next'),
                    onPressed: state.canLeave(step) ? controller.next : null,
                    child: Text(l10n.uploadNext),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Fortschritt als Segmente – eigenes, ruhiges Muster statt Stepper.
class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.index,
    required this.total,
    required this.label,
    required this.title,
  });

  final int index;
  final int total;
  final String label;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < total; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: i <= index
                          ? theme.colorScheme.secondary
                          : theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$label · $title',
            key: const Key('upload-step'),
            style: theme.textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}
