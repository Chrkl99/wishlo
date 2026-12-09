import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../data/upload_repository.dart';
import '../../domain/upload_product.dart';
import '../upload_controller.dart';

enum _Mode { search, link, ean }

/// Schritt 3: Produkt verknüpfen – Katalogsuche, Link oder EAN.
class ProductStep extends ConsumerStatefulWidget {
  const ProductStep({super.key});

  @override
  ConsumerState<ProductStep> createState() => _ProductStepState();
}

class _ProductStepState extends ConsumerState<ProductStep> {
  final _search = TextEditingController();
  final _link = TextEditingController();
  final _ean = TextEditingController();
  Timer? _debounce;
  var _query = '';
  var _mode = _Mode.search;
  var _busy = false;
  String? _message;
  bool _changing = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _link.dispose();
    _ean.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _query = v.trim());
    });
  }

  void _select(UploadProduct p) {
    ref.read(uploadControllerProvider.notifier).selectProduct(p);
    setState(() {
      _changing = false;
      _message = null;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _fromLink() => _run(() async {
    final l10n = AppLocalizations.of(context);
    final url = _link.text.trim();
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || !uri.scheme.startsWith('http')) {
      setState(() => _message = l10n.uploadProductLinkInvalid);
      return;
    }
    try {
      _select(await ref.read(uploadRepositoryProvider).productFromLink(url));
    } on InvalidInputFailure catch (f) {
      if (!mounted) return;
      setState(
        () => _message = f.hint == 'url'
            ? l10n.uploadProductLinkInvalid
            : l10n.uploadProductLinkFailed,
      );
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  });

  Future<void> _byEan() => _run(() async {
    final l10n = AppLocalizations.of(context);
    final ean = _ean.text.replaceAll(RegExp(r'[\s-]'), '');
    if (!isValidGtin(ean)) {
      setState(() => _message = l10n.uploadProductEanInvalid);
      return;
    }
    try {
      final hits = await ref.read(uploadRepositoryProvider).searchProducts(ean);
      final exact = hits.where((p) => p.gtin == ean).toList();
      if (!mounted) return;
      if (exact.isEmpty) {
        setState(() => _message = l10n.uploadProductEanNotFound);
      } else {
        _select(exact.first);
      }
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final selected = ref.watch(
      uploadControllerProvider.select((s) => s.draft.product),
    );

    if (selected != null && !_changing) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(l10n.uploadProductSelected, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: _ProductTile(
              product: selected,
              trailing: TextButton(
                key: const Key('upload-product-change'),
                onPressed: () => setState(() => _changing = true),
                child: Text(l10n.uploadProductChange),
              ),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(l10n.uploadProductTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        SegmentedButton<_Mode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: _Mode.search,
              icon: const Icon(Icons.search),
              label: Text(l10n.uploadModeSearch),
            ),
            ButtonSegment(
              value: _Mode.link,
              icon: const Icon(Icons.link),
              label: Text(l10n.uploadModeLink, key: const Key('mode-link')),
            ),
            ButtonSegment(
              value: _Mode.ean,
              icon: const Icon(Icons.qr_code),
              label: Text(l10n.uploadModeEan, key: const Key('mode-ean')),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() {
            _mode = s.first;
            _message = null;
          }),
        ),
        const SizedBox(height: 16),
        ...switch (_mode) {
          _Mode.search => [
            TextField(
              key: const Key('upload-product-search'),
              controller: _search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.uploadProductSearchHint,
              ),
              onChanged: _onSearch,
            ),
            const SizedBox(height: 8),
            _SearchResults(query: _query, onSelect: _select),
          ],
          _Mode.link => [
            TextField(
              key: const Key('upload-product-link'),
              controller: _link,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: l10n.uploadProductLinkLabel,
                hintText: 'https://',
              ),
              onSubmitted: (_) => _fromLink(),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('upload-product-link-go'),
              onPressed: _busy ? null : _fromLink,
              child: Text(l10n.uploadProductLinkButton),
            ),
          ],
          _Mode.ean => [
            TextField(
              key: const Key('upload-product-ean'),
              controller: _ean,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 14,
              decoration: InputDecoration(
                labelText: l10n.uploadProductEanLabel,
              ),
              onSubmitted: (_) => _byEan(),
            ),
            FilledButton(
              key: const Key('upload-product-ean-go'),
              onPressed: _busy ? null : _byEan,
              child: Text(l10n.uploadProductEanButton),
            ),
          ],
        },
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: LinearProgressIndicator(),
          ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              _message!,
              key: const Key('upload-product-message'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
      ],
    );
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.query, required this.onSelect});

  final String query;
  final ValueChanged<UploadProduct> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (query.length < 2) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return ref
        .watch(productSearchProvider(query))
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: Text(AppFailure.from(e).message(l10n)),
          ),
          data: (items) => items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.uploadProductNoResults),
                )
              : Column(
                  children: [
                    for (final p in items)
                      _ProductTile(
                        key: Key('product-${p.id}'),
                        product: p,
                        onTap: () => onSelect(p),
                      ),
                  ],
                ),
        );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    this.onTap,
    this.trailing,
    super.key,
  });

  final UploadProduct product;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final image = product.imageUrl;
    final subtitle = [
      ?product.brand,
      if (product.priceFromCents != null)
        l10n.feedPriceFrom(formatCentsIn(context, product.priceFromCents!)),
    ].join(' · ');
    return ListTile(
      onTap: onTap,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox.square(
          dimension: 48,
          child: image == null
              ? const Icon(Icons.card_giftcard)
              : Image.network(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(Icons.card_giftcard),
                ),
        ),
      ),
      title: Text(product.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: subtitle.isEmpty ? null : Text(subtitle),
      trailing: trailing,
    );
  }
}
