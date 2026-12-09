import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/theme/wishlo_theme.dart';
import '../my_profiles_controller.dart';

/// Farbiger Rahmen + Hinweis, solange ein Kinderprofil aktiv ist.
class KidModeFrame extends ConsumerWidget {
  const KidModeFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeProfileProvider);
    if (active == null || !active.isChild) return child;

    final tokens = WishloTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      key: const Key('kid-mode-frame'),
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(
          color: tokens.kidModeFrame,
          width: tokens.kidModeFrameWidth,
        ),
      ),
      child: Column(
        children: [
          Material(
            color: tokens.kidModeFrame,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 6,
                  horizontal: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.child_care, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.kidModeLabel(active.name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
