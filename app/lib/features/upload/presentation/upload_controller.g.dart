// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(UploadController)
final uploadControllerProvider = UploadControllerProvider._();

final class UploadControllerProvider
    extends $NotifierProvider<UploadController, UploadState> {
  UploadControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'uploadControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$uploadControllerHash();

  @$internal
  @override
  UploadController create() => UploadController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UploadState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UploadState>(value),
    );
  }
}

String _$uploadControllerHash() => r'3a104f92f0c045be5f419d103b99f5248bdacf2d';

abstract class _$UploadController extends $Notifier<UploadState> {
  UploadState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<UploadState, UploadState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UploadState, UploadState>,
              UploadState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Eigene Videos (Hauptprofil) mit Status und Begründung.

@ProviderFor(MyVideos)
final myVideosProvider = MyVideosProvider._();

/// Eigene Videos (Hauptprofil) mit Status und Begründung.
final class MyVideosProvider
    extends $AsyncNotifierProvider<MyVideos, List<MyVideo>> {
  /// Eigene Videos (Hauptprofil) mit Status und Begründung.
  MyVideosProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myVideosProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myVideosHash();

  @$internal
  @override
  MyVideos create() => MyVideos();
}

String _$myVideosHash() => r'45fcc505846ba039ca5fb64000c081c9a2160a55';

/// Eigene Videos (Hauptprofil) mit Status und Begründung.

abstract class _$MyVideos extends $AsyncNotifier<List<MyVideo>> {
  FutureOr<List<MyVideo>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<MyVideo>>, List<MyVideo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<MyVideo>>, List<MyVideo>>,
              AsyncValue<List<MyVideo>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
