// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'prices_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Angebote eines Produkts ("Wo am günstigsten?").

@ProviderFor(productOffers)
final productOffersProvider = ProductOffersFamily._();

/// Angebote eines Produkts ("Wo am günstigsten?").

final class ProductOffersProvider
    extends
        $FunctionalProvider<
          AsyncValue<OfferList>,
          OfferList,
          FutureOr<OfferList>
        >
    with $FutureModifier<OfferList>, $FutureProvider<OfferList> {
  /// Angebote eines Produkts ("Wo am günstigsten?").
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

/// Angebote eines Produkts ("Wo am günstigsten?").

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

  /// Angebote eines Produkts ("Wo am günstigsten?").

  ProductOffersProvider call(String productId) =>
      ProductOffersProvider._(argument: productId, from: this);

  @override
  String toString() => r'productOffersProvider';
}
