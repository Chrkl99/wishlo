import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/config/env.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/storage/preferences.dart';
import '../../../../core/widgets/snack.dart';
import '../../../chat/presentation/share_to_chat_sheet.dart';
import '../../../prices/data/prices_repository.dart';
import '../../../profile/domain/profile.dart';
import '../../../profile/presentation/friends_controller.dart';
import '../../../profile/presentation/my_profiles_controller.dart';
import '../../../search/data/search_repository.dart';
import '../../../search/presentation/search_controller.dart';
import '../../../search/presentation/widgets/search_widgets.dart';
import '../../data/feed_repository.dart';
import '../../domain/feed_item.dart';
import '../feed_controller.dart';
import '../sheets/comments_sheet.dart';
import '../sheets/earmark_sheet.dart';
import '../sheets/gift_menu_sheet.dart';
import '../sheets/report_sheet.dart';
import '../sheets/save_folder_sheet.dart';
import '../sheets/video_menu_sheet.dart';
import '../sheets/wish_target_sheet.dart';
import '../../../wishlist/presentation/widgets/wish_sheets.dart';
import '../../../wishlist/presentation/wishlist_controller.dart';

/// Alle Aktionen auf einem Feed-Video mit Rückmeldung an den Nutzer.
class FeedActions {
  FeedActions(
    this.context,
    this.ref, {
    required this.profile,
    required this.tab,
    this.friendId,
    this.friendMode,
  });

  final BuildContext context;
  final WidgetRef ref;
  final Profile profile;
  final FeedTab tab;
  final String? friendId;
  final FriendFeedMode? friendMode;

