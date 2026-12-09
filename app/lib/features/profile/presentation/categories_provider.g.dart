// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'categories_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Kategorien/Interessen aus der Datenbank (Reihenfolge laut sort_order).

@ProviderFor(categories)
final categoriesProvider = CategoriesProvider._();

/// Kategorien/Interessen aus der Datenbank (Reihenfolge laut sort_order).

final class CategoriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  /// Kategorien/Interessen aus der Datenbank (Reihenfolge laut sort_order).
  CategoriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'categoriesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$categoriesHash();

  @$internal
  @override
  $FutureProviderElement<List<String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<String>> create(Ref ref) {
    return categories(ref);
  }
}

String _$categoriesHash() => r'aff6b9667cfe7453c704ffc308a52b876c6e428c';

/// Interessen eines Profils.

@ProviderFor(profileInterests)
final profileInterestsProvider = ProfileInterestsFamily._();

/// Interessen eines Profils.

final class ProfileInterestsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Set<String>>,
          Set<String>,
          FutureOr<Set<String>>
        >
    with $FutureModifier<Set<String>>, $FutureProvider<Set<String>> {
  /// Interessen eines Profils.
  ProfileInterestsProvider._({
    required ProfileInterestsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'profileInterestsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$profileInterestsHash();

  @override
  String toString() {
    return r'profileInterestsProvider'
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
    return profileInterests(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProfileInterestsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$profileInterestsHash() => r'baf35953b3588679b725a2db16f7c9dfd42e1d7f';

/// Interessen eines Profils.

final class ProfileInterestsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Set<String>>, String> {
  ProfileInterestsFamily._()
    : super(
        retry: null,
        name: r'profileInterestsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Interessen eines Profils.

  ProfileInterestsProvider call(String profileId) =>
      ProfileInterestsProvider._(argument: profileId, from: this);

  @override
  String toString() => r'profileInterestsProvider';
}
