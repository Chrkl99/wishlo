// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'occasions_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Anstehende Anlässe (Geburtstage der Freunde + eigene), nächste zuerst.

@ProviderFor(OccasionsController)
final occasionsControllerProvider = OccasionsControllerProvider._();

/// Anstehende Anlässe (Geburtstage der Freunde + eigene), nächste zuerst.
final class OccasionsControllerProvider
    extends $AsyncNotifierProvider<OccasionsController, List<PersonOccasion>> {
  /// Anstehende Anlässe (Geburtstage der Freunde + eigene), nächste zuerst.
  OccasionsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'occasionsControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$occasionsControllerHash();

  @$internal
  @override
  OccasionsController create() => OccasionsController();
}

String _$occasionsControllerHash() =>
    r'90612cb22fd72b3005ba3a2cccd9a8b16305aa77';

/// Anstehende Anlässe (Geburtstage der Freunde + eigene), nächste zuerst.

abstract class _$OccasionsController
    extends $AsyncNotifier<List<PersonOccasion>> {
  FutureOr<List<PersonOccasion>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<PersonOccasion>>, List<PersonOccasion>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<PersonOccasion>>,
                List<PersonOccasion>
              >,
              AsyncValue<List<PersonOccasion>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
