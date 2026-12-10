// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Einwilligung: null = noch nicht gefragt, sonst ja/nein (jederzeit änderbar).

@ProviderFor(AnalyticsConsent)
final analyticsConsentProvider = AnalyticsConsentProvider._();

/// Einwilligung: null = noch nicht gefragt, sonst ja/nein (jederzeit änderbar).
final class AnalyticsConsentProvider
    extends $NotifierProvider<AnalyticsConsent, bool?> {
  /// Einwilligung: null = noch nicht gefragt, sonst ja/nein (jederzeit änderbar).
  AnalyticsConsentProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsConsentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsConsentHash();

  @$internal
  @override
  AnalyticsConsent create() => AnalyticsConsent();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool?>(value),
    );
  }
}

String _$analyticsConsentHash() => r'ce863f77f96205c68aca56227368b8312bc70881';

/// Einwilligung: null = noch nicht gefragt, sonst ja/nein (jederzeit änderbar).

abstract class _$AnalyticsConsent extends $Notifier<bool?> {
  bool? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool?, bool?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool?, bool?>,
              bool?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Zählt App-Starts (1 = erste Sitzung, für „Likes in der ersten Sitzung“).

@ProviderFor(analyticsSession)
final analyticsSessionProvider = AnalyticsSessionProvider._();

/// Zählt App-Starts (1 = erste Sitzung, für „Likes in der ersten Sitzung“).

final class AnalyticsSessionProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// Zählt App-Starts (1 = erste Sitzung, für „Likes in der ersten Sitzung“).
  AnalyticsSessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsSessionHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return analyticsSession(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$analyticsSessionHash() => r'57907aab8e19ffa0379ade1baf95f7986e533b62';

/// Roh-Senke (PostHog oder Mock). In Tests überschreiben.

@ProviderFor(analyticsSink)
final analyticsSinkProvider = AnalyticsSinkProvider._();

/// Roh-Senke (PostHog oder Mock). In Tests überschreiben.

final class AnalyticsSinkProvider
    extends $FunctionalProvider<Analytics, Analytics, Analytics>
    with $Provider<Analytics> {
  /// Roh-Senke (PostHog oder Mock). In Tests überschreiben.
  AnalyticsSinkProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsSinkProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsSinkHash();

  @$internal
  @override
  $ProviderElement<Analytics> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Analytics create(Ref ref) {
    return analyticsSink(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Analytics value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Analytics>(value),
    );
  }
}

String _$analyticsSinkHash() => r'f3adfbeed85f4624d4cc149c6038b4ea1f74744c';

@ProviderFor(analytics)
final analyticsProvider = AnalyticsProvider._();

final class AnalyticsProvider
    extends $FunctionalProvider<Analytics, Analytics, Analytics>
    with $Provider<Analytics> {
  AnalyticsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsHash();

  @$internal
  @override
  $ProviderElement<Analytics> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Analytics create(Ref ref) {
    return analytics(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Analytics value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Analytics>(value),
    );
  }
}

String _$analyticsHash() => r'b2aa760821deca6357b9a2619389b533ec4b6909';
