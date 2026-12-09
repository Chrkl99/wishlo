// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'comments_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Kommentare eines Videos. Schreiben immer als Hauptprofil
/// (Kinderprofile kommentieren nicht; das Backend erzwingt das).

@ProviderFor(CommentsController)
final commentsControllerProvider = CommentsControllerFamily._();

/// Kommentare eines Videos. Schreiben immer als Hauptprofil
/// (Kinderprofile kommentieren nicht; das Backend erzwingt das).
final class CommentsControllerProvider
    extends $AsyncNotifierProvider<CommentsController, List<Comment>> {
  /// Kommentare eines Videos. Schreiben immer als Hauptprofil
  /// (Kinderprofile kommentieren nicht; das Backend erzwingt das).
  CommentsControllerProvider._({
    required CommentsControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'commentsControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$commentsControllerHash();

  @override
  String toString() {
    return r'commentsControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CommentsController create() => CommentsController();

  @override
  bool operator ==(Object other) {
    return other is CommentsControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$commentsControllerHash() =>
    r'45e7dbe93065a6746f383c31eeb29804e3afe7a8';

/// Kommentare eines Videos. Schreiben immer als Hauptprofil
/// (Kinderprofile kommentieren nicht; das Backend erzwingt das).

final class CommentsControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          CommentsController,
          AsyncValue<List<Comment>>,
          List<Comment>,
          FutureOr<List<Comment>>,
          String
        > {
  CommentsControllerFamily._()
    : super(
        retry: null,
        name: r'commentsControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Kommentare eines Videos. Schreiben immer als Hauptprofil
  /// (Kinderprofile kommentieren nicht; das Backend erzwingt das).

  CommentsControllerProvider call(String videoId) =>
      CommentsControllerProvider._(argument: videoId, from: this);

  @override
  String toString() => r'commentsControllerProvider';
}

/// Kommentare eines Videos. Schreiben immer als Hauptprofil
/// (Kinderprofile kommentieren nicht; das Backend erzwingt das).

abstract class _$CommentsController extends $AsyncNotifier<List<Comment>> {
  late final _$args = ref.$arg as String;
  String get videoId => _$args;

  FutureOr<List<Comment>> build(String videoId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<Comment>>, List<Comment>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<Comment>>, List<Comment>>,
              AsyncValue<List<Comment>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
