// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'my_reports_screen.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(myReports)
final myReportsProvider = MyReportsProvider._();

final class MyReportsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MyReport>>,
          List<MyReport>,
          FutureOr<List<MyReport>>
        >
    with $FutureModifier<List<MyReport>>, $FutureProvider<List<MyReport>> {
  MyReportsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myReportsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myReportsHash();

  @$internal
  @override
  $FutureProviderElement<List<MyReport>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MyReport>> create(Ref ref) {
    return myReports(ref);
  }
}

String _$myReportsHash() => r'7b748af74556c04157e090fe7566a716e00f8acf';
