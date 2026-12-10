// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'moderation_screen.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(moderationNotices)
final moderationNoticesProvider = ModerationNoticesProvider._();

final class ModerationNoticesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ModerationNotice>>,
          List<ModerationNotice>,
          FutureOr<List<ModerationNotice>>
        >
    with
        $FutureModifier<List<ModerationNotice>>,
        $FutureProvider<List<ModerationNotice>> {
  ModerationNoticesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'moderationNoticesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$moderationNoticesHash();

  @$internal
  @override
  $FutureProviderElement<List<ModerationNotice>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ModerationNotice>> create(Ref ref) {
    return moderationNotices(ref);
  }
}

String _$moderationNoticesHash() => r'a18cd09642ef9a064e47ba82bca915490b1c2366';
