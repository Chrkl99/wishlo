// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'feed_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Feed eines Profils in einem Tab. Lädt seitenweise nach und schließt
/// bereits gezeigte Videos aus. Reaktionen werden sofort angezeigt und bei
/// einem Fehler zurückgenommen.

@ProviderFor(FeedController)
final feedControllerProvider = FeedControllerFamily._();

/// Feed eines Profils in einem Tab. Lädt seitenweise nach und schließt
/// bereits gezeigte Videos aus. Reaktionen werden sofort angezeigt und bei
/// einem Fehler zurückgenommen.
final class FeedControllerProvider
    extends $AsyncNotifierProvider<FeedController, FeedState> {
  /// Feed eines Profils in einem Tab. Lädt seitenweise nach und schließt
  /// bereits gezeigte Videos aus. Reaktionen werden sofort angezeigt und bei
  /// einem Fehler zurückgenommen.
  FeedControllerProvider._({
    required FeedControllerFamily super.from,
    required (String, FeedTab) super.argument,
  }) : super(
         retry: null,
         name: r'feedControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$feedControllerHash();

  @override
  String toString() {
    return r'feedControllerProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  FeedController create() => FeedController();

  @override
  bool operator ==(Object other) {
    return other is FeedControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$feedControllerHash() => r'e96d4b03bfec45cbd40f251f125cf12cef4377a6';

/// Feed eines Profils in einem Tab. Lädt seitenweise nach und schließt
/// bereits gezeigte Videos aus. Reaktionen werden sofort angezeigt und bei
/// einem Fehler zurückgenommen.

final class FeedControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          FeedController,
          AsyncValue<FeedState>,
          FeedState,
          FutureOr<FeedState>,
          (String, FeedTab)
        > {
  FeedControllerFamily._()
    : super(
        retry: null,
        name: r'feedControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Feed eines Profils in einem Tab. Lädt seitenweise nach und schließt
  /// bereits gezeigte Videos aus. Reaktionen werden sofort angezeigt und bei
  /// einem Fehler zurückgenommen.

  FeedControllerProvider call(String profileId, FeedTab tab) =>
      FeedControllerProvider._(argument: (profileId, tab), from: this);

  @override
  String toString() => r'feedControllerProvider';
}

/// Feed eines Profils in einem Tab. Lädt seitenweise nach und schließt
/// bereits gezeigte Videos aus. Reaktionen werden sofort angezeigt und bei
/// einem Fehler zurückgenommen.

abstract class _$FeedController extends $AsyncNotifier<FeedState> {
  late final _$args = ref.$arg as (String, FeedTab);
  String get profileId => _$args.$1;
  FeedTab get tab => _$args.$2;

  FutureOr<FeedState> build(String profileId, FeedTab tab);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FeedState>, FeedState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FeedState>, FeedState>,
              AsyncValue<FeedState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// Ob der Ton im Feed an ist (gilt für alle Videos).

@ProviderFor(FeedMuted)
final feedMutedProvider = FeedMutedProvider._();

/// Ob der Ton im Feed an ist (gilt für alle Videos).
final class FeedMutedProvider extends $NotifierProvider<FeedMuted, bool> {
  /// Ob der Ton im Feed an ist (gilt für alle Videos).
  FeedMutedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'feedMutedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$feedMutedHash();

  @$internal
  @override
  FeedMuted create() => FeedMuted();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$feedMutedHash() => r'9e91a40efab9cb4568c63e841e4db72ae58779b0';

/// Ob der Ton im Feed an ist (gilt für alle Videos).

abstract class _$FeedMuted extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Angebote für "Wo am günstigsten?".

@ProviderFor(productOffers)
final productOffersProvider = ProductOffersFamily._();

/// Angebote für "Wo am günstigsten?".

final class ProductOffersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Offer>>,
          List<Offer>,
          FutureOr<List<Offer>>
        >
    with $FutureModifier<List<Offer>>, $FutureProvider<List<Offer>> {
  /// Angebote für "Wo am günstigsten?".
  ProductOffersProvider._({
    required ProductOffersFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productOffersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productOffersHash();

  @override
  String toString() {
    return r'productOffersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Offer>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Offer>> create(Ref ref) {
    final argument = this.argument as String;
    return productOffers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductOffersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productOffersHash() => r'5aa0e5605bdbfb4b7c2c3128eb651cf287126018';

/// Angebote für "Wo am günstigsten?".

final class ProductOffersFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Offer>>, String> {
  ProductOffersFamily._()
    : super(
        retry: null,
        name: r'productOffersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Angebote für "Wo am günstigsten?".

  ProductOffersProvider call(String productId) =>
      ProductOffersProvider._(argument: productId, from: this);

  @override
  String toString() => r'productOffersProvider';
}

/// Ordner für "Gespeichert".

@ProviderFor(saveFolders)
final saveFoldersProvider = SaveFoldersFamily._();

/// Ordner für "Gespeichert".

final class SaveFoldersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SaveFolder>>,
          List<SaveFolder>,
          FutureOr<List<SaveFolder>>
        >
    with $FutureModifier<List<SaveFolder>>, $FutureProvider<List<SaveFolder>> {
  /// Ordner für "Gespeichert".
  SaveFoldersProvider._({
    required SaveFoldersFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'saveFoldersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$saveFoldersHash();

  @override
  String toString() {
    return r'saveFoldersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<SaveFolder>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<SaveFolder>> create(Ref ref) {
    final argument = this.argument as String;
    return saveFolders(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SaveFoldersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$saveFoldersHash() => r'442ab8c129e78e4b7018ab955d4d08ccffb1242f';

/// Ordner für "Gespeichert".

final class SaveFoldersFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<SaveFolder>>, String> {
  SaveFoldersFamily._()
    : super(
        retry: null,
        name: r'saveFoldersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Ordner für "Gespeichert".

  SaveFoldersProvider call(String profileId) =>
      SaveFoldersProvider._(argument: profileId, from: this);

  @override
  String toString() => r'saveFoldersProvider';
}

/// Vormerkungen des Hauptprofils für ein Produkt.

@ProviderFor(productEarmarks)
final productEarmarksProvider = ProductEarmarksFamily._();

/// Vormerkungen des Hauptprofils für ein Produkt.

final class ProductEarmarksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Earmark>>,
          List<Earmark>,
          FutureOr<List<Earmark>>
        >
    with $FutureModifier<List<Earmark>>, $FutureProvider<List<Earmark>> {
  /// Vormerkungen des Hauptprofils für ein Produkt.
  ProductEarmarksProvider._({
    required ProductEarmarksFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productEarmarksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productEarmarksHash();

  @override
  String toString() {
    return r'productEarmarksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Earmark>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Earmark>> create(Ref ref) {
    final argument = this.argument as String;
    return productEarmarks(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductEarmarksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productEarmarksHash() => r'a6a4a2497cfead898e5b3b7bd1304f581998f025';

/// Vormerkungen des Hauptprofils für ein Produkt.

final class ProductEarmarksFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Earmark>>, String> {
  ProductEarmarksFamily._()
    : super(
        retry: null,
        name: r'productEarmarksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Vormerkungen des Hauptprofils für ein Produkt.

  ProductEarmarksProvider call(String productId) =>
      ProductEarmarksProvider._(argument: productId, from: this);

  @override
  String toString() => r'productEarmarksProvider';
}
