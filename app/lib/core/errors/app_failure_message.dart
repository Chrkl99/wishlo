import '../i18n/generated/app_localizations.dart';
import 'app_failure.dart';

extension AppFailureMessage on AppFailure {
  String message(AppLocalizations l10n) => switch (this) {
    NetworkFailure() => l10n.errorNetwork,
    NotAllowedFailure() => l10n.errorNotAllowed,
    NotSignedInFailure() => l10n.errorNotSignedIn,
    NotConfiguredFailure() || UnexpectedFailure() => l10n.errorGeneric,
  };
}
