import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/config/env.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/widgets/snack.dart';
import '../../../chat/presentation/share_to_chat_sheet.dart';
import '../../../prices/data/prices_repository.dart';
import '../../../prices/presentation/shop_links_sheet.dart';
import '../../../profile/domain/profile.dart';
import '../../../profile/presentation/my_profiles_controller.dart';
import '../../../search/data/search_repository.dart';
import '../../../search/presentation/widgets/search_widgets.dart';
import '../../data/feed_repository.dart';
import '../../domain/feed_item.dart';
import '../feed_controller.dart';
import '../sheets/comments_sheet.dart';
import '../sheets/earmark_sheet.dart';
import '../sheets/report_sheet.dart';
import '../sheets/save_folder_sheet.dart';
import '../sheets/video_menu_sheet.dart';

/// Alle Aktionen auf einem Feed-Video mit Rückmeldung an den Nutzer.
class FeedActions {
  FeedActions(
    this.context,
    this.ref, {
    required this.profile,
    required this.tab,
    this.friendId,
  });

  final BuildContext context;
  final WidgetRef ref;
  final Profile profile;
  final FeedTab tab;
  final String? friendId;

  FeedController get _controller => ref.read(
    feedControllerProvider(profile.id, tab, friendId: friendId).notifier,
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

  String get _likedMessage =>
      profile.isChild ? _l10n.feedLikedFor(profile.name) : _l10n.feedLikedForMe;

  Future<void> toggleLike(FeedItem item) => _run(
    () => _controller.toggleLike(item.videoId),
    success: item.liked ? null : _likedMessage,
  );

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
    final rating = await askSatisfaction(context);
    if (!context.mounted) return;
    if (rating == null) {
      showSnack(context, l10n.feedOwnedSnack);
      return;
    }
    await _run(
      () => ref
          .read(searchRepositoryProvider)
          .rateOwned(
            profileId: profile.id,
            productId: item.productId,
            rating: rating,
          ),
      success: l10n.satisfactionThanks,
    );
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

  /// "Weitere Shops": alle Links des Videos mit Preisen.
  Future<void> moreShops(FeedItem item) => ShopLinksSheet.show(
    context,
    videoId: item.videoId,
    productTitle: item.productTitle,
    onOpen: (p) => toShop(item, linkId: p.linkId),
  );

  /// Rabattcode in die Zwischenablage.
  Future<void> copyCode(FeedItem item) async {
    final code = item.discountCode;
    if (code == null) return;
    final l10n = _l10n;
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) showSnack(context, l10n.feedCodeCopied);
  }

  /// "Ich hab's gekauft": Wunsch wandert nach "Hab ich schon" (besorgt).
  /// Rückgängig stellt auch den Wunsch wieder her.
  Future<void> markBought(FeedItem item) async {
    if (item.owned) return;
    final l10n = _l10n;
    final wasLiked = item.liked;
    try {
      await _controller.setReaction(item.videoId, Reaction.owned, true);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
      return;
    }
    if (!context.mounted) return;
    showSnack(
      context,
      l10n.feedBoughtSnack,
      action: SnackBarAction(
        key: const Key('bought-undo'),
        label: l10n.actionUndo,
        onPressed: () => _run(() async {
          await _controller.setReaction(item.videoId, Reaction.owned, false);
          if (wasLiked) {
            await _controller.setReaction(item.videoId, Reaction.like, true);
          }
        }),
      ),
    );
  }

  /// In einen Chat senden (als Karte) oder über das System teilen.
  /// Kinderprofile haben keinen Chat: dort direkt das System-Teilen.
  Future<void> share(FeedItem item) async {
    final kid = ref.read(activeProfileProvider)?.isChild ?? false;
    if (!kid) {
      final target = await askShareTarget(context);
      if (target == null || !context.mounted) return;
      if (target == ShareTarget.chat) {
        final sent = await ShareToChatSheet.show(
          context,
          videoId: item.videoId,
        );
        if (sent) _controller.recordShare(item.videoId);
        return;
      }
    }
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

  Future<void> menu(FeedItem item) async {
    final choice = await showVideoMenu(context, item);
    if (!context.mounted) return;
    switch (choice) {
      case VideoMenuChoice.notInterested:
        await notInterested(item);
      case VideoMenuChoice.toggleOwned:
        await toggleOwned(item);
      case VideoMenuChoice.report:
        await report(item);
      case null:
        break;
    }
  }
}
