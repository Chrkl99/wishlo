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

String _$pricesRepositoryHash() => r'79337856097a8037841c3c3d9e14126568798e0c';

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

String _$linkOpenerHash() => r'ab7725938c2504d11390246ee920e0afa07798e0';
