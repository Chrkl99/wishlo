// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'media_picker.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(mediaPicker)
final mediaPickerProvider = MediaPickerProvider._();

final class MediaPickerProvider
    extends $FunctionalProvider<MediaPicker, MediaPicker, MediaPicker>
    with $Provider<MediaPicker> {
  MediaPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mediaPickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mediaPickerHash();

  @$internal
  @override
  $ProviderElement<MediaPicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MediaPicker create(Ref ref) {
    return mediaPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MediaPicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MediaPicker>(value),
    );
  }
}

String _$mediaPickerHash() => r'b7c38f9491f0fc2a5c9c1a30760c69716fe28e9c';
