// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'traits_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Steckbrief eines Profils (nur für seine Pfleger lesbar).

@ProviderFor(profileTraits)
final profileTraitsProvider = ProfileTraitsFamily._();

/// Steckbrief eines Profils (nur für seine Pfleger lesbar).

final class ProfileTraitsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Set<String>>,
          Set<String>,
          FutureOr<Set<String>>
        >
    with $FutureModifier<Set<String>>, $FutureProvider<Set<String>> {
  /// Steckbrief eines Profils (nur für seine Pfleger lesbar).
  ProfileTraitsProvider._({
    required ProfileTraitsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'profileTraitsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$profileTraitsHash();

  @override
  String toString() {
    return r'profileTraitsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Set<String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Set<String>> create(Ref ref) {
    final argument = this.argument as String;
    return profileTraits(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProfileTraitsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$profileTraitsHash() => r'7d5e301bf4b7dc517bdf5ab818f9b24f16ca372f';

/// Steckbrief eines Profils (nur für seine Pfleger lesbar).

final class ProfileTraitsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Set<String>>, String> {
  ProfileTraitsFamily._()
    : super(
        retry: null,
        name: r'profileTraitsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Steckbrief eines Profils (nur für seine Pfleger lesbar).

  ProfileTraitsProvider call(String profileId) =>
      ProfileTraitsProvider._(argument: profileId, from: this);

  @override
  String toString() => r'profileTraitsProvider';
}

/// Entdecken direkt mit dieser Person öffnen (Tab "Freunde"), z. B. aus dem
/// Profil von Mama. Der Feed liest den Wert einmal und setzt ihn zurück.

@ProviderFor(FeedFocus)
final feedFocusProvider = FeedFocusProvider._();

/// Entdecken direkt mit dieser Person öffnen (Tab "Freunde"), z. B. aus dem
/// Profil von Mama. Der Feed liest den Wert einmal und setzt ihn zurück.
final class FeedFocusProvider extends $NotifierProvider<FeedFocus, String?> {
  /// Entdecken direkt mit dieser Person öffnen (Tab "Freunde"), z. B. aus dem
  /// Profil von Mama. Der Feed liest den Wert einmal und setzt ihn zurück.
  FeedFocusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'feedFocusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$feedFocusHash();

  @$internal
  @override
  FeedFocus create() => FeedFocus();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$feedFocusHash() => r'f9522ad6d2c50ff78fc90f0e5e19960191df1ed4';

/// Entdecken direkt mit dieser Person öffnen (Tab "Freunde"), z. B. aus dem
/// Profil von Mama. Der Feed liest den Wert einmal und setzt ihn zurück.

abstract class _$FeedFocus extends $Notifier<String?> {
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
