import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/pending_link.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/domain/birthday.dart';
import '../../profile/presentation/categories_provider.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../../profile/presentation/widgets/birthday_fields.dart';
import '../../profile/presentation/widgets/interest_chips.dart';

/// Onboarding in unter 60 Sekunden: Name -> Geburtstag -> 3–5 Interessen.
/// Profilbild und Größen werden erst später abgefragt.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _steps = 3;
  static const _minInterests = 3;

  int _step = 0;
  final _name = TextEditingController();
  Birthday? _birthday;
  Set<String> _interests = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final main = ref.read(myProfilesControllerProvider).value?.main;
    // Name aus Apple/Google oder der E-Mail vorbelegen
    _name.text = main?.name ?? '';
    _birthday = main?.birthday;
    _name.addListener(() => setState(() {}));
    // Fehlermeldungen vom Login nicht ins Onboarding mitnehmen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canContinue => switch (_step) {
    0 => _name.text.trim().isNotEmpty,
    1 => _birthday != null,
    _ => _interests.length >= _minInterests,
  };

  Future<void> _next() async {
    if (!_canContinue || _busy) return;
    if (_step < _steps - 1) {
      setState(() => _step++);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .completeOnboarding(
            name: _name.text,
            birthday: _birthday!,
            interests: _interests,
          );
      // Herkunft für die Kennzahl „geteilte Links -> Registrierung“
      final link = ref.read(pendingLinkProvider).location ?? '';
      ref.read(analyticsProvider).capture(AnalyticsEvent.signupCompleted, {
        'via': AppRoutes.isSharedList(link)
            ? 'shared_list'
            : AppRoutes.isGroupInvite(link)
            ? 'group_invite'
            : 'none',
      });
      // Router leitet nach dem Neuladen automatisch in den Feed
      await ref.read(myProfilesControllerProvider.notifier).reload();
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final (title, hint, body) = switch (_step) {
      0 => (
        l10n.onboardingNameTitle,
        null,
        TextField(
          key: const Key('onboarding-name'),
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          maxLength: 80,
          decoration: InputDecoration(labelText: l10n.onboardingNameLabel),
          onSubmitted: (_) => _next(),
        ) as Widget,
      ),
      1 => (
        l10n.onboardingBirthdayTitle,
        l10n.onboardingBirthdayHint,
        BirthdayFields(
          initial: _birthday,
          onChanged: (b) => setState(() => _birthday = b),
        ),
      ),
      _ => (
        l10n.onboardingInterestsTitle,
        l10n.onboardingInterestsHint,
        ref
            .watch(categoriesProvider)
            .when(
              data: (cats) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InterestChips(
                    categories: cats,
                    selected: _interests,
                    onChanged: (s) => setState(() => _interests = s),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.onboardingInterestsCount(_interests.length),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text(l10n.errorGeneric),
            ),
      ),
    };

    return Scaffold(
      appBar: AppBar(
        leading: _step > 0
            ? BackButton(onPressed: () => setState(() => _step--))
            : null,
        automaticallyImplyLeading: false,
        title: Text(l10n.onboardingStep(_step + 1, _steps)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: (_step + 1) / _steps),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.headlineMedium),
                    if (hint != null) ...[
                      const SizedBox(height: 8),
                      Text(hint, style: theme.textTheme.bodyLarge),
                    ],
                    const SizedBox(height: 24),
                    body,
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: FilledButton(
                key: const Key('onboarding-next'),
                onPressed: _canContinue && !_busy ? _next : null,
                child: Text(
                  _step == _steps - 1
                      ? l10n.onboardingFinish
                      : l10n.actionContinue,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
