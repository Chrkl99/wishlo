import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/feed_item.dart';

enum GiftMenuChoice { wish, earmark, owned }

/// 🎁 in der Seitenleiste: Wunsch, Idee für jemanden, Hab ich schon.
/// Kinderprofil und Profile ohne App: ohne "Als Idee für…".
Future<GiftMenuChoice?> showGiftMenu(
  BuildContext context,
  FeedItem item, {
  required bool kidMode,
  String? forName,
}) => showModalBottomSheet<GiftMenuChoice>(
  context: context,
  showDragHandle: true,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget? check(bool on) =>
        on ? Icon(Icons.check_circle, color: scheme.primary) : null;
    return SafeArea(
      child: Column(
        key: const Key('gift-menu'),
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('action-wish'),
            leading: Icon(item.wished ? Icons.redeem : Icons.redeem_outlined),
            title: Text(
              forName != null ? l10n.contactTabLikes(forName) : l10n.actionWish,
            ),
            trailing: check(item.wished),
            onTap: () => Navigator.of(context).pop(GiftMenuChoice.wish),
          ),
          if (!kidMode && forName == null)
            ListTile(
              key: const Key('action-earmark'),
              leading: const Icon(Icons.lightbulb_outline),
              title: Text(l10n.actionEarmarkShort),
              subtitle: Text(l10n.earmarkPrivateHint),
              trailing: check(item.earmarked),
              onTap: () => Navigator.of(context).pop(GiftMenuChoice.earmark),
            ),
          ListTile(
            key: const Key('action-owned'),
            leading: Icon(
              item.owned ? Icons.inventory_2 : Icons.inventory_2_outlined,
            ),
            title: Text(
              item.owned
                  ? l10n.feedMenuNotOwned
                  : forName != null
                  ? l10n.contactTabOwned(forName)
                  : l10n.actionOwnedLong,
            ),
            subtitle: item.owned ? null : Text(l10n.feedGiftOwnedHint),
            trailing: check(item.owned),
            onTap: () => Navigator.of(context).pop(GiftMenuChoice.owned),
          ),
        ],
      ),
    );
  },
);
