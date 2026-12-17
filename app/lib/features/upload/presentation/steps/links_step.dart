import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/theme/wishlo_theme.dart';
import '../../domain/shop_link.dart';
import '../../domain/upload_draft.dart';
import '../upload_controller.dart';
import '../upload_labels.dart';

/// Schritt 3: Videoart und Shop-Links. Preise gibt niemand ein – das Backend
/// liest sie aus den Links; nicht lesbare Links bekommen sofort einen Hinweis.
class LinksStep extends ConsumerStatefulWidget {
  const LinksStep({super.key});

  @override
  ConsumerState<LinksStep> createState() => _LinksStepState();
}

class _LinksStepState extends ConsumerState<LinksStep> {
  final _links = <TextEditingController>[];
  late final TextEditingController _brand;
  late final TextEditingController _code;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(uploadControllerProvider).draft;
    _brand = TextEditingController(text: draft.brand);
    _code = TextEditingController(text: draft.discountCode);
    _syncLinks(draft.links);
  }

  void _syncLinks(List<String> links) {
    while (_links.length > links.length) {
      _links.removeLast().dispose();
    }
    for (var i = 0; i < links.length; i++) {
      if (i < _links.length) {
        if (_links[i].text != links[i]) _links[i].text = links[i];
      } else {
        _links.add(TextEditingController(text: links[i]));
      }
    }
  }

  @override
  void dispose() {
    for (final c in _links) {
      c.dispose();
    }
    _brand.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(uploadControllerProvider);
    final draft = state.draft;
    final controller = ref.read(uploadControllerProvider.notifier);
    final kind = draft.kind;
    _syncLinks(draft.links);

    final checkError = state.checkError == null
        ? null
        : AppFailure.from(state.checkError!).message(l10n);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(l10n.uploadKindTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        _KindOption(
          key: const Key('kind-wishlo'),
          icon: Icons.compare_arrows,
          title: l10n.uploadKindWishlo,
          body: l10n.uploadKindWishloHint,
          selected: kind == VideoKind.wishlo,
          onTap: () => controller.setKind(VideoKind.wishlo),
        ),
        const SizedBox(height: 8),
        _KindOption(
          key: const Key('kind-sponsored'),
          icon: Icons.campaign_outlined,
          title: l10n.uploadKindSponsored,
          body: l10n.uploadKindSponsoredHint,
          selected: kind == VideoKind.sponsored,
          onTap: () => controller.setKind(VideoKind.sponsored),
        ),
        if (kind != null) ...[
          const SizedBox(height: 24),
          if (kind == VideoKind.sponsored) ...[
            TextField(
              key: const Key('upload-brand'),
              controller: _brand,
              maxLength: UploadLimits.brandMax,
              decoration: InputDecoration(labelText: l10n.uploadBrandLabel),
              onChanged: controller.setBrand,
            ),
            const SizedBox(height: 8),
          ],
          Text(
            kind == VideoKind.wishlo
                ? l10n.uploadLinksTitle
                : l10n.uploadSponsoredLinkTitle,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            kind == VideoKind.wishlo
                ? l10n.uploadLinksHint
                : l10n.uploadSponsoredLinkHint,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _links.length; i++) ...[
            TextField(
              key: Key('link-$i'),
              controller: _links[i],
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: i == 0
                    ? (kind == VideoKind.wishlo
                          ? l10n.uploadLinkFirst
                          : l10n.uploadSponsoredLinkLabel)
                    : l10n.uploadLinkMore(i + 1),
                hintText: 'https://',
                suffixIcon: i == 0
                    ? null
                    : IconButton(
                        key: Key('link-remove-$i'),
                        tooltip: l10n.uploadLinkRemove,
                        icon: const Icon(Icons.close),
                        onPressed: () => controller.removeLink(i),
                      ),
              ),
              onChanged: (v) => controller.setLink(i, v),
            ),
            _LinkResult(
              key: Key('link-result-$i'),
              kind: kind,
              check: draft.checkFor(_links[i].text),
            ),
            const SizedBox(height: 12),
          ],
          if (kind == VideoKind.wishlo && draft.links.length < maxLinks(kind))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('link-add'),
                onPressed: controller.addLink,
                icon: const Icon(Icons.add),
                label: Text(l10n.uploadLinkAdd),
              ),
            ),
          if (kind == VideoKind.sponsored) ...[
            TextField(
              key: const Key('upload-discount-code'),
              controller: _code,
              maxLength: UploadLimits.discountCodeMax,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.uploadDiscountCodeLabel,
              ),
              onChanged: controller.setDiscountCode,
            ),
            Row(
              children: [
                Icon(
                  Icons.campaign_outlined,
                  size: 18,
                  color: WishloTheme.of(context).adLabel,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.uploadSponsoredLabelNote,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('links-check'),
            onPressed: state.checking || draft.cleanLinks.isEmpty
                ? null
                : controller.checkLinks,
            icon: const Icon(Icons.fact_check_outlined),
            label: Text(l10n.uploadLinksCheck),
          ),
          if (state.checking)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(),
            ),
          if (checkError != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                checkError,
                key: const Key('links-check-error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          if (!state.checking &&
              draft.linksChecked &&
              kind == VideoKind.wishlo &&
              !draft.hasValidLinks)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                l10n.uploadLinksNoneReadable,
                key: const Key('links-none-readable'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ],
    );
  }
}

class _KindOption extends StatelessWidget {
  const _KindOption({
    required this.icon,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? scheme.secondary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        selected: selected,
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(body),
        trailing: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_off,
        ),
      ),
    );
  }
}

/// Ergebnis der Prüfung unter einem Link.
class _LinkResult extends StatelessWidget {
  const _LinkResult({required this.kind, required this.check, super.key});

  final VideoKind kind;
  final ShopLinkCheck? check;

  @override
  Widget build(BuildContext context) {
    final c = check;
    if (c == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ok = c.isOk;
    final String text;
    if (ok && kind == VideoKind.wishlo && c.priceCents != null) {
      text = l10n.uploadLinkFound(
        c.title ?? '',
        formatCentsIn(context, c.priceCents!, currency: c.currency ?? 'EUR'),
        c.merchant,
      );
    } else if (ok) {
      text = l10n.uploadLinkRecognized(c.title ?? c.merchant);
    } else if (c.status == LinkCheckStatus.unavailable) {
      text = l10n.uploadLinkUnavailable;
    } else {
      text = linkErrorLabel(l10n, c.error, kind);
    }
    final color = ok ? theme.colorScheme.primary : theme.colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.info_outline,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: ok ? null : color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
