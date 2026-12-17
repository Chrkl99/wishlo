// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gift_group_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(giftGroups)
final giftGroupsProvider = GiftGroupsProvider._();

final class GiftGroupsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<GiftGroup>>,
          List<GiftGroup>,
          FutureOr<List<GiftGroup>>
        >
    with $FutureModifier<List<GiftGroup>>, $FutureProvider<List<GiftGroup>> {
  GiftGroupsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'giftGroupsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$giftGroupsHash();

  @$internal
  @override
  $FutureProviderElement<List<GiftGroup>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<GiftGroup>> create(Ref ref) {
    return giftGroups(ref);
  }
}

String _$giftGroupsHash() => r'5875a26c185c6b0b9ce4f40e59d3173d678980f9';

@ProviderFor(groupNotices)
final groupNoticesProvider = GroupNoticesProvider._();

final class GroupNoticesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<GroupNotice>>,
          List<GroupNotice>,
          FutureOr<List<GroupNotice>>
        >
    with
        $FutureModifier<List<GroupNotice>>,
        $FutureProvider<List<GroupNotice>> {
  GroupNoticesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupNoticesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupNoticesHash();

  @$internal
  @override
  $FutureProviderElement<List<GroupNotice>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<GroupNotice>> create(Ref ref) {
    return groupNotices(ref);
  }
}

String _$groupNoticesHash() => r'734f246632dfb250557f1eaa2ee0e55263ecc700';

/// Zählt Realtime-Änderungen an Topf/Zahlungen einer Gruppe.

@ProviderFor(groupChanges)
final groupChangesProvider = GroupChangesFamily._();

/// Zählt Realtime-Änderungen an Topf/Zahlungen einer Gruppe.

