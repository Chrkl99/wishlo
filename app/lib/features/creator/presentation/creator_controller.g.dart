// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'creator_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Eigener Creator-Status; nach dem Bewerben neu geladen.

@ProviderFor(CreatorStatusController)
final creatorStatusControllerProvider = CreatorStatusControllerProvider._();

/// Eigener Creator-Status; nach dem Bewerben neu geladen.
final class CreatorStatusControllerProvider
    extends $AsyncNotifierProvider<CreatorStatusController, CreatorStatus> {
  /// Eigener Creator-Status; nach dem Bewerben neu geladen.
  CreatorStatusControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'creatorStatusControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$creatorStatusControllerHash();

  @$internal
  @override
  CreatorStatusController create() => CreatorStatusController();
}

String _$creatorStatusControllerHash() =>
    r'970ba0d9bfdff97a3f616cb729ca2c0da184a143';

/// Eigener Creator-Status; nach dem Bewerben neu geladen.

abstract class _$CreatorStatusController extends $AsyncNotifier<CreatorStatus> {
  FutureOr<CreatorStatus> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<CreatorStatus>, CreatorStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<CreatorStatus>, CreatorStatus>,
              AsyncValue<CreatorStatus>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Upload-Knopf sichtbar? Nur angenommene Creator und das Wishlo-Team.
/// Solange der Status lädt oder fehlt: nein (das Backend prüft ohnehin).

@ProviderFor(canUpload)
final canUploadProvider = CanUploadProvider._();

/// Upload-Knopf sichtbar? Nur angenommene Creator und das Wishlo-Team.
/// Solange der Status lädt oder fehlt: nein (das Backend prüft ohnehin).

final class CanUploadProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Upload-Knopf sichtbar? Nur angenommene Creator und das Wishlo-Team.
  /// Solange der Status lädt oder fehlt: nein (das Backend prüft ohnehin).
  CanUploadProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'canUploadProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$canUploadHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return canUpload(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$canUploadHash() => r'5bb9ff610d2b94b1d96b518cc1246caf639aa783';
