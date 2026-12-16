import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/feed_item.dart';

enum VideoMenuChoice { save, shareLink, notInterested, report }

/// "⋯" in der Seitenleiste oder lange drücken auf ein Video.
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
                key: const Key('menu-save'),
                leading: Icon(
                  item.saved ? Icons.bookmark : Icons.bookmark_border,
                ),
                title: Text(
                  item.saved ? l10n.feedMenuUnsave : l10n.actionSaveVideo,
                ),
                onTap: () => Navigator.of(context).pop(VideoMenuChoice.save),
              ),
              ListTile(
                key: const Key('menu-share-link'),
                leading: const Icon(Icons.ios_share),
                title: Text(l10n.feedMenuShareLink),
                subtitle: Text(l10n.feedMenuShareLinkHint),
                onTap: () =>
                    Navigator.of(context).pop(VideoMenuChoice.shareLink),
              ),
              ListTile(
                key: const Key('menu-not-interested'),
                leading: const Icon(Icons.thumb_down_alt_outlined),
                title: Text(l10n.feedMenuNotInterested),
                onTap: () =>
                    Navigator.of(context).pop(VideoMenuChoice.notInterested),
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
