import 'package:material_ui/material_ui.dart';

import '../i18n/generated/app_localizations.dart';
import 'app_failure.dart';

extension AppFailureMessage on AppFailure {
  String message(AppLocalizations l10n) => switch (this) {
    NetworkFailure() => l10n.errorNetwork,
    NotAllowedFailure() => l10n.errorNotAllowed,
    NotSignedInFailure() => l10n.errorNotSignedIn,
    InvalidCodeFailure() => l10n.errorInvalidCode,
    RateLimitedFailure() => l10n.errorRateLimited,
    NotFoundFailure() => l10n.errorNotFound,
    InvalidInputFailure() => l10n.errorInvalidInput,
    ConflictFailure() => l10n.errorConflict,
    NotConfiguredFailure() ||
    CancelledFailure() ||
    UnexpectedFailure() => l10n.errorGeneric,
  };
}

/// Zeigt einen Fehler als Snackbar (Abbruch durch den Nutzer wird ignoriert).
void showFailure(BuildContext context, Object error) {
  final failure = AppFailure.from(error);
  if (failure is CancelledFailure) return;
  final l10n = AppLocalizations.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(failure.message(l10n))));
}