  FeedController get _controller => ref.read(
    feedControllerProvider(
      profile.id,
      tab,
      friendId: friendId,
      friendMode: friendMode,
    ).notifier,
  );
  AppLocalizations get _l10n => AppLocalizations.of(context);

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    try {
      await action();
      if (success != null && context.mounted) showSnack(context, success);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  String get _wishedMessage => profile.isChild || profile.isContact
      ? _l10n.feedWishedFor(profile.name)
      : _l10n.feedWishedSnack;

  static const likeHintKey = 'like_hint_seen';

  /// Herz: nur "gefällt mir", kommt nicht ins Wunschprofil. Beim ersten
  /// Like einmal erklären, dass es für den eigenen Feed zählt.
  Future<void> toggleLike(FeedItem item) async {
    final firstLike = !item.liked && _shouldExplainLike();
    await _run(() => _controller.toggleLike(item.videoId));
    if (firstLike && context.mounted) _explainLike(item);
  }

  bool _shouldExplainLike() =>
      profile.type == ProfileType.main &&
      !(ref.read(sharedPreferencesProvider).getBool(likeHintKey) ?? false);

  void _explainLike(FeedItem item) {
    ref.read(sharedPreferencesProvider).setBool(likeHintKey, true);
    // ausgewählter Freund, sonst der Freund, von dem das Video stammt
    final forId = friendId ?? item.friendProfileId;
    final name = friendId != null ? _friendName() : item.friendName;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: const Key('like-hint'),
          duration: const Duration(seconds: 8),
          content: Text(_l10n.feedLikeHint),
          action: name == null || forId == null
              ? null
              : SnackBarAction(
                  key: const Key('like-hint-earmark'),
                  label: _l10n.feedLikeHintEarmark(name),
                  onPressed: () => _earmarkForFriend(item, forId, name),
                ),
        ),
      );
  }

  /// Name des gerade ausgewählten Freundes bzw. Profils ohne App.
  String? _friendName() {
    final id = friendId;
    if (id == null) return null;
    final contact = ref.read(myProfilesControllerProvider).value?.byId(id);
    if (contact != null && contact.isContact) return contact.name;
    return ref
        .read(friendsControllerProvider)
        .value
        ?.friends
        .where((f) => f.profileId == id)
        .firstOrNull
        ?.name;
  }

  Future<void> _earmarkForFriend(
    FeedItem item,
    String forProfileId,
    String name,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = _l10n;
    try {
      final me = await ref.read(myProfilesControllerProvider.future);
      await ref
          .read(feedRepositoryProvider)
          .addEarmark(
            mainProfileId: me.main.id,
            productId: item.productId,
            videoId: item.videoId,
            forProfileId: forProfileId,
          );
      ref.invalidate(myEarmarksProvider);
      _controller.setEarmarked(item.videoId, true);
      messenger.showSnackBar(SnackBar(content: Text(l10n.earmarkDone(name))));
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  /// "Wünsch ich mir": ins Wunschprofil.
  Future<void> toggleWish(FeedItem item) => _run(
    () => _controller.toggleWish(item.videoId),
    success: item.wished ? null : _wishedMessage,
  );

  /// "Wünsche ich mir": gleich fragen, auf welche Liste (oder neue
  /// Anlass-Liste anlegen). Landet immer auch in "Wünsche".
  Future<void> wishInto(FeedItem item) async {
    final target = await showWishTarget(context, profile.id);
    if (target == null || !context.mounted) return;
    final lists = ref.read(wishlistActionsProvider(profile.id).notifier);
    String? listId;
    String? title;
    switch (target) {
      case WishTargetList(:final list) when !list.isDefault:
        listId = list.id;
        title = list.title;
      case WishTargetList():
        break;
      case WishTargetNew():
        final v = await ListEditSheet.show(
          context,
          allowPartners: !profile.isChild && !profile.isContact,
        );
        if (v == null || !context.mounted) return;
        try {
          listId = await lists.create(
            title: v.title,
            occasion: v.occasion,
            budgetCents: v.budgetCents,
            eventDate: v.eventDate,
            partners: v.partners,
          );
          title = v.title;
        } catch (e) {
          if (context.mounted) showFailure(context, e);
          return;
        }
    }
    try {
      await _controller.toggleWish(item.videoId);
      if (listId != null) await lists.add(listId, [item.productId]);
      if (context.mounted) {
        showSnack(
          context,
          title != null ? _l10n.wishAddedToList(title) : _wishedMessage,
        );
      }
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  /// Doppeltipp: nur hinzufügen, nie entfernen.
  Future<void> likeOnly(FeedItem item) async {
    if (item.liked) return;
    await toggleLike(item);
  }

  /// "Hab ich": danach kurz fragen, wie zufrieden man damit ist.
  Future<void> toggleOwned(FeedItem item) async {
    if (item.owned) {
      return _run(
        () => _controller.setReaction(item.videoId, Reaction.owned, false),
      );
    }
    final l10n = _l10n;
    try {
      await _controller.setReaction(item.videoId, Reaction.owned, true);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
      return;
    }
    if (!context.mounted) return;
    final feedback = await askOwnedFeedback(context);
    if (!context.mounted) return;
    if (feedback == null) {
      showSnack(context, l10n.feedOwnedSnack);
      return;
    }
    try {
      await ref
          .read(searchRepositoryProvider)
          .rateOwned(
            profileId: profile.id,
            productId: item.productId,
            rating: feedback.rating,
            comment: feedback.comment,
          );
    } catch (e) {
      if (context.mounted) showFailure(context, e);
      return;
    }
    if (!context.mounted) return;
    if (feedback.isNegative) {
      // Negative Erfahrung: Ähnliches (gleiche Kategorie) kommt seltener.
      // Hier sofort sichtbar, dauerhaft über das Gewicht im Backend.
      _controller.dropSimilar(item);
      showSnack(context, l10n.ownedNegativeSnack);
    } else {
      showSnack(context, l10n.satisfactionThanks);
    }
  }

  Future<void> notInterested(FeedItem item) => _run(
    () => _controller.notInterested(item.videoId),
    success: _l10n.feedNotInterestedSnack,
  );

  /// Tippen: sofort speichern (ohne Ordner) oder wieder entfernen.
  Future<void> toggleSave(FeedItem item) async {
    final l10n = _l10n;
    if (item.saved) {
      return _run(
        () => _controller.setSaved(item.videoId, false),
        success: l10n.feedUnsavedSnack,
      );
    }
    try {
      await _controller.setSaved(item.videoId, true);
      if (!context.mounted) return;
      showSnack(
        context,
        l10n.feedSavedSnack,
        action: SnackBarAction(
          label: l10n.feedChooseFolder,
          onPressed: () => saveToFolder(item),
        ),
      );
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  /// Lange drücken auf "Merken" oder über die Snackbar: Ordner wählen.
  Future<void> saveToFolder(FeedItem item) async {
    final choice = await chooseSaveFolder(context, profile.id);
    if (choice == null || !context.mounted) return;
    final l10n = _l10n;
    await _run(
      () =>
          _controller.setSaved(item.videoId, true, folderId: choice.folder?.id),
      success: choice.folder == null
          ? l10n.feedSavedSnack
          : l10n.foldersSavedIn(choice.folder!.name),
    );
  }

  Future<void> earmark(FeedItem item) async {
    final result = await showEarmarkSheet(
      context,
      productId: item.productId,
      videoId: item.videoId,
      productTitle: item.productTitle,
      priceCents: item.priceFromCents,
    );
    if (result != null) _controller.setEarmarked(item.videoId, result);
  }

  Future<void> comments(FeedItem item) => showCommentsSheet(
    context,
    videoId: item.videoId,
    onCountChanged: (n) => _controller.setCommentCount(item.videoId, n),
  );

  /// "Zum Shop": Backend zählt den Klick und wählt den Link
  /// (Wishlo: niedrigster aktueller Preis; gesponsert: Creator-Link).
  Future<void> toShop(FeedItem item, {String? linkId}) async {
    final l10n = _l10n;
    try {
      final url = await ref
          .read(pricesRepositoryProvider)
          .openShop(item.videoId, linkId: linkId);
      final ok = await ref.read(linkOpenerProvider)(Uri.parse(url));
      if (!ok && context.mounted) showSnack(context, l10n.offersOpenFailed);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  /// Rabattcode in die Zwischenablage.
  Future<void> copyCode(FeedItem item) async {
    final code = item.discountCode;
    if (code == null) return;
    final l10n = _l10n;
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) showSnack(context, l10n.feedCodeCopied);
  }

  /// In einen Chat senden (als Karte) oder über das System teilen.
  /// Kinderprofile haben keinen Chat: dort direkt das System-Teilen.
  /// Senden-Pfeil: nur an Chats in der App.
  Future<void> send(FeedItem item) async {
    final sent = await ShareToChatSheet.show(context, videoId: item.videoId);
    if (sent) _controller.recordShare(item.videoId);
  }

  /// "…" → "Link teilen": nach außen (WhatsApp & Co.).
  Future<void> shareLink(FeedItem item) async {
    final url = '${MediaEnv.shareBaseUrl}/v/${item.videoId}';
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: _l10n.shareText(item.productTitle, url),
          subject: item.productTitle,
        ),
      );
      _controller.recordShare(item.videoId);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  Future<void> report(FeedItem item) async {
    final report = await askVideoReport(context);
    if (report == null || !context.mounted) return;
    final l10n = _l10n;
    await _run(() async {
      final me = await ref.read(myProfilesControllerProvider.future);
      await ref
          .read(feedRepositoryProvider)
          .report(
            reporterProfileId: me.main.id,
            target: ReportTarget.video,
            targetId: item.videoId,
            reason: report.reason,
            details: report.details,
          );
      _controller.removeItem(item.videoId);
    }, success: l10n.reportThanks);
  }

  /// 🎁: "Wünsch ich mir", "Als Idee für…" oder "Hab ich schon".
  Future<void> giftMenu(
    FeedItem item, {
    required bool kidMode,
    String? forName,
  }) async {
    final choice = await showGiftMenu(
      context,
      item,
      kidMode: kidMode,
      forName: forName,
    );
    if (!context.mounted) return;
    switch (choice) {
      case GiftMenuChoice.wish:
        await (item.wished ? toggleWish(item) : wishInto(item));
      case GiftMenuChoice.earmark:
        await earmark(item);
      case GiftMenuChoice.owned:
        await toggleOwned(item);
      case null:
        break;
    }
  }

  Future<void> menu(FeedItem item) async {
    final choice = await showVideoMenu(context, item);
    if (!context.mounted) return;
    switch (choice) {
      case VideoMenuChoice.save:
        await toggleSave(item);
      case VideoMenuChoice.shareLink:
        await shareLink(item);
      case VideoMenuChoice.notInterested:
        await notInterested(item);
      case VideoMenuChoice.report:
        await report(item);
      case null:
        break;
    }
  }
}
