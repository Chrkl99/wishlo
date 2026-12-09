// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'receipt_picker.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(receiptPicker)
final receiptPickerProvider = ReceiptPickerProvider._();

final class ReceiptPickerProvider
    extends $FunctionalProvider<ReceiptPicker, ReceiptPicker, ReceiptPicker>
    with $Provider<ReceiptPicker> {
  ReceiptPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'receiptPickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$receiptPickerHash();

  @$internal
  @override
  $ProviderElement<ReceiptPicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReceiptPicker create(Ref ref) {
    return receiptPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReceiptPicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReceiptPicker>(value),
    );
  }
}

String _$receiptPickerHash() => r'a97c28399c1f8b31980dc6b8963a2150bb3e8008';
