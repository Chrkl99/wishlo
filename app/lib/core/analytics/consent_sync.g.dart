// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'consent_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(consentSync)
final consentSyncProvider = ConsentSyncProvider._();

final class ConsentSyncProvider
    extends $FunctionalProvider<ConsentSync, ConsentSync, ConsentSync>
    with $Provider<ConsentSync> {
  ConsentSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'consentSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$consentSyncHash();

  @$internal
  @override
  $ProviderElement<ConsentSync> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ConsentSync create(Ref ref) {
    return consentSync(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ConsentSync value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ConsentSync>(value),
    );
  }
}

String _$consentSyncHash() => r'df35c64fa6dbc9c547041ddb5b57c60e47bbda6c';
