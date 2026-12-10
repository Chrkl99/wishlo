// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'export_sharer.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(exportSharer)
final exportSharerProvider = ExportSharerProvider._();

final class ExportSharerProvider
    extends $FunctionalProvider<ExportSharer, ExportSharer, ExportSharer>
    with $Provider<ExportSharer> {
  ExportSharerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exportSharerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exportSharerHash();

  @$internal
  @override
  $ProviderElement<ExportSharer> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ExportSharer create(Ref ref) {
    return exportSharer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExportSharer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExportSharer>(value),
    );
  }
}

String _$exportSharerHash() => r'0f7cb04cfe7433f12e9fa1ce3e921a4eccd28a39';
