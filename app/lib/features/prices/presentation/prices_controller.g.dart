// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'prices_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Angebote eines Produkts ("Preise vergleichen").

@ProviderFor(productOffers)
final productOffersProvider = ProductOffersFamily._();

/// Angebote eines Produkts ("Preise vergleichen").

final class ProductOffersProvider
    extends
        $FunctionalProvider<
          AsyncValue<OfferList>,
          OfferList,
          FutureOr<OfferList>
        >
    with $FutureModifier<OfferList>, $FutureProvider<OfferList> {
  /// Angebote eines Produkts ("Preise vergleichen").
  ProductOffersProvider._({
    required ProductOffersFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productOffersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productOffersHash();

  @override
  String toString() {
    return r'productOffersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<OfferList> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<OfferList> create(Ref ref) {
    final argument = this.argument as String;
    return productOffers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductOffersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productOffersHash() => r'f67867495494200ec93056374977d7eb4547a1ce';

/// Angebote eines Produkts ("Preise vergleichen").

final class ProductOffersFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<OfferList>, String> {
  ProductOffersFamily._()
    : super(
        retry: null,
        name: r'productOffersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Angebote eines Produkts ("Preise vergleichen").

  ProductOffersProvider call(String productId) =>
      ProductOffersProvider._(argument: productId, from: this);

  @override
  String toString() => r'productOffersProvider';
}

/// Alle Shop-Links eines Videos mit aktuellem Preis ("Weitere Shops").

@ProviderFor(videoPrices)
final videoPricesProvider = VideoPricesFamily._();

/// Alle Shop-Links eines Videos mit aktuellem Preis ("Weitere Shops").

final class VideoPricesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VideoPrice>>,
          List<VideoPrice>,
          FutureOr<List<VideoPrice>>
        >
    with $FutureModifier<List<VideoPrice>>, $FutureProvider<List<VideoPrice>> {
  /// Alle Shop-Links eines Videos mit aktuellem Preis ("Weitere Shops").
  VideoPricesProvider._({
    required VideoPricesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'videoPricesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$videoPricesHash();

  @override
  String toString() {
    return r'videoPricesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<VideoPrice>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<VideoPrice>> create(Ref ref) {
    final argument = this.argument as String;
    return videoPrices(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VideoPricesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$videoPricesHash() => r'097d06b4871221fcc3d782802088962ee6b7beb1';

/// Alle Shop-Links eines Videos mit aktuellem Preis ("Weitere Shops").

final class VideoPricesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<VideoPrice>>, String> {
  VideoPricesFamily._()
    : super(
        retry: null,
        name: r'videoPricesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Alle Shop-Links eines Videos mit aktuellem Preis ("Weitere Shops").

  VideoPricesProvider call(String videoId) =>
      VideoPricesProvider._(argument: videoId, from: this);

  @override
  String toString() => r'videoPricesProvider';
}
