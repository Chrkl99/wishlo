// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'prices_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pricesRepository)
final pricesRepositoryProvider = PricesRepositoryProvider._();

final class PricesRepositoryProvider
    extends
        $FunctionalProvider<
          PricesRepository,
          PricesRepository,
          PricesRepository
        >
    with $Provider<PricesRepository> {
  PricesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pricesRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pricesRepositoryHash();

  @$internal
  @override
  $ProviderElement<PricesRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PricesRepository create(Ref ref) {
    return pricesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PricesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PricesRepository>(value),
    );
  }
}

String _$pricesRepositoryHash() => r'51a94deeab14e5cc6025be0fafcd4b637862d8e7';

@ProviderFor(linkOpener)
final linkOpenerProvider = LinkOpenerProvider._();

final class LinkOpenerProvider
    extends $FunctionalProvider<LinkOpener, LinkOpener, LinkOpener>
    with $Provider<LinkOpener> {
  LinkOpenerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'linkOpenerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$linkOpenerHash();

  @$internal
  @override
  $ProviderElement<LinkOpener> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LinkOpener create(Ref ref) {
    return linkOpener(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LinkOpener value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LinkOpener>(value),
    );
  }
}

String _$linkOpenerHash() => r'378f6df7ecebd55d7798a2f0259b646423513bc4';
