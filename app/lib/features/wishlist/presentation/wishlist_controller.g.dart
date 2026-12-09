// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wishlist_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(profileOverview)
final profileOverviewProvider = ProfileOverviewFamily._();

final class ProfileOverviewProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProfileOverview>,
          ProfileOverview,
          FutureOr<ProfileOverview>
        >
    with $FutureModifier<ProfileOverview>, $FutureProvider<ProfileOverview> {
  ProfileOverviewProvider._({
    required ProfileOverviewFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'profileOverviewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$profileOverviewHash();

  @override
  String toString() {
    return r'profileOverviewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ProfileOverview> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProfileOverview> create(Ref ref) {
    final argument = this.argument as String;
    return profileOverview(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProfileOverviewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$profileOverviewHash() => r'2816474e7e394186d4df6ca0f861d77c92122172';

final class ProfileOverviewFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ProfileOverview>, String> {
  ProfileOverviewFamily._()
    : super(
        retry: null,
        name: r'profileOverviewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ProfileOverviewProvider call(String profileId) =>
      ProfileOverviewProvider._(argument: profileId, from: this);

  @override
  String toString() => r'profileOverviewProvider';
}

@ProviderFor(wishlists)
final wishlistsProvider = WishlistsFamily._();

final class WishlistsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Wishlist>>,
          List<Wishlist>,
          FutureOr<List<Wishlist>>
        >
    with $FutureModifier<List<Wishlist>>, $FutureProvider<List<Wishlist>> {
  WishlistsProvider._({
    required WishlistsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'wishlistsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$wishlistsHash();

  @override
  String toString() {
    return r'wishlistsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Wishlist>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Wishlist>> create(Ref ref) {
    final argument = this.argument as String;
    return wishlists(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is WishlistsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$wishlistsHash() => r'cc91e6d9fe9a8dc98974be37222ac7bc8f01ffc8';

final class WishlistsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Wishlist>>, String> {
  WishlistsFamily._()
    : super(
        retry: null,
        name: r'wishlistsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  WishlistsProvider call(String profileId) =>
      WishlistsProvider._(argument: profileId, from: this);

  @override
  String toString() => r'wishlistsProvider';
}

@ProviderFor(ownedProducts)
final ownedProductsProvider = OwnedProductsFamily._();

final class OwnedProductsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<OwnedProduct>>,
          List<OwnedProduct>,
          FutureOr<List<OwnedProduct>>
        >
    with
        $FutureModifier<List<OwnedProduct>>,
        $FutureProvider<List<OwnedProduct>> {
  OwnedProductsProvider._({
    required OwnedProductsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'ownedProductsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$ownedProductsHash();

  @override
  String toString() {
    return r'ownedProductsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<OwnedProduct>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<OwnedProduct>> create(Ref ref) {
    final argument = this.argument as String;
    return ownedProducts(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is OwnedProductsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$ownedProductsHash() => r'252fdafb9ff89b23a333f3a5680bc0a297256528';

final class OwnedProductsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<OwnedProduct>>, String> {
  OwnedProductsFamily._()
    : super(
        retry: null,
        name: r'ownedProductsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  OwnedProductsProvider call(String profileId) =>
      OwnedProductsProvider._(argument: profileId, from: this);

  @override
  String toString() => r'ownedProductsProvider';
}

@ProviderFor(creatorVideos)
final creatorVideosProvider = CreatorVideosFamily._();

final class CreatorVideosProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MyVideo>>,
          List<MyVideo>,
          FutureOr<List<MyVideo>>
        >
    with $FutureModifier<List<MyVideo>>, $FutureProvider<List<MyVideo>> {
  CreatorVideosProvider._({
    required CreatorVideosFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'creatorVideosProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$creatorVideosHash();

  @override
  String toString() {
    return r'creatorVideosProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<MyVideo>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MyVideo>> create(Ref ref) {
    final argument = this.argument as String;
    return creatorVideos(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CreatorVideosProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$creatorVideosHash() => r'e1d30b1bfb3bdde4e6b67acf76281293d52c8ddd';

final class CreatorVideosFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<MyVideo>>, String> {
  CreatorVideosFamily._()
    : super(
        retry: null,
        name: r'creatorVideosProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CreatorVideosProvider call(String profileId) =>
      CreatorVideosProvider._(argument: profileId, from: this);

  @override
  String toString() => r'creatorVideosProvider';
}

/// Gespeicherte Videos des Profils (nur für mich).

@ProviderFor(SavedVideos)
final savedVideosProvider = SavedVideosFamily._();

/// Gespeicherte Videos des Profils (nur für mich).
final class SavedVideosProvider
    extends $AsyncNotifierProvider<SavedVideos, List<SavedVideo>> {
  /// Gespeicherte Videos des Profils (nur für mich).
  SavedVideosProvider._({
    required SavedVideosFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'savedVideosProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$savedVideosHash();

  @override
  String toString() {
    return r'savedVideosProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SavedVideos create() => SavedVideos();

  @override
  bool operator ==(Object other) {
    return other is SavedVideosProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$savedVideosHash() => r'10f4a0b001675eb1bce7649a560a9bbb79adba6b';

/// Gespeicherte Videos des Profils (nur für mich).

final class SavedVideosFamily extends $Family
    with
        $ClassFamilyOverride<
          SavedVideos,
          AsyncValue<List<SavedVideo>>,
          List<SavedVideo>,
          FutureOr<List<SavedVideo>>,
          String
        > {
  SavedVideosFamily._()
    : super(
        retry: null,
        name: r'savedVideosProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Gespeicherte Videos des Profils (nur für mich).

  SavedVideosProvider call(String profileId) =>
      SavedVideosProvider._(argument: profileId, from: this);

  @override
  String toString() => r'savedVideosProvider';
}

/// Gespeicherte Videos des Profils (nur für mich).

abstract class _$SavedVideos extends $AsyncNotifier<List<SavedVideo>> {
  late final _$args = ref.$arg as String;
  String get profileId => _$args;

  FutureOr<List<SavedVideo>> build(String profileId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<SavedVideo>>, List<SavedVideo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<SavedVideo>>, List<SavedVideo>>,
              AsyncValue<List<SavedVideo>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Einträge einer Liste mit Filter. Änderungen erscheinen sofort und werden
/// bei einem Fehler zurückgenommen.

@ProviderFor(WishItems)
final wishItemsProvider = WishItemsFamily._();

/// Einträge einer Liste mit Filter. Änderungen erscheinen sofort und werden
/// bei einem Fehler zurückgenommen.
final class WishItemsProvider
    extends $AsyncNotifierProvider<WishItems, List<Wish>> {
  /// Einträge einer Liste mit Filter. Änderungen erscheinen sofort und werden
  /// bei einem Fehler zurückgenommen.
  WishItemsProvider._({
    required WishItemsFamily super.from,
    required (String, WishFilter) super.argument,
  }) : super(
         retry: null,
         name: r'wishItemsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$wishItemsHash();

  @override
  String toString() {
    return r'wishItemsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  WishItems create() => WishItems();

  @override
  bool operator ==(Object other) {
    return other is WishItemsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$wishItemsHash() => r'0dfd739464b51fbc0cd2060d676d08c84e46959d';

/// Einträge einer Liste mit Filter. Änderungen erscheinen sofort und werden
/// bei einem Fehler zurückgenommen.

final class WishItemsFamily extends $Family
    with
        $ClassFamilyOverride<
          WishItems,
          AsyncValue<List<Wish>>,
          List<Wish>,
          FutureOr<List<Wish>>,
          (String, WishFilter)
        > {
  WishItemsFamily._()
    : super(
        retry: null,
        name: r'wishItemsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Einträge einer Liste mit Filter. Änderungen erscheinen sofort und werden
  /// bei einem Fehler zurückgenommen.

  WishItemsProvider call(String listId, WishFilter filter) =>
      WishItemsProvider._(argument: (listId, filter), from: this);

  @override
  String toString() => r'wishItemsProvider';
}

/// Einträge einer Liste mit Filter. Änderungen erscheinen sofort und werden
/// bei einem Fehler zurückgenommen.

abstract class _$WishItems extends $AsyncNotifier<List<Wish>> {
  late final _$args = ref.$arg as (String, WishFilter);
  String get listId => _$args.$1;
  WishFilter get filter => _$args.$2;

  FutureOr<List<Wish>> build(String listId, WishFilter filter);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<Wish>>, List<Wish>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<Wish>>, List<Wish>>,
              AsyncValue<List<Wish>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// Listen anlegen, ändern, teilen (für Inhaber und Eltern).
/// keepAlive: wird nur per read() benutzt; ohne Zuhörer wäre `ref`
/// nach dem ersten await schon entsorgt.

@ProviderFor(WishlistActions)
final wishlistActionsProvider = WishlistActionsFamily._();

/// Listen anlegen, ändern, teilen (für Inhaber und Eltern).
/// keepAlive: wird nur per read() benutzt; ohne Zuhörer wäre `ref`
/// nach dem ersten await schon entsorgt.
final class WishlistActionsProvider
    extends $NotifierProvider<WishlistActions, void> {
  /// Listen anlegen, ändern, teilen (für Inhaber und Eltern).
  /// keepAlive: wird nur per read() benutzt; ohne Zuhörer wäre `ref`
  /// nach dem ersten await schon entsorgt.
  WishlistActionsProvider._({
    required WishlistActionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'wishlistActionsProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$wishlistActionsHash();

  @override
  String toString() {
    return r'wishlistActionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  WishlistActions create() => WishlistActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is WishlistActionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$wishlistActionsHash() => r'90ee43a6bcbd148c92b3c8bc7a3e2863d4524540';

/// Listen anlegen, ändern, teilen (für Inhaber und Eltern).
/// keepAlive: wird nur per read() benutzt; ohne Zuhörer wäre `ref`
/// nach dem ersten await schon entsorgt.

final class WishlistActionsFamily extends $Family
    with $ClassFamilyOverride<WishlistActions, void, void, void, String> {
  WishlistActionsFamily._()
    : super(
        retry: null,
        name: r'wishlistActionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// Listen anlegen, ändern, teilen (für Inhaber und Eltern).
  /// keepAlive: wird nur per read() benutzt; ohne Zuhörer wäre `ref`
  /// nach dem ersten await schon entsorgt.

  WishlistActionsProvider call(String profileId) =>
      WishlistActionsProvider._(argument: profileId, from: this);

  @override
  String toString() => r'wishlistActionsProvider';
}

/// Listen anlegen, ändern, teilen (für Inhaber und Eltern).
/// keepAlive: wird nur per read() benutzt; ohne Zuhörer wäre `ref`
/// nach dem ersten await schon entsorgt.

abstract class _$WishlistActions extends $Notifier<void> {
  late final _$args = ref.$arg as String;
  String get profileId => _$args;

  void build(String profileId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Liste, die per Teilen-Link in der App geöffnet wurde.

@ProviderFor(SharedList)
final sharedListProvider = SharedListFamily._();

/// Liste, die per Teilen-Link in der App geöffnet wurde.
final class SharedListProvider
    extends $AsyncNotifierProvider<SharedList, SharedWishlist?> {
  /// Liste, die per Teilen-Link in der App geöffnet wurde.
  SharedListProvider._({
    required SharedListFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'sharedListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$sharedListHash();

  @override
  String toString() {
    return r'sharedListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SharedList create() => SharedList();

  @override
  bool operator ==(Object other) {
    return other is SharedListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$sharedListHash() => r'ce62fe57bfea62464afd9e5be526b09fa8595431';

/// Liste, die per Teilen-Link in der App geöffnet wurde.

final class SharedListFamily extends $Family
    with
        $ClassFamilyOverride<
          SharedList,
          AsyncValue<SharedWishlist?>,
          SharedWishlist?,
          FutureOr<SharedWishlist?>,
          String
        > {
  SharedListFamily._()
    : super(
        retry: null,
        name: r'sharedListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Liste, die per Teilen-Link in der App geöffnet wurde.

  SharedListProvider call(String token) =>
      SharedListProvider._(argument: token, from: this);

  @override
  String toString() => r'sharedListProvider';
}

/// Liste, die per Teilen-Link in der App geöffnet wurde.

abstract class _$SharedList extends $AsyncNotifier<SharedWishlist?> {
  late final _$args = ref.$arg as String;
  String get token => _$args;

  FutureOr<SharedWishlist?> build(String token);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SharedWishlist?>, SharedWishlist?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SharedWishlist?>, SharedWishlist?>,
              AsyncValue<SharedWishlist?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
