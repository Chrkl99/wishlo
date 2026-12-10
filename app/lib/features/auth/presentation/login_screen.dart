import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/pending_link.dart';
import '../data/auth_repository.dart';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Anmeldung: E-Mail mit Code, Apple, Google.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _email.text.trim();
    await _run(() async {
      await ref.read(authRepositoryProvider).sendEmailCode(email);
      if (mounted) {
        context.push(
          Uri(
            path: AppRoutes.verifyCode,
            queryParameters: {'email': email},
          ).toString(),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final repo = ref.watch(authRepositoryProvider);
    // Kommt über einen geteilten Link: erklären, warum ein Konto nötig ist
    final pending = ref.watch(pendingLinkProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.card_giftcard,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.loginTitle,
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    ListenableBuilder(
                      listenable: pending,
                      builder: (context, _) {
                        final location = pending.location;
                        final fromGroup =
                            location != null &&
                            AppRoutes.isGroupInvite(location);
                        return Text(
                          location == null
                              ? l10n.loginSubtitle
                              : fromGroup
                              ? l10n.loginForGroup
                              : l10n.loginForSharedList,
                          key: location == null
                              ? null
                              : Key(
                                  fromGroup
                                      ? 'login-group-invite'
                                      : 'login-shared-list',
                                ),
                          style: theme.textTheme.bodyLarge,
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      key: const Key('login-email'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.send,
                      decoration: InputDecoration(
                        labelText: l10n.loginEmailLabel,
                      ),
                      validator: (v) => _emailPattern.hasMatch(v?.trim() ?? '')
                          ? null
                          : l10n.loginEmailInvalid,
                      onFieldSubmitted: (_) => _sendCode(),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('login-send-code'),
                      onPressed: _busy ? null : _sendCode,
                      child: Text(l10n.loginSendCode),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(l10n.loginOr),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _ProviderButton(
                      icon: Icons.apple,
                      label: l10n.loginWithApple,
                      available: repo.appleAvailable,
                      onPressed: _busy
                          ? null
                          : () => _run(repo.signInWithApple),
                    ),
                    const SizedBox(height: 12),
                    _ProviderButton(
                      icon: Icons.g_mobiledata,
                      label: l10n.loginWithGoogle,
                      available: repo.googleAvailable,
                      onPressed: _busy
                          ? null
                          : () => _run(repo.signInWithGoogle),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.icon,
    required this.label,
    required this.available,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool available;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OutlinedButton.icon(
      onPressed: available ? onPressed : null,
      icon: Icon(icon),
      label: Text(
        available ? label : '$label · ${l10n.loginProviderUnavailable}',
      ),
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }
}
