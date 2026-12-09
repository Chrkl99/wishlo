// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'friends_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(FriendsController)
final friendsControllerProvider = FriendsControllerProvider._();

final class FriendsControllerProvider
    extends $AsyncNotifierProvider<FriendsController, FriendOverview> {
  FriendsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'friendsControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$friendsControllerHash();

  @$internal
  @override
  FriendsController create() => FriendsController();
}

String _$friendsControllerHash() => r'f835421b8d5ace7cd1a7970534650a94628f3d28';

abstract class _$FriendsController extends $AsyncNotifier<FriendOverview> {
  FutureOr<FriendOverview> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FriendOverview>, FriendOverview>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FriendOverview>, FriendOverview>,
              AsyncValue<FriendOverview>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Suchergebnisse für einen Suchbegriff.

@ProviderFor(friendSearch)
final friendSearchProvider = FriendSearchFamily._();

/// Suchergebnisse für einen Suchbegriff.

final class FriendSearchProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FriendSummary>>,
          List<FriendSummary>,
          FutureOr<List<FriendSummary>>
        >
    with
        $FutureModifier<List<FriendSummary>>,
        $FutureProvider<List<FriendSummary>> {
  /// Suchergebnisse für einen Suchbegriff.
  FriendSearchProvider._({
    required FriendSearchFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'friendSearchProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$friendSearchHash();

  @override
  String toString() {
    return r'friendSearchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<FriendSummary>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<FriendSummary>> create(Ref ref) {
    final argument = this.argument as String;
    return friendSearch(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FriendSearchProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$friendSearchHash() => r'9840588ca0e4b652c2d5f3abb2dfa4cc7dcace46';

/// Suchergebnisse für einen Suchbegriff.

final class FriendSearchFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<FriendSummary>>, String> {
  FriendSearchFamily._()
    : super(
        retry: null,
        name: r'friendSearchProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Suchergebnisse für einen Suchbegriff.

  FriendSearchProvider call(String query) =>
      FriendSearchProvider._(argument: query, from: this);

  @override
  String toString() => r'friendSearchProvider';
}
