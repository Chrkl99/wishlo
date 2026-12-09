import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../data/auth_repository.dart';

/// 6-stelligen Code aus der E-Mail eingeben. Nach erfolgreicher Prüfung
/// leitet der Router automatisch weiter (Onboarding oder Feed).
class VerifyCodeScreen extends ConsumerStatefulWidget {
  const VerifyCodeScreen({required this.email, super.key});

  final String email;

  @override
  ConsumerState<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends ConsumerState<VerifyCodeScreen> {
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.text.trim().length != 6 || _busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .verifyEmailCode(email: widget.email, code: _code.text);
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(authRepositoryProvider).sendEmailCode(widget.email);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.verifyResent)));
      }
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.verifyTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.verifySubtitle(widget.email),
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              TextField(
                key: const Key('verify-code'),
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: 6,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  letterSpacing: 12,
                ),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: l10n.verifyCodeLabel,
                  counterText: '',
                ),
                onChanged: (v) {
                  if (v.length == 6) _verify();
                },
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('verify-submit'),
                onPressed: _busy ? null : _verify,
                child: Text(l10n.actionContinue),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: _resend, child: Text(l10n.verifyResend)),
              TextButton(
                onPressed: () => context.pop(),
                child: Text(l10n.verifyChangeEmail),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