final class GroupChangesProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  /// Zählt Realtime-Änderungen an Topf/Zahlungen einer Gruppe.
  GroupChangesProvider._({
    required GroupChangesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'groupChangesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$groupChangesHash();

  @override
  String toString() {
    return r'groupChangesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    final argument = this.argument as String;
    return groupChanges(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GroupChangesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$groupChangesHash() => r'4197dba6f8c9c9a7d50a2ca8c85c78be21eb4e9e';

/// Zählt Realtime-Änderungen an Topf/Zahlungen einer Gruppe.

final class GroupChangesFamily extends $Family
    with $FunctionalFamilyOverride<Stream<int>, String> {
  GroupChangesFamily._()
    : super(
        retry: null,
        name: r'groupChangesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Zählt Realtime-Änderungen an Topf/Zahlungen einer Gruppe.

  GroupChangesProvider call(String groupId) =>
      GroupChangesProvider._(argument: groupId, from: this);

  @override
  String toString() => r'groupChangesProvider';
}

/// Details einer Gruppe; lädt bei jeder Realtime-Änderung neu (Fortschritt live).

@ProviderFor(giftGroup)
final giftGroupProvider = GiftGroupFamily._();

/// Details einer Gruppe; lädt bei jeder Realtime-Änderung neu (Fortschritt live).

final class GiftGroupProvider
    extends
        $FunctionalProvider<
          AsyncValue<GiftGroup>,
          GiftGroup,
          FutureOr<GiftGroup>
        >
    with $FutureModifier<GiftGroup>, $FutureProvider<GiftGroup> {
  /// Details einer Gruppe; lädt bei jeder Realtime-Änderung neu (Fortschritt live).
  GiftGroupProvider._({
    required GiftGroupFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'giftGroupProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$giftGroupHash();

  @override
  String toString() {
    return r'giftGroupProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<GiftGroup> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<GiftGroup> create(Ref ref) {
    final argument = this.argument as String;
    return giftGroup(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GiftGroupProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$giftGroupHash() => r'1de95db281cbad59f6b6a9b0f59a8cde33fbf0e8';

/// Details einer Gruppe; lädt bei jeder Realtime-Änderung neu (Fortschritt live).

final class GiftGroupFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<GiftGroup>, String> {
  GiftGroupFamily._()
    : super(
        retry: null,
        name: r'giftGroupProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Details einer Gruppe; lädt bei jeder Realtime-Änderung neu (Fortschritt live).

  GiftGroupProvider call(String groupId) =>
      GiftGroupProvider._(argument: groupId, from: this);

  @override
  String toString() => r'giftGroupProvider';
}

@ProviderFor(groupInvite)
final groupInviteProvider = GroupInviteFamily._();

final class GroupInviteProvider
    extends
        $FunctionalProvider<
          AsyncValue<GroupInvite?>,
          GroupInvite?,
          FutureOr<GroupInvite?>
        >
    with $FutureModifier<GroupInvite?>, $FutureProvider<GroupInvite?> {
  GroupInviteProvider._({
    required GroupInviteFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'groupInviteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$groupInviteHash();

  @override
  String toString() {
    return r'groupInviteProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<GroupInvite?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<GroupInvite?> create(Ref ref) {
    final argument = this.argument as String;
    return groupInvite(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GroupInviteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$groupInviteHash() => r'd92d61d48509e8a73a6467ca38a6464d37934e5b';

final class GroupInviteFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<GroupInvite?>, String> {
  GroupInviteFamily._()
    : super(
        retry: null,
        name: r'groupInviteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GroupInviteProvider call(String token) =>
      GroupInviteProvider._(argument: token, from: this);

  @override
  String toString() => r'groupInviteProvider';
}

@ProviderFor(groupQuote)
final groupQuoteProvider = GroupQuoteFamily._();

final class GroupQuoteProvider
    extends
        $FunctionalProvider<
          AsyncValue<GroupQuote>,
          GroupQuote,
          FutureOr<GroupQuote>
        >
    with $FutureModifier<GroupQuote>, $FutureProvider<GroupQuote> {
  GroupQuoteProvider._({
    required GroupQuoteFamily super.from,
    required (int, int, {int members}) super.argument,
  }) : super(
         retry: null,
         name: r'groupQuoteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$groupQuoteHash();

  @override
  String toString() {
    return r'groupQuoteProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<GroupQuote> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<GroupQuote> create(Ref ref) {
    final argument = this.argument as (int, int, {int members});
    return groupQuote(ref, argument.$1, argument.$2, members: argument.members);
  }

  @override
  bool operator ==(Object other) {
    return other is GroupQuoteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$groupQuoteHash() => r'19d6f1d7445c806a6fbc7a0677ea505af0ca2db0';

final class GroupQuoteFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<GroupQuote>,
          (int, int, {int members})
        > {
  GroupQuoteFamily._()
    : super(
        retry: null,
        name: r'groupQuoteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  GroupQuoteProvider call(int giftCents, int bufferCents, {int members = 1}) =>
      GroupQuoteProvider._(
        argument: (giftCents, bufferCents, members: members),
        from: this,
      );

  @override
  String toString() => r'groupQuoteProvider';
}

/// Alle Aktionen rund um Gruppen und Geld. keepAlive, damit ein Aufruf nicht
/// abbricht, wenn der Bildschirm dabei geschlossen wird.

@ProviderFor(GiftGroupActions)
final giftGroupActionsProvider = GiftGroupActionsProvider._();

/// Alle Aktionen rund um Gruppen und Geld. keepAlive, damit ein Aufruf nicht
/// abbricht, wenn der Bildschirm dabei geschlossen wird.
final class GiftGroupActionsProvider
    extends $NotifierProvider<GiftGroupActions, void> {
  /// Alle Aktionen rund um Gruppen und Geld. keepAlive, damit ein Aufruf nicht
  /// abbricht, wenn der Bildschirm dabei geschlossen wird.
  GiftGroupActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'giftGroupActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$giftGroupActionsHash();

  @$internal
  @override
  GiftGroupActions create() => GiftGroupActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$giftGroupActionsHash() => r'9d6345843ce4bbc5e8bb844be811ab7db7e111c6';

/// Alle Aktionen rund um Gruppen und Geld. keepAlive, damit ein Aufruf nicht
/// abbricht, wenn der Bildschirm dabei geschlossen wird.

abstract class _$GiftGroupActions extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
