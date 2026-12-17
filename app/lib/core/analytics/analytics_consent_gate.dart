import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/profile/presentation/my_profiles_controller.dart';
import '../i18n/generated/app_localizations.dart';
import 'analytics.dart';
import 'consent_sync.dart';

/// Fragt einmalig nach der Einwilligung zur Analyse und meldet den App-Start
/// sowie das Profil (pseudonyme ID, keine Namen) an die Analyse.
class AnalyticsConsentGate extends ConsumerStatefulWidget {
  const AnalyticsConsentGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AnalyticsConsentGate> createState() =>
      _AnalyticsConsentGateState();
}

class _AnalyticsConsentGateState extends ConsumerState<AnalyticsConsentGate> {
  var _opened = false;
  bool? _synced;

  /// Stand der Einwilligung an den Server melden (einmal pro Wert und Sitzung,
  /// sobald ein Konto angemeldet ist). Fehler: beim nächsten Start erneut.
  void _sync() {
    final consent = ref.read(analyticsConsentProvider);
    if (consent == null || consent == _synced || !mounted) return;
    if (ref.read(myProfilesControllerProvider).value?.main == null) return;
    _synced = consent;
    ref.read(consentSyncProvider)(consent).catchError((_) {
      if (_synced == consent) _synced = null;
    });
  }

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) => _maybeAsk());
  }

  Future<void> _maybeAsk() async {
    if (!mounted) return;
    if (ref.read(analyticsConsentProvider) == null) {
      final l10n = AppLocalizations.of(context);
      final allowed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          key: const Key('analytics-consent-dialog'),
          title: Text(l10n.analyticsConsentTitle),
          content: Text(l10n.analyticsConsentBody),
          actions: [
            TextButton(
              key: const Key('analytics-consent-no'),
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.analyticsConsentNo),
            ),
            FilledButton(
              key: const Key('analytics-consent-yes'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.analyticsConsentYes),
            ),
          ],
        ),
      );
      await ref.read(analyticsConsentProvider.notifier).set(allowed ?? false);
    }
    _sync();
    _track();
  }

  void _track() {
    if (_opened || !mounted) return;
    final main = ref.read(myProfilesControllerProvider).value?.main;
    if (main == null) return;
    _opened = true;
    final analytics = ref.read(analyticsProvider)..identify(main.id);
    analytics.capture(AnalyticsEvent.appOpened);
  }

  @override
  Widget build(BuildContext context) {
    // Profil kann nach dem ersten Frame kommen; Einwilligung kann später kommen
    ref.listen(myProfilesControllerProvider, (_, _) {
      _sync();
      _track();
    });
    ref.listen(analyticsConsentProvider, (_, allowed) {
      _sync();
      if (allowed == true) {
        _opened = false;
        _track();
      }
    });
    return widget.child;
  }
}
