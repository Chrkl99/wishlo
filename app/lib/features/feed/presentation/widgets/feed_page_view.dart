import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../profile/domain/profile.dart';
import '../../domain/feed_item.dart';
import '../../domain/playback.dart';
import '../feed_controller.dart';
import '../video/feed_video.dart';
import 'feed_actions.dart';
import 'feed_video_page.dart';

/// Vertikaler Vollbild-Feed. Hält Player für die aktuelle Seite, die nächsten
/// zwei und die vorige bereit; alle anderen werden freigegeben.
/// Spielt nur, wenn [active] (Tab sichtbar, App im Vordergrund).
class FeedPageView extends ConsumerStatefulWidget {
  const FeedPageView({
    required this.profile,
    required this.tab,
    required this.state,
    required this.active,
    this.friendId,
    this.friendMode,
    super.key,
  });

  final Profile profile;
  final FeedTab tab;
  final String? friendId;
  final FriendFeedMode? friendMode;
  final FeedState state;
  final bool active;

  @override
  ConsumerState<FeedPageView> createState() => _FeedPageViewState();
}

class _FeedPageViewState extends ConsumerState<FeedPageView> {
  final _pageController = PageController();
  final _handles = <String, FeedVideoHandle>{};

  /// Beginn der Betrachtung der aktuellen Seite (über `clock`, in Tests steuerbar).
  DateTime? _viewStart;
  late final AppLifecycleListener _lifecycle;
  bool _foreground = true;
  int _index = 0;
  String? _currentId;

  List<FeedItem> get _items => widget.state.items;
  bool get _playing => widget.active && _foreground;

  /// Zwischengespeichert, damit `dispose` die Verweildauer noch melden kann.
  late FeedController _controller;

  void _readController() => _controller = ref.read(
    feedControllerProvider(
      widget.profile.id,
      widget.tab,
      friendId: widget.friendId,
      friendMode: widget.friendMode,
    ).notifier,
  );

  @override
  void initState() {
    super.initState();
    _readController();
    _lifecycle = AppLifecycleListener(
      onShow: () => _setForeground(true),
      onHide: () => _setForeground(false),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPage(0));
  }

  @override
  void didUpdateWidget(FeedPageView old) {
    super.didUpdateWidget(old);
    if (old.state.items != widget.state.items) {
      // Liste hat sich geändert (Nachladen, "nicht mein Ding", Melden)
      final i = _currentId == null
          ? -1
          : _items.indexWhere((e) => e.videoId == _currentId);
      if (i == -1) {
        _flushView();
        _index = _index.clamp(0, (_items.length - 1).clamp(0, 1 << 30));
        _currentId = _items.isEmpty ? null : _items[_index].videoId;
        _startView();
      } else {
        _index = i;
      }
      _sync();
    }
    if (old.active != widget.active) {
      widget.active ? _startView() : _flushView();
      _applyPlayback();
    }
  }

  @override
  void dispose() {
    _flushView();
    _lifecycle.dispose();
    for (final h in _handles.values) {
      h.dispose();
    }
    _handles.clear();
    _pageController.dispose();
    super.dispose();
  }

  void _setForeground(bool value) {
    if (_foreground == value) return;
    _foreground = value;
    value ? _startView() : _flushView();
    _applyPlayback();
  }

  void _onPage(int index) {
    if (!mounted) return;
    _flushView();
    _index = index;
    _currentId = index < _items.length ? _items[index].videoId : null;
    _startView();
    _sync();
    _controller.onPageShown(index);
  }

  void _startView() {
    if (_currentId != null && _playing) _viewStart = clock.now();
  }

  /// Verweildauer der aktuellen Seite melden (Signal fürs Ranking).
  void _flushView() {
    final start = _viewStart;
    _viewStart = null;
    final id = _currentId;
    if (start == null || id == null) return;
    final elapsed = clock.now().difference(start);
    final duration = _handles[id]?.duration ?? Duration.zero;
    _controller.recordView(
      id,
      elapsed,
      completed: duration > Duration.zero && elapsed >= duration,
    );
  }

  void _sync() {
    final config = ref.read(playbackConfigProvider);
    final factory = ref.read(feedVideoFactoryProvider);
    final muted = ref.read(feedMutedProvider);
    final wanted = <String>{};
    for (final i in preloadWindow(_index, _items.length)) {
      final item = _items[i];
      final url = config.videoUrl(item.playbackId);
      if (url == null) continue;
      wanted.add(item.videoId);
      if (_handles.containsKey(item.videoId)) continue;
      final handle = factory(url);
      _handles[item.videoId] = handle;
      handle.initialize().then((_) async {
        if (!mounted || _handles[item.videoId] != handle) return;
        await handle.setMuted(muted);
        _applyPlayback();
      });
    }
    for (final id in _handles.keys.toList()) {
      if (!wanted.contains(id)) _handles.remove(id)?.dispose();
    }
    _applyPlayback();
    setState(() {});
  }

  void _applyPlayback() {
    for (final entry in _handles.entries) {
      if (entry.key == _currentId && _playing) {
        entry.value.play();
      } else {
        entry.value.pause();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _readController();
    ref.listen(feedMutedProvider, (_, muted) {
      for (final h in _handles.values) {
        h.setMuted(muted);
      }
    });
    final l10n = AppLocalizations.of(context);
    final actions = FeedActions(
      context,
      ref,
      profile: widget.profile,
      tab: widget.tab,
      friendId: widget.friendId,
      friendMode: widget.friendMode,
    );
    final showEnd = !widget.state.hasMore;

    return PageView.builder(
      key: Key('feed-pages-${widget.tab.name}'),
      controller: _pageController,
      scrollDirection: Axis.vertical,
      onPageChanged: _onPage,
      itemCount: _items.length + (showEnd ? 1 : 0),
      itemBuilder: (context, i) {
        if (i >= _items.length) {
          return EmptyState(
            icon: Icons.check_circle_outline,
            message: l10n.feedEmptyForYou,
          );
        }
        final item = _items[i];
        return FeedVideoPage(
          key: ValueKey(item.videoId),
          item: item,
          handle: _handles[item.videoId],
          actions: actions,
          // Kinder und Profile ohne App: keine Kommentare, kein "Für wen?"
          kidMode: widget.profile.isChild || widget.profile.isContact,
          forName: widget.profile.isContact ? widget.profile.name : null,
        );
      },
    );
  }
}
