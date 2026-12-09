// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upload_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(UploadController)
final uploadControllerProvider = UploadControllerProvider._();

final class UploadControllerProvider
    extends $NotifierProvider<UploadController, UploadState> {
  UploadControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'uploadControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$uploadControllerHash();

  @$internal
  @override
  UploadController create() => UploadController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UploadState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UploadState>(value),
    );
  }
}

String _$uploadControllerHash() => r'869c810d2941b2693ca4dfaefd8d9f8209860247';

abstract class _$UploadController extends $Notifier<UploadState> {
  UploadState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<UploadState, UploadState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UploadState, UploadState>,
              UploadState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Eigene Videos (Hauptprofil) mit Status und Begründung.

@ProviderFor(MyVideos)
final myVideosProvider = MyVideosProvider._();

/// Eigene Videos (Hauptprofil) mit Status und Begründung.
final class MyVideosProvider
    extends $AsyncNotifierProvider<MyVideos, List<MyVideo>> {
  /// Eigene Videos (Hauptprofil) mit Status und Begründung.
  MyVideosProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myVideosProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myVideosHash();

  @$internal
  @override
  MyVideos create() => MyVideos();
}

String _$myVideosHash() => r'45fcc505846ba039ca5fb64000c081c9a2160a55';

/// Eigene Videos (Hauptprofil) mit Status und Begründung.

abstract class _$MyVideos extends $AsyncNotifier<List<MyVideo>> {
  FutureOr<List<MyVideo>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<MyVideo>>, List<MyVideo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<MyVideo>>, List<MyVideo>>,
              AsyncValue<List<MyVideo>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Produktsuche im Katalog (Titel, Marke, EAN). Unter 2 Zeichen keine Suche.

@ProviderFor(productSearch)
final productSearchProvider = ProductSearchFamily._();

/// Produktsuche im Katalog (Titel, Marke, EAN). Unter 2 Zeichen keine Suche.

final class ProductSearchProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UploadProduct>>,
          List<UploadProduct>,
          FutureOr<List<UploadProduct>>
        >
    with
        $FutureModifier<List<UploadProduct>>,
        $FutureProvider<List<UploadProduct>> {
  /// Produktsuche im Katalog (Titel, Marke, EAN). Unter 2 Zeichen keine Suche.
  ProductSearchProvider._({
    required ProductSearchFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productSearchProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productSearchHash();

  @override
  String toString() {
    return r'productSearchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<UploadProduct>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<UploadProduct>> create(Ref ref) {
    final argument = this.argument as String;
    return productSearch(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductSearchProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productSearchHash() => r'0de135046e8db584868ad6ec423a0bc6d8f8cdbd';

/// Produktsuche im Katalog (Titel, Marke, EAN). Unter 2 Zeichen keine Suche.

final class ProductSearchFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<UploadProduct>>, String> {
  ProductSearchFamily._()
    : super(
        retry: null,
        name: r'productSearchProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Produktsuche im Katalog (Titel, Marke, EAN). Unter 2 Zeichen keine Suche.

  ProductSearchProvider call(String query) =>
      ProductSearchProvider._(argument: query, from: this);

  @override
  String toString() => r'productSearchProvider';
}
