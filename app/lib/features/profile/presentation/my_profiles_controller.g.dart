// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'my_profiles_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Hauptprofil + Kinderprofile des angemeldeten Kontos.

@ProviderFor(MyProfilesController)
final myProfilesControllerProvider = MyProfilesControllerProvider._();

/// Hauptprofil + Kinderprofile des angemeldeten Kontos.
final class MyProfilesControllerProvider
    extends $AsyncNotifierProvider<MyProfilesController, MyProfiles> {
  /// Hauptprofil + Kinderprofile des angemeldeten Kontos.
  MyProfilesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myProfilesControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myProfilesControllerHash();

  @$internal
  @override
  MyProfilesController create() => MyProfilesController();
}

String _$myProfilesControllerHash() =>
    r'd2e6d21c5bb23c3bbd1a086462a6daa854922379';

/// Hauptprofil + Kinderprofile des angemeldeten Kontos.

abstract class _$MyProfilesController extends $AsyncNotifier<MyProfiles> {
  FutureOr<MyProfiles> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<MyProfiles>, MyProfiles>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<MyProfiles>, MyProfiles>,
              AsyncValue<MyProfiles>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Aktives Profil für Likes im Feed (Profilwechsel). Bleibt über Neustarts
/// erhalten; fällt auf das Hauptprofil zurück, wenn das Kind nicht mehr existiert.

@ProviderFor(ActiveProfileId)
final activeProfileIdProvider = ActiveProfileIdProvider._();

/// Aktives Profil für Likes im Feed (Profilwechsel). Bleibt über Neustarts
/// erhalten; fällt auf das Hauptprofil zurück, wenn das Kind nicht mehr existiert.
final class ActiveProfileIdProvider
    extends $NotifierProvider<ActiveProfileId, String?> {
  /// Aktives Profil für Likes im Feed (Profilwechsel). Bleibt über Neustarts
  /// erhalten; fällt auf das Hauptprofil zurück, wenn das Kind nicht mehr existiert.
  ActiveProfileIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeProfileIdProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeProfileIdHash();

  @$internal
  @override
  ActiveProfileId create() => ActiveProfileId();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$activeProfileIdHash() => r'9583fe6961a7399281b441fec9dd4fc9c4eee5d9';

/// Aktives Profil für Likes im Feed (Profilwechsel). Bleibt über Neustarts
/// erhalten; fällt auf das Hauptprofil zurück, wenn das Kind nicht mehr existiert.

abstract class _$ActiveProfileId extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(activeProfile)
final activeProfileProvider = ActiveProfileProvider._();

final class ActiveProfileProvider
    extends $FunctionalProvider<Profile?, Profile?, Profile?>
    with $Provider<Profile?> {
  ActiveProfileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeProfileProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeProfileHash();

  @$internal
  @override
  $ProviderElement<Profile?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Profile? create(Ref ref) {
    return activeProfile(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Profile? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Profile?>(value),
    );
  }
}

String _$activeProfileHash() => r'3eec8560584e5899e760596e3e03ba41fd922c08';
