// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'feed_video.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(feedVideoFactory)
final feedVideoFactoryProvider = FeedVideoFactoryProvider._();

final class FeedVideoFactoryProvider
    extends
        $FunctionalProvider<
          FeedVideoFactory,
          FeedVideoFactory,
          FeedVideoFactory
        >
    with $Provider<FeedVideoFactory> {
  FeedVideoFactoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'feedVideoFactoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$feedVideoFactoryHash();

  @$internal
  @override
  $ProviderElement<FeedVideoFactory> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FeedVideoFactory create(Ref ref) {
    return feedVideoFactory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FeedVideoFactory value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FeedVideoFactory>(value),
    );
  }
}

String _$feedVideoFactoryHash() => r'fb710befb07a66ed1ce9e934dd6c7bdfc4ae3cc1';

@ProviderFor(playbackConfig)
final playbackConfigProvider = PlaybackConfigProvider._();

final class PlaybackConfigProvider
    extends $FunctionalProvider<PlaybackConfig, PlaybackConfig, PlaybackConfig>
    with $Provider<PlaybackConfig> {
  PlaybackConfigProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackConfigProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackConfigHash();

  @$internal
  @override
  $ProviderElement<PlaybackConfig> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlaybackConfig create(Ref ref) {
    return playbackConfig(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaybackConfig value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaybackConfig>(value),
    );
  }
}

String _$playbackConfigHash() => r'b514295a45a2e59f8d09dd1e361737f97b2ed09d';
