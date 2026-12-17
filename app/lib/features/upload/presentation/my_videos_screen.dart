import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/relative_time.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/snack.dart';
import '../../../core/theme/wishlo_theme.dart';
import '../domain/my_video.dart';
import '../domain/shop_link.dart';
import 'upload_controller.dart';
import 'upload_labels.dart';

/// Eigene Videos mit Status (verarbeitet / in Prüfung / live / entfernt),
/// Begründung der Prüfung und Löschen.
class MyVideosScreen extends StatelessWidget {
  const MyVideosScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context).myVideosTitle)),
    body: const MyVideosView(),
  );
}

/// Liste der eigenen Videos (auch als Tab im Profil).
class MyVideosView extends ConsumerWidget {
  const MyVideosView({super.key});

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    MyVideo video,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.myVideosDeleteTitle),
        content: Text(l10n.myVideosDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-video'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.myVideosDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(myVideosProvider.notifier).delete(video.id);
      if (context.mounted) showSnack(context, l10n.myVideosDeleted);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final videos = ref.watch(myVideosProvider);
    return videos.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(
        icon: Icons.cloud_off,
        message: AppFailure.from(e).message(l10n),
      ),
      data: (list) => list.isEmpty
          ? EmptyState(
              icon: Icons.videocam_outlined,
              message: l10n.myVideosEmpty,
              action: FilledButton(
                onPressed: () => context.push(AppRoutes.upload),
                child: Text(l10n.myVideosUpload),
              ),
            )
          : RefreshIndicator(
              onRefresh: () => ref.refresh(myVideosProvider.future),
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) => _VideoRow(
                  video: list[i],
                  onDelete: () => _delete(context, ref, list[i]),
                ),
              ),
            ),
    );
  }
}

class _VideoRow extends StatelessWidget {
  const _VideoRow({required this.video, required this.onDelete});

  final MyVideo video;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reason = moderationLabel(l10n, video);
    final thumb = video.thumbnailUrl;
    return ListTile(
      key: Key('my-video-${video.id}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 44,
          height: 72,
          child: ColoredBox(
            color: theme.colorScheme.surfaceContainerHighest,
            child: thumb == null
                ? const Icon(Icons.movie_outlined)
                : Image.network(
                    thumb,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(Icons.movie_outlined),
                  ),
          ),
        ),
      ),
      title: Text(
        video.caption?.isNotEmpty == true ? video.caption! : video.productTitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StatusChip(status: video.status),
              if (video.kind == VideoKind.sponsored)
                Text(
                  l10n.feedAdLabel,
                  key: Key('my-video-ad-${video.id}'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: WishloTheme.of(context).adLabel,
                  ),
                ),
              Text(relativeTime(l10n, video.createdAt)),
            ],
          ),
          if (reason != null) ...[
            const SizedBox(height: 4),
            Text(
              reason,
              key: Key('my-video-reason-${video.id}'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
      trailing: IconButton(
        key: Key('delete-video-${video.id}'),
        tooltip: l10n.myVideosDelete,
        icon: const Icon(Icons.delete_outline),
        onPressed: onDelete,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final VideoStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (status) {
      VideoStatus.live => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      VideoStatus.review || VideoStatus.processing => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      VideoStatus.removed => (scheme.errorContainer, scheme.onErrorContainer),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          videoStatusLabel(AppLocalizations.of(context), status),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
        ),
      ),
    );
  }
}
