import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/config/env.dart';
import '../../domain/playback.dart';

part 'feed_video.g.dart';

enum FeedVideoPhase { loading, ready, error }

/// Abstraktion über den Player, damit der Feed ohne echte Videos testbar ist.
abstract class FeedVideoHandle {
  ValueListenable<FeedVideoPhase> get phase;

  /// Seitenverhältnis (Breite/Höhe), sobald bekannt.
  double get aspectRatio;
  Duration get duration;
  Duration get position;
  bool get isPlaying;

  Future<void> initialize();
  Future<void> play();
  Future<void> pause();
  Future<void> setMuted(bool muted);
  Future<void> seekTo(Duration position);
  Widget buildView();
  Future<void> dispose();
}

typedef FeedVideoFactory = FeedVideoHandle Function(Uri url);

@Riverpod(keepAlive: true)
FeedVideoFactory feedVideoFactory(Ref ref) => VideoPlayerHandle.new;

@Riverpod(keepAlive: true)
PlaybackConfig playbackConfig(Ref ref) => const PlaybackConfig(
  muxStreamBase: MediaEnv.muxStreamBase,
  mockVideoUrl: MediaEnv.mockVideoUrl,
);

/// Echte Wiedergabe mit `video_player` (HLS oder lokale Datei beim Upload),
/// in Schleife.
class VideoPlayerHandle implements FeedVideoHandle {
  VideoPlayerHandle(Uri url)
    : _controller = url.isScheme('file')
          ? VideoPlayerController.file(
              File(url.toFilePath()),
              videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
            )
          : VideoPlayerController.networkUrl(
              url,
              videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
            );

  final VideoPlayerController _controller;
  final _phase = ValueNotifier(FeedVideoPhase.loading);
  bool _disposed = false;

  @override
  ValueListenable<FeedVideoPhase> get phase => _phase;

  @override
  double get aspectRatio =>
      _controller.value.isInitialized ? _controller.value.aspectRatio : 9 / 16;

  @override
  Duration get duration => _controller.value.duration;

  @override
  Duration get position => _controller.value.position;

  @override
  bool get isPlaying => _controller.value.isPlaying;

  @override
  Future<void> initialize() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
      if (!_disposed) _phase.value = FeedVideoPhase.ready;
    } catch (_) {
      if (!_disposed) _phase.value = FeedVideoPhase.error;
    }
  }

  @override
  Future<void> play() async {
    if (_controller.value.isInitialized && !_disposed) await _controller.play();
  }

  @override
  Future<void> pause() async {
    if (_controller.value.isInitialized && !_disposed) {
      await _controller.pause();
    }
  }

  @override
  Future<void> setMuted(bool muted) async {
    if (!_disposed) await _controller.setVolume(muted ? 0 : 1);
  }

  @override
  Future<void> seekTo(Duration position) async {
    if (_controller.value.isInitialized && !_disposed) {
      await _controller.seekTo(position);
    }
  }

  @override
  Widget buildView() => VideoPlayer(_controller);

  @override
  Future<void> dispose() async {
    _disposed = true;
    _phase.dispose();
    await _controller.dispose();
  }
}
