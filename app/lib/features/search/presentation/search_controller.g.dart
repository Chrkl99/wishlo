// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(personSearch)
final personSearchProvider = PersonSearchFamily._();

final class PersonSearchProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PersonHit>>,
          List<PersonHit>,
          FutureOr<List<PersonHit>>
        >
    with $FutureModifier<List<PersonHit>>, $FutureProvider<List<PersonHit>> {
  PersonSearchProvider._({
    required PersonSearchFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'personSearchProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$personSearchHash();

  @override
  String toString() {
    return r'personSearchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<PersonHit>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PersonHit>> create(Ref ref) {
    final argument = this.argument as String;
    return personSearch(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PersonSearchProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$personSearchHash() => r'971520da0164a12cfe638d88d87e96f116fc20f5';

final class PersonSearchFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<PersonHit>>, String> {
  PersonSearchFamily._()
    : super(
        retry: null,
        name: r'personSearchProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  PersonSearchProvider call(String query) =>
      PersonSearchProvider._(argument: query, from: this);

  @override
  String toString() => r'personSearchProvider';
}

@ProviderFor(giftSearch)
final giftSearchProvider = GiftSearchFamily._();

final class GiftSearchProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<GiftHit>>,
          List<GiftHit>,
          FutureOr<List<GiftHit>>
        >
    with $FutureModifier<List<GiftHit>>, $FutureProvider<List<GiftHit>> {
  GiftSearchProvider._({
    required GiftSearchFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'giftSearchProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$giftSearchHash();

  @override
  String toString() {
    return r'giftSearchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<GiftHit>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<GiftHit>> create(Ref ref) {
    final argument = this.argument as String;
    return giftSearch(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GiftSearchProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$giftSearchHash() => r'b2e90e2c866f5b6353fa737fdb938afa761fb75e';

final class GiftSearchFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<GiftHit>>, String> {
  GiftSearchFamily._()
    : super(
        retry: null,
        name: r'giftSearchProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GiftSearchProvider call(String query) =>
      GiftSearchProvider._(argument: query, from: this);

  @override
  String toString() => r'giftSearchProvider';
}

@ProviderFor(videoSearch)
final videoSearchProvider = VideoSearchFamily._();

final class VideoSearchProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VideoHit>>,
          List<VideoHit>,
          FutureOr<List<VideoHit>>
        >
    with $FutureModifier<List<VideoHit>>, $FutureProvider<List<VideoHit>> {
  VideoSearchProvider._({
    required VideoSearchFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'videoSearchProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$videoSearchHash();

  @override
  String toString() {
    return r'videoSearchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<VideoHit>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<VideoHit>> create(Ref ref) {
    final argument = this.argument as String;
    return videoSearch(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VideoSearchProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$videoSearchHash() => r'e828f3d140243266836fa408c072a0a7acd4e6ae';

final class VideoSearchFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<VideoHit>>, String> {
  VideoSearchFamily._()
    : super(
        retry: null,
        name: r'videoSearchProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  VideoSearchProvider call(String query) =>
      VideoSearchProvider._(argument: query, from: this);

  @override
  String toString() => r'videoSearchProvider';
}

/// Letzte Suchbegriffe (nur auf dem Gerät).

@ProviderFor(RecentSearches)
final recentSearchesProvider = RecentSearchesProvider._();

/// Letzte Suchbegriffe (nur auf dem Gerät).
final class RecentSearchesProvider
    extends $NotifierProvider<RecentSearches, List<String>> {
  /// Letzte Suchbegriffe (nur auf dem Gerät).
  RecentSearchesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentSearchesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentSearchesHash();

  @$internal
  @override
  RecentSearches create() => RecentSearches();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$recentSearchesHash() => r'f729ccd34b06da9beb9a5fab354b455b7076833e';

/// Letzte Suchbegriffe (nur auf dem Gerät).

abstract class _$RecentSearches extends $Notifier<List<String>> {
  List<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<String>, List<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<String>, List<String>>,
              List<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Produktseite für ein Profil (eigenes oder Kind). Reaktionen sofort
/// anzeigen, bei Fehler zurücknehmen.

@ProviderFor(ProductPageController)
final productPageControllerProvider = ProductPageControllerFamily._();

/// Produktseite für ein Profil (eigenes oder Kind). Reaktionen sofort
/// anzeigen, bei Fehler zurücknehmen.
final class ProductPageControllerProvider
    extends $AsyncNotifierProvider<ProductPageController, ProductPage> {
  /// Produktseite für ein Profil (eigenes oder Kind). Reaktionen sofort
  /// anzeigen, bei Fehler zurücknehmen.
  ProductPageControllerProvider._({
    required ProductPageControllerFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: null,
         name: r'productPageControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productPageControllerHash();

  @override
  String toString() {
    return r'productPageControllerProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  ProductPageController create() => ProductPageController();

  @override
  bool operator ==(Object other) {
    return other is ProductPageControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productPageControllerHash() =>
    r'b5441a6a067442c651c74bef75e338e058a751ff';

/// Produktseite für ein Profil (eigenes oder Kind). Reaktionen sofort
/// anzeigen, bei Fehler zurücknehmen.

final class ProductPageControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          ProductPageController,
          AsyncValue<ProductPage>,
          ProductPage,
          FutureOr<ProductPage>,
          (String, String)
        > {
  ProductPageControllerFamily._()
    : super(
        retry: null,
        name: r'productPageControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Produktseite für ein Profil (eigenes oder Kind). Reaktionen sofort
  /// anzeigen, bei Fehler zurücknehmen.

  ProductPageControllerProvider call(String productId, String profileId) =>
      ProductPageControllerProvider._(
        argument: (productId, profileId),
        from: this,
      );

  @override
  String toString() => r'productPageControllerProvider';
}

/// Produktseite für ein Profil (eigenes oder Kind). Reaktionen sofort
/// anzeigen, bei Fehler zurücknehmen.

abstract class _$ProductPageController extends $AsyncNotifier<ProductPage> {
  late final _$args = ref.$arg as (String, String);
  String get productId => _$args.$1;
  String get profileId => _$args.$2;

  FutureOr<ProductPage> build(String productId, String profileId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ProductPage>, ProductPage>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ProductPage>, ProductPage>,
              AsyncValue<ProductPage>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

@ProviderFor(giftFit)
final giftFitProvider = GiftFitFamily._();

final class GiftFitProvider
    extends $FunctionalProvider<AsyncValue<GiftFit>, GiftFit, FutureOr<GiftFit>>
    with $FutureModifier<GiftFit>, $FutureProvider<GiftFit> {
  GiftFitProvider._({
    required GiftFitFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: null,
         name: r'giftFitProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$giftFitHash();

  @override
  String toString() {
    return r'giftFitProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<GiftFit> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<GiftFit> create(Ref ref) {
    final argument = this.argument as (String, String);
    return giftFit(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is GiftFitProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$giftFitHash() => r'e7b397816032605698e424fbc429d9bb8d59d66d';

final class GiftFitFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<GiftFit>, (String, String)> {
  GiftFitFamily._()
    : super(
        retry: null,
        name: r'giftFitProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GiftFitProvider call(String productId, String forProfileId) =>
      GiftFitProvider._(argument: (productId, forProfileId), from: this);

  @override
  String toString() => r'giftFitProvider';
}

@ProviderFor(myEarmarks)
final myEarmarksProvider = MyEarmarksProvider._();

final class MyEarmarksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MyEarmark>>,
          List<MyEarmark>,
          FutureOr<List<MyEarmark>>
        >
    with $FutureModifier<List<MyEarmark>>, $FutureProvider<List<MyEarmark>> {
  MyEarmarksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myEarmarksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myEarmarksHash();

  @$internal
  @override
  $FutureProviderElement<List<MyEarmark>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MyEarmark>> create(Ref ref) {
    return myEarmarks(ref);
  }
}

String _$myEarmarksHash() => r'445a6ebb59945d37348c68a741ff1c304c1f8e89';

/// Offene Rückfragen "Hat es gefallen?" (für mich und meine Profile ohne App).

@ProviderFor(giftFeedbackRequests)
final giftFeedbackRequestsProvider = GiftFeedbackRequestsProvider._();

/// Offene Rückfragen "Hat es gefallen?" (für mich und meine Profile ohne App).

final class GiftFeedbackRequestsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<GiftFeedbackRequest>>,
          List<GiftFeedbackRequest>,
          FutureOr<List<GiftFeedbackRequest>>
        >
    with
        $FutureModifier<List<GiftFeedbackRequest>>,
        $FutureProvider<List<GiftFeedbackRequest>> {
  /// Offene Rückfragen "Hat es gefallen?" (für mich und meine Profile ohne App).
  GiftFeedbackRequestsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'giftFeedbackRequestsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$giftFeedbackRequestsHash();

  @$internal
  @override
  $FutureProviderElement<List<GiftFeedbackRequest>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<GiftFeedbackRequest>> create(Ref ref) {
    return giftFeedbackRequests(ref);
  }
}

String _$giftFeedbackRequestsHash() =>
    r'1f121b12677ff1d412948c927cc9e0604c195470';

/// Weitere Ideen für eine Person (Tab "Vorschläge" im Profil).

@ProviderFor(giftSuggestions)
final giftSuggestionsProvider = GiftSuggestionsFamily._();

/// Weitere Ideen für eine Person (Tab "Vorschläge" im Profil).

final class GiftSuggestionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<GiftSuggestion>>,
          List<GiftSuggestion>,
          FutureOr<List<GiftSuggestion>>
        >
    with
        $FutureModifier<List<GiftSuggestion>>,
        $FutureProvider<List<GiftSuggestion>> {
  /// Weitere Ideen für eine Person (Tab "Vorschläge" im Profil).
  GiftSuggestionsProvider._({
    required GiftSuggestionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'giftSuggestionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$giftSuggestionsHash();

  @override
  String toString() {
    return r'giftSuggestionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<GiftSuggestion>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<GiftSuggestion>> create(Ref ref) {
    final argument = this.argument as String;
    return giftSuggestions(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GiftSuggestionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$giftSuggestionsHash() => r'72a6de164b11876b70d8b21ebd44a1660c55b7cc';

/// Weitere Ideen für eine Person (Tab "Vorschläge" im Profil).

final class GiftSuggestionsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<GiftSuggestion>>, String> {
  GiftSuggestionsFamily._()
    : super(
        retry: null,
        name: r'giftSuggestionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Weitere Ideen für eine Person (Tab "Vorschläge" im Profil).

  GiftSuggestionsProvider call(String profileId) =>
      GiftSuggestionsProvider._(argument: profileId, from: this);

  @override
  String toString() => r'giftSuggestionsProvider';
}
