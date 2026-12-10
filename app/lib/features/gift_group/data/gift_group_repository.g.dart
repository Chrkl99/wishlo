// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gift_group_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(giftGroupRepository)
final giftGroupRepositoryProvider = GiftGroupRepositoryProvider._();

final class GiftGroupRepositoryProvider
    extends
        $FunctionalProvider<
          GiftGroupRepository,
          GiftGroupRepository,
          GiftGroupRepository
        >
    with $Provider<GiftGroupRepository> {
  GiftGroupRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'giftGroupRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$giftGroupRepositoryHash();

  @$internal
  @override
  $ProviderElement<GiftGroupRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GiftGroupRepository create(Ref ref) {
    return giftGroupRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GiftGroupRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GiftGroupRepository>(value),
    );
  }
}

String _$giftGroupRepositoryHash() =>
    r'0466e6556bad7e68f3ce90cbc4fecf17d5d6944d';
