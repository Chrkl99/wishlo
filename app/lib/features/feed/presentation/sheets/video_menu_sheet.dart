import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/feed_item.dart';

enum VideoMenuChoice { notInterested, toggleOwned, report }

/// Lange drücken auf ein Video.
Future<VideoMenuChoice?> showVideoMenu(BuildContext context, FeedItem item) =>
    showModalBottomSheet<VideoMenuChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const Key('menu-not-interested'),
                leading: const Icon(Icons.thumb_down_alt_outlined),
                title: Text(l10n.feedMenuNotInterested),
                onTap: () =>
                    Navigator.of(context).pop(VideoMenuChoice.notInterested),
              ),
              ListTile(
                key: const Key('menu-owned'),
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(
                  item.owned ? l10n.feedMenuNotOwned : l10n.feedMenuOwned,
                ),
                onTap: () =>
                    Navigator.of(context).pop(VideoMenuChoice.toggleOwned),
              ),
              ListTile(
                key: const Key('menu-report'),
                leading: const Icon(Icons.flag_outlined),
                title: Text(l10n.feedMenuReport),
                onTap: () => Navigator.of(context).pop(VideoMenuChoice.report),
              ),
            ],
          ),
        );
      },
    );
