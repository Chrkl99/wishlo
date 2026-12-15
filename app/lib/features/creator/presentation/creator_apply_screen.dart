import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/snack.dart';
import '../domain/creator_status.dart';
import 'creator_controller.dart';

/// Bewerbungsformular: Anzeigename, Instagram-/TikTok-Link, Follower,
/// Beschreibung und zwei Pflicht-Zustimmungen.
class CreatorApplyScreen extends ConsumerStatefulWidget {
  const CreatorApplyScreen({super.key});

  @override
  ConsumerState<CreatorApplyScreen> createState() => _CreatorApplyScreenState();
}

class _CreatorApplyScreenState extends ConsumerState<CreatorApplyScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _social = TextEditingController();
  final _followers = TextEditingController();
  final _description = TextEditingController();
  var _guidelines = false;
  var _terms = false;
  var _showConsentError = false;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    // Bei erneuter Bewerbung den bisherigen Anzeigenamen vorschlagen
    final previous = ref.read(creatorStatusControllerProvider).value;
    _name.text = previous?.displayName ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _social.dispose();
    _followers.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final valid = _form.currentState!.validate();
    final consent = _guidelines && _terms;
    setState(() => _showConsentError = !consent);
    if (!valid || !consent) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(creatorStatusControllerProvider.notifier)
          .apply(
            CreatorApplication(
              displayName: _name.text,
              socialUrl: normalizeSocialUrl(_social.text)!,
              followerCount: parseFollowerCount(_followers.text)!,
              description: _description.text,
              acceptGuidelines: _guidelines,
              acceptTerms: _terms,
            ),
          );
      if (!mounted) return;
      showSnack(context, l10n.creatorSubmitted);
      context.pop();
    } catch (e) {
      if (!mounted) return;
      final failure = AppFailure.from(e);
      showSnack(
        context,
        failure is ConflictFailure
            ? l10n.creatorAlreadyPending
            : failure.message(l10n),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showText(String title, String text) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(text),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.creatorApplyTitle)),
      body: Form(
        key: _form,
        // Kein ListView: alle Felder bleiben aufgebaut, damit validate() sie prüft
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.creatorApplyIntro),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('creator-name'),
                controller: _name,
                maxLength: 50,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.creatorFieldDisplayName,
                  hintText: l10n.creatorFieldDisplayNameHint,
                ),
                validator: (v) {
                  final n = v?.trim().length ?? 0;
                  return n < 2 || n > 50 ? l10n.creatorErrorDisplayName : null;
                },
              ),
              TextFormField(
                key: const Key('creator-social'),
                controller: _social,
                keyboardType: TextInputType.url,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.creatorFieldSocial,
                  hintText: l10n.creatorFieldSocialHint,
                ),
                validator: (v) => normalizeSocialUrl(v ?? '') == null
                    ? l10n.creatorErrorSocial
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('creator-followers'),
                controller: _followers,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.creatorFieldFollowers,
                ),
                validator: (v) => parseFollowerCount(v ?? '') == null
                    ? l10n.creatorErrorFollowers
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('creator-description'),
                controller: _description,
                maxLength: 500,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: l10n.creatorFieldDescription,
                  hintText: l10n.creatorFieldDescriptionHint,
                  alignLabelWithHint: true,
                ),
                validator: (v) {
                  final n = v?.trim().length ?? 0;
                  return n < 10 || n > 500
                      ? l10n.creatorErrorDescription
                      : null;
                },
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                key: const Key('creator-accept-guidelines'),
                value: _guidelines,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (v) => setState(() => _guidelines = v ?? false),
                title: Text(l10n.creatorAcceptGuidelines),
                subtitle: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const Key('creator-read-guidelines'),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => _showText(
                      l10n.creatorGuidelinesTitle,
                      l10n.creatorGuidelinesText,
                    ),
                    child: Text(l10n.creatorReadGuidelines),
                  ),
                ),
              ),
              CheckboxListTile(
                key: const Key('creator-accept-terms'),
                value: _terms,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (v) => setState(() => _terms = v ?? false),
                title: Text(l10n.creatorAcceptTerms),
                subtitle: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const Key('creator-read-terms'),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => _showText(
                      l10n.creatorTermsTitle,
                      l10n.creatorTermsText,
                    ),
                    child: Text(l10n.creatorReadTerms),
                  ),
                ),
              ),
              if (_showConsentError)
                Text(
                  l10n.creatorConsentRequired,
                  key: const Key('creator-consent-error'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('creator-submit'),
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.creatorSubmit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
