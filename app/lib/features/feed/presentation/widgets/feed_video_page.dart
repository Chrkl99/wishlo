import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/wishlo_theme.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../upload/domain/shop_link.dart';
import '../../domain/feed_item.dart';
import '../feed_controller.dart';
import '../video/feed_video.dart';
import 'post_images.dart';
import 'action_bar.dart';
import 'category_visual.dart';
import 'feed_actions.dart';
import 'product_card.dart';
import 'video_text_overlay.dart';
import '../../../search/presentation/widgets/search_widgets.dart';
import '../../../profile/presentation/my_profiles_controller.dart';

/// Eine Seite im Feed: Video im Vollbild, rechts die Leiste fürs Video,
/// unten Creator, Text, Produktkarte und die Geschenk-Knöpfe.
/// Tippen = Ton an/aus (kurz eingeblendet), Doppeltipp = Gefällt mir,
/// gedrückt halten = Pause, solange der Finger liegt.
class FeedVideoPage extends ConsumerStatefulWidget {
  const FeedVideoPage({
    required this.item,
    required this.handle,
    required this.actions,
    required this.kidMode,
    this.forName,
    super.key,
  });

  final FeedItem item;
  final FeedVideoHandle? handle;
  final FeedActions actions;
  final bool kidMode;
  final String? forName;

  @override
  ConsumerState<FeedVideoPage> createState() => _FeedVideoPageState();
}

