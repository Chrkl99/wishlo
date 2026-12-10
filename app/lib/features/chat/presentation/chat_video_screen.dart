import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/snack.dart';
import '../../feed/presentation/video/feed_video.dart';

/// Video aus dem Chat im Vollbild (eigene Videos und geteilte Feed-Videos).
class ChatVideoScreen extends ConsumerStatefulWidget {
  const ChatVideoScreen({required this.url, super.key});

  final Uri url;

  static Future<void> open(BuildContext context, Uri url) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => ChatVideoScreen(url: url),
        ),
      );

  /// Feed-Video über seine Playback-ID.
  static Future<void> openPlayback(
    BuildContext context,
    WidgetRef ref,
    String? playbackId,
  ) {
    final url = ref.read(playbackConfigProvider).videoUrl(playbackId);
    if (url == null) {
      showSnack(context, AppLocalizations.of(context).chatVideoUnavailable);
      return Future.value();
    }
    return open(context, url);
  }

  @override
  ConsumerState<ChatVideoScreen> createState() => _ChatVideoScreenState();
}

class _ChatVideoScreenState extends ConsumerState<ChatVideoScreen> {
  late final FeedVideoHandle _video;

  @override
  void initState() {
    super.initState();
    _video = ref.read(feedVideoFactoryProvider)(widget.url);
    _video.initialize().then((_) {
      if (mounted) _video.play();
    });
  }

  @override
  void dispose() {
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: ValueListenableBuilder<FeedVideoPhase>(
        valueListenable: _video.phase,
        builder: (context, phase, _) => switch (phase) {
          FeedVideoPhase.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          FeedVideoPhase.error => Center(
            child: Text(
              l10n.chatMediaError,
              style: const TextStyle(color: Colors.white),
            ),
          ),
          FeedVideoPhase.ready => GestureDetector(
            onTap: () => _video.isPlaying ? _video.pause() : _video.play(),
            child: Center(
              child: AspectRatio(
                aspectRatio: _video.aspectRatio,
                child: _video.buildView(),
              ),
            ),
          ),
        },
      ),
    );
  }
}
