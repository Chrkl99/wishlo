// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_media_picker.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(chatMediaPicker)
final chatMediaPickerProvider = ChatMediaPickerProvider._();

final class ChatMediaPickerProvider
    extends
        $FunctionalProvider<ChatMediaPicker, ChatMediaPicker, ChatMediaPicker>
    with $Provider<ChatMediaPicker> {
  ChatMediaPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatMediaPickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatMediaPickerHash();

  @$internal
  @override
  $ProviderElement<ChatMediaPicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ChatMediaPicker create(Ref ref) {
    return chatMediaPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChatMediaPicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChatMediaPicker>(value),
    );
  }
}

String _$chatMediaPickerHash() => r'3b24cb8cb5f2181e06f832a2b3f7d969f553462b';
