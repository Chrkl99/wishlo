import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../chat/presentation/chat_video_screen.dart';
import '../../../profile/presentation/widgets/labels.dart';
import '../../domain/search_models.dart';
import '../search_controller.dart';
import 'search_widgets.dart';

/// Tab "Überraschung" im Profil einer anderen Person: nur Themen und warum
/// sie passen (z. B. "Technik gehört zu den Interessen"), keine konkreten
/// Produkte. Ein Tipp öffnet passende Videos. Die Person selbst sieht das nie.
class SurpriseView extends ConsumerWidget {
  const SurpriseView({required this.profileId, required this.name, super.key});

  final String profileId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ref
        .watch(surpriseTopicsProvider(profileId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            icon: Icons.error_outline,
            message: AppFailure.from(e).message(l10n),
          ),
          data: (topics) => topics.isEmpty
              ? EmptyState(
                  icon: Icons.auto_awesome_outlined,
                  message: l10n.surpriseEmpty,
                )
              : ListView(
                  key: const PageStorageKey('surprise'),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    Text(
                      l10n.surpriseIntro(name),
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    for (final t in topics)
                      _TopicCard(topic: t, profileId: profileId, name: name),
                  ],
                ),
        );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({
    required this.topic,
    required this.profileId,
    required this.name,
  });

  final SurpriseTopic topic;
  final String profileId;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reasons = [for (final r in topic.reasons) ?fitReasonText(l10n, r)];
    return Card(
      key: Key('surprise-${topic.category}'),
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SurpriseVideosScreen(
              profileId: profileId,
              name: name,
              category: topic.category,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ProductThumb(categorySlug: topic.category, size: 52, radius: 12),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      categoryLabel(l10n, topic.category),
                      style: theme.textTheme.titleMedium,
                    ),
                    for (final r in reasons)
                      Text(r, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.play_circle_outline),
            ],
          ),
        ),
      ),
    );
  }
}

/// Videos zu einem Überraschungs-Thema.
class SurpriseVideosScreen extends ConsumerWidget {
  const SurpriseVideosScreen({
    required this.profileId,
    required this.name,
    required this.category,
    super.key,
  });

  final String profileId;
  final String name;
  final String category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.surpriseTopicTitle(categoryLabel(l10n, category), name),
        ),
      ),
      body: ref
          .watch(surpriseVideosProvider(profileId, category))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => EmptyState(
              icon: Icons.error_outline,
              message: AppFailure.from(e).message(l10n),
            ),
            data: (videos) => videos.isEmpty
                ? EmptyState(
                    icon: Icons.smart_display_outlined,
                    message: l10n.surpriseNoVideos,
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      Text(
                        l10n.surpriseVideosIntro(name),
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 9 / 15,
                        children: [
                          for (final v in videos)
                            _VideoTile(video: v, category: category),
                        ],
                      ),
                    ],
                  ),
          ),
    );
  }
}

class _VideoTile extends ConsumerWidget {
  const _VideoTile({required this.video, required this.category});

  final VideoHit video;
  final String category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final v = video;
    const shadow = [Shadow(blurRadius: 4)];
    return InkWell(
      key: Key('surprise-video-${v.videoId}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        try {
          await ChatVideoScreen.openPlayback(context, ref, v.playbackId);
        } catch (e) {
          if (context.mounted) showFailure(context, e);
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ProductThumb(
              imageUrl: v.thumbnailUrl,
              categorySlug: category,
              size: 240,
              radius: 12,
            ),
          ),
          const Center(
            child: Icon(
              Icons.play_circle_outline,
              color: Colors.white,
              size: 40,
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (v.caption != null)
                  Text(
                    v.caption!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      shadows: shadow,
                    ),
                  ),
                if (v.productId != null)
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.card_giftcard, size: 16),
                    label: Text(
                      v.priceFromCents == null
                          ? (v.productTitle ?? '')
                          : l10n.feedPriceFrom(
                              formatCentsIn(
                                context,
                                v.priceFromCents!,
                                currency: v.currency,
                              ),
                            ),
                    ),
                    onPressed: () =>
                        context.push(AppRoutes.product(v.productId!)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