class _FeedVideoPageState extends ConsumerState<FeedVideoPage>
    with TickerProviderStateMixin {
  late final _heart = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  /// Kurzes Lautsprecher-Symbol nach dem Tippen.
  late final _sound = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _held = false;
  bool _captionOpen = false;

  @override
  void dispose() {
    _heart.dispose();
    _sound.dispose();
    super.dispose();
  }

  void _toggleMute() {
    ref.read(feedMutedProvider.notifier).toggle();
    _sound.forward(from: 0);
  }

  void _hold(bool down) {
    final handle = widget.handle;
    setState(() => _held = down);
    if (handle == null) return;
    down ? handle.pause() : handle.play();
  }

  void _doubleTap() {
    _heart.forward(from: 0);
    widget.actions.likeOnly(widget.item);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final actions = widget.actions;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final friendIsContact =
        item.friendProfileId != null &&
        (ref
                .watch(myProfilesControllerProvider)
                .value
                ?.byId(item.friendProfileId)
                ?.isContact ??
            false);
    final onVideo = theme.textTheme.apply(
      bodyColor: Colors.white,
      displayColor: Colors.white,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Colors.black),
        if (item.isPhotoPost)
          // Fotos: seitlich durchwischen, Doppeltipp = Gefällt mir
          GestureDetector(
            key: Key('video-${item.videoId}'),
            onDoubleTap: _doubleTap,
            child: PostCarousel(
              images: item.images,
              counterTop: MediaQuery.paddingOf(context).top + 64,
              dotsBottom: 150,
            ),
          )
        else ...[
          _VideoSurface(item: item, handle: widget.handle),
          const _Scrims(),
          GestureDetector(
            key: Key('video-${item.videoId}'),
            behavior: HitTestBehavior.opaque,
            onTap: _toggleMute,
            onDoubleTap: _doubleTap,
            onLongPressStart: (_) => _hold(true),
            onLongPressEnd: (_) => _hold(false),
            onLongPressCancel: () => _hold(false),
          ),
        ],
        if (item.isPhotoPost) const _Scrims(),
        IgnorePointer(
          child: Center(
            child: FadeTransition(
              opacity: TweenSequence([
                TweenSequenceItem(
                  tween: Tween(begin: 0.0, end: 1.0),
                  weight: 15,
                ),
                TweenSequenceItem(tween: ConstantTween(1.0), weight: 50),
                TweenSequenceItem(
                  tween: Tween(begin: 1.0, end: 0.0),
                  weight: 35,
                ),
              ]).animate(_sound),
              child: Container(
                key: const Key('feed-sound-hint'),
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  ref.watch(feedMutedProvider)
                      ? Icons.volume_off_rounded
                      : Icons.volume_up_rounded,
                  size: 36,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        IgnorePointer(
          child: Center(
            child: ScaleTransition(
              scale: CurvedAnimation(parent: _heart, curve: Curves.elasticOut),
              child: FadeTransition(
                opacity: ReverseAnimation(
                  CurvedAnimation(
                    parent: _heart,
                    curve: const Interval(0.6, 1),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.favorite,
                      size: 120,
                      color: _heart.isDismissed
                          ? Colors.transparent
                          : theme.colorScheme.secondary,
                    ),
                    if (!_heart.isDismissed)
                      Text(
                        l10n.feedLikedBurst,
                        key: const Key('feed-liked-burst'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          shadows: const [Shadow(blurRadius: 8)],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (item.overlayText != null && item.overlayText!.isNotEmpty)
          VideoTextOverlay(text: item.overlayText!),
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          // Gedrückt halten: nur das Video zeigen
          child: AnimatedOpacity(
            opacity: _held ? 0 : 1,
            duration: const Duration(milliseconds: 150),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (item.friendName != null &&
                              item.friendActivity != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Chip(
                                key: Key('friend-activity-${item.videoId}'),
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(switch (item.friendActivity!) {
                                  FriendActivity.liked => Icons.auto_awesome,
                                  FriendActivity.wished => Icons.redeem,
                                  FriendActivity.created => Icons.videocam,
                                  FriendActivity.suggested =>
                                    Icons.auto_awesome,
                                }, size: 16),
                                label: Text(switch (item.friendActivity!) {
                                  // Likes sind privat; ältere Daten wie Vorschlag
                                  FriendActivity.liked =>
                                    l10n.feedFriendMaySuit(item.friendName!),
                                  // Profil ohne App kann nichts liken
                                  FriendActivity.wished when friendIsContact =>
                                    l10n.feedContactOnList(item.friendName!),
                                  // Wunsch = hier kann man schenken
                                  FriendActivity.wished =>
                                    l10n.feedFriendWished(item.friendName!),
                                  FriendActivity.created =>
                                    l10n.feedFriendCreated(item.friendName!),
                                  FriendActivity.suggested
                                      when friendIsContact =>
                                    l10n.feedContactSuggested(item.friendName!),
                                  FriendActivity.suggested =>
                                    l10n.feedFriendMaySuit(item.friendName!),
                                }),
                              ),
                            ),
                          if (item.friendActivity == FriendActivity.suggested &&
                              item.friendReason != null)
                            if (fitReasonText(l10n, item.friendReason!)
                                case final why?)
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 4,
                                  bottom: 8,
                                ),
                                child: Text(
                                  why,
                                  key: Key('friend-reason-${item.videoId}'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontStyle: FontStyle.italic,
                                    shadows: [Shadow(blurRadius: 4)],
                                  ),
                                ),
                              ),
                          Row(
                            children: [
                              Flexible(
                                child: InkWell(
                                  key: Key('creator-${item.videoId}'),
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => context.push(
                                    AppRoutes.person(item.creator.profileId),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ProfileAvatar(
                                        name: item.creator.name,
                                        avatarUrl: item.creator.avatarUrl,
                                        avatarPreset: item.creator.avatarPreset,
                                        radius: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          item.creator.handle != null
                                              ? '${item.creator.name} · @${item.creator.handle}'
                                              : item.creator.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: onVideo.labelLarge,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Gesponsert: "Werbung" steht in der Produktzeile
                              if (item.isAd &&
                                  item.kind != VideoKind.sponsored) ...[
                                const SizedBox(width: 8),
                                _AdLabel(text: l10n.feedAdLabel),
                              ],
                            ],
                          ),
                          if (item.caption != null && item.caption!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              // Eine Zeile; antippen klappt auf
                              child: GestureDetector(
                                key: Key('caption-${item.videoId}'),
                                onTap: () => setState(
                                  () => _captionOpen = !_captionOpen,
                                ),
                                child: Text(
                                  item.caption!,
                                  maxLines: _captionOpen ? 6 : 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: onVideo.bodyMedium,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    FeedSideRail(
                      item: item,
                      kidMode: widget.kidMode,
                      onLike: () {
                        if (!item.liked) _heart.forward(from: 0);
                        actions.toggleLike(item);
                      },
                      onComments: () => actions.comments(item),
                      onGift: () => actions.giftMenu(
                        item,
                        kidMode: widget.kidMode,
                        forName: widget.forName,
                      ),
                      onShare: () => actions.send(item),
                      onMore: () => actions.menu(item),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ProductCard(
                  item: item,
                  onOpen: item.kind == VideoKind.sponsored
                      ? () => actions.toShop(item)
                      : () => context.push(AppRoutes.product(item.productId)),
                  onCopyCode: () => actions.copyCode(item),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AdLabel extends StatelessWidget {
  const _AdLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('ad-label'),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: WishloTheme.of(context).adLabel,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: Colors.black, fontWeight: FontWeight.w700),
    ),
  );
}

/// Verläufe oben/unten, damit Text auf hellen Videos lesbar bleibt.
class _Scrims extends StatelessWidget {
  const _Scrims();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black54,
            Colors.transparent,
            Colors.transparent,
            Colors.black87,
          ],
          stops: [0, 0.18, 0.5, 1],
        ),
      ),
    ),
  );
}

class _VideoSurface extends StatelessWidget {
  const _VideoSurface({required this.item, required this.handle});

  final FeedItem item;
  final FeedVideoHandle? handle;

  @override
  Widget build(BuildContext context) {
    final placeholder = _Placeholder(item: item);
    final h = handle;
    if (h == null) return placeholder;
    return ValueListenableBuilder(
      valueListenable: h.phase,
      builder: (context, phase, _) => switch (phase) {
        FeedVideoPhase.ready => ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: 1000 * h.aspectRatio,
              height: 1000,
              child: h.buildView(),
            ),
          ),
        ),
        FeedVideoPhase.loading => Stack(
          fit: StackFit.expand,
          children: [
            placeholder,
            const Center(
              child: SizedBox.square(
                dimension: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white54,
                ),
              ),
            ),
          ],
        ),
        FeedVideoPhase.error => Stack(
          fit: StackFit.expand,
          children: [
            placeholder,
            Align(
              alignment: const Alignment(0, -0.3),
              child: Text(
                AppLocalizations.of(context).feedVideoUnavailable,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.item});

  final FeedItem item;

  @override
  Widget build(BuildContext context) {
    final tile = CategoryTile(
      slug: item.categorySlug,
      iconSize: 96,
      dark: true,
    );
    final thumb = item.thumbnailUrl;
    if (thumb == null) return tile;
    return Image.network(
      thumb,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => tile,
    );
  }
}
