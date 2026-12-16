import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../feed/presentation/widgets/category_visual.dart';
import '../../../profile/presentation/widgets/labels.dart';
import '../../domain/search_models.dart';
import '../search_controller.dart';

/// Bild eines Produkts oder Videos; ohne Bild Symbol und Farbverlauf der Kategorie.
class ProductThumb extends StatelessWidget {
  const ProductThumb({
    this.imageUrl,
    this.categorySlug,
    this.size = 56,
    this.radius = 12,
    super.key,
  });

  final String? imageUrl;
  final String? categorySlug;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = CategoryTile(slug: categorySlug, iconSize: size * 0.42);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: size,
        child: imageUrl == null
            ? placeholder
            : Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

String relationLabel(AppLocalizations l10n, PersonRelation r) => switch (r) {
  PersonRelation.friend => l10n.searchRelationFriend,
  PersonRelation.ownChild => l10n.searchRelationChild,
  PersonRelation.outgoing => l10n.searchRelationOutgoing,
  PersonRelation.incoming => l10n.searchRelationIncoming,
  PersonRelation.none => '',
};

class PersonHitTile extends StatelessWidget {
  const PersonHitTile({required this.person, required this.onTap, super.key});

  final PersonHit person;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final relation = relationLabel(l10n, person.relation);
    final sub = [
      if (person.handle != null) '@${person.handle}',
      if (relation.isNotEmpty) relation,
    ].join(' · ');
    return ListTile(
      key: Key('person-${person.profileId}'),
      leading: ProfileAvatar(
        name: person.name,
        avatarUrl: person.avatarUrl,
        avatarPreset: person.avatarPreset,
      ),
      title: Text(person.name),
      subtitle: sub.isEmpty ? null : Text(sub),
      onTap: onTap,
    );
  }
}

/// Icon, Farbe und Text zu einer Einschätzung.
({IconData icon, Color color, String text}) fitLook(
  BuildContext context,
  GiftFit fit,
) {
  final l10n = AppLocalizations.of(context);
  final scheme = Theme.of(context).colorScheme;
  return switch (fit.verdict) {
    FitVerdict.wished => (
      icon: Icons.favorite,
      color: Colors.pink.shade400,
      text: l10n.fitWished(fit.name),
    ),
    FitVerdict.owned => (
      icon: Icons.inventory_2_outlined,
      color: scheme.error,
      text: l10n.fitOwned(fit.name),
    ),
    FitVerdict.good => (
      icon: Icons.thumb_up_alt,
      color: Theme.of(context).colorScheme.tertiary,
      text: l10n.fitGood(fit.name),
    ),
    FitVerdict.maybe => (
      icon: Icons.thumbs_up_down_outlined,
      color: const Color(0xFFB7862F),
      text: l10n.fitMaybe(fit.name),
    ),
    FitVerdict.unlikely => (
      icon: Icons.thumb_down_alt_outlined,
      color: scheme.outline,
      text: l10n.fitUnlikely(fit.name),
    ),
    FitVerdict.unknown => (
      icon: Icons.help_outline,
      color: scheme.outline,
      text: l10n.fitUnknown(fit.name),
    ),
    FitVerdict.needsTraits => (
      icon: Icons.assignment_outlined,
      color: scheme.outline,
      text: l10n.fitNeedsTraits(fit.name),
    ),
    FitVerdict.noMatch => (
      icon: Icons.people_outline,
      color: scheme.outline,
      text: l10n.fitNoMatch(fit.name),
    ),
  };
}

String? fitReasonText(AppLocalizations l10n, FitReason r) => switch (r.code) {
  'interest' when r.category != null => l10n.fitReasonInterest(
    categoryLabel(l10n, r.category!),
  ),
  'similar_likes' when r.category != null => l10n.fitReasonSimilar(
    r.count ?? 1,
    categoryLabel(l10n, r.category!),
  ),
  'brand' when r.brand != null => l10n.fitReasonBrand(r.brand!),
  'age_mismatch' => l10n.fitReasonAge,
  'bad_experience' when r.category != null => l10n.fitReasonBadExperience(
    categoryLabel(l10n, r.category!),
  ),
  'similar_people' => l10n.fitReasonSimilarPeople(r.count ?? 2),
  'similar_people_unhappy' => l10n.fitReasonSimilarPeopleUnhappy(r.count ?? 2),
  'owners_happy' => l10n.fitReasonOwnersHappy(r.percent ?? 0),
  'owners_unhappy' => l10n.fitReasonOwnersUnhappy(r.percent ?? 0),
  _ => null,
};

/// Einschätzung "Könnte das passen?" für eine Person.
class GiftFitCard extends ConsumerWidget {
  const GiftFitCard({
    required this.productId,
    required this.forProfileId,
    super.key,
  });

  final String productId;
  final String forProfileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final fit = ref.watch(giftFitProvider(productId, forProfileId));
    return Card(
      key: const Key('gift-fit'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: switch (fit) {
          AsyncData(:final value) => Builder(
            builder: (context) {
              final look = fitLook(context, value);
              final reasons = [
                for (final r in value.reasons) ?fitReasonText(l10n, r),
              ];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(look.icon, color: look.color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          look.text,
                          key: Key('fit-${value.verdict.name}'),
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  for (final r in reasons)
                    Padding(
                      padding: const EdgeInsets.only(left: 36, top: 4),
                      child: Text('· $r', style: theme.textTheme.bodySmall),
                    ),
                  if (value.verdict == FitVerdict.needsTraits)
                    Padding(
                      padding: const EdgeInsets.only(left: 28, top: 4),
                      child: TextButton.icon(
                        key: const Key('fit-fill-traits'),
                        onPressed: () =>
                            context.push(AppRoutes.traits(forProfileId)),
                        icon: const Icon(Icons.edit_note),
                        label: Text(l10n.traitsFill),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    _fromTraits(value)
                        ? l10n.fitHintTraits(value.name)
                        : l10n.fitHint(value.name),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              );
            },
          ),
          AsyncError() => const SizedBox.shrink(),
          _ => const Center(
            child: Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            ),
          ),
        },
      ),
    );
  }
}

/// Kurzer Text zu einer Sternezahl.
String satisfactionLabel(AppLocalizations l10n, Satisfaction s) => switch (s) {
  Satisfaction.one => l10n.stars1,
  Satisfaction.two => l10n.stars2,
  Satisfaction.three => l10n.stars3,
  Satisfaction.four => l10n.stars4,
  Satisfaction.five => l10n.stars5,
};

/// Sterne zur Anzeige, auch halbe (z. B. Durchschnitt 4,3).
class StarRating extends StatelessWidget {
  const StarRating({required this.value, this.size = 16, super.key});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const color = Color(0xFFF5A623);
    return Semantics(
      label: l10n.starsSemantics(value.toStringAsFixed(1)),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                value >= i
                    ? Icons.star_rounded
                    : value >= i - 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
                size: size,
                color: color,
              ),
          ],
        ),
      ),
    );
  }
}

/// Sterne zum Antippen (1–5).
class StarPicker extends StatelessWidget {
  const StarPicker({required this.value, required this.onChanged, super.key});

  final Satisfaction? value;
  final ValueChanged<Satisfaction> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const color = Color(0xFFF5A623);
    final n = value?.stars ?? 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final s in Satisfaction.values)
          IconButton(
            key: Key('star-${s.stars}'),
            tooltip: satisfactionLabel(l10n, s),
            iconSize: 40,
            onPressed: () => onChanged(s),
            icon: Icon(
              s.stars <= n ? Icons.star_rounded : Icons.star_outline_rounded,
              color: color,
            ),
          ),
      ],
    );
  }
}

/// Kurze Frage nach "Hab ich schon": Wie zufrieden bist du, plus ein Satz
/// dazu (beides freiwillig). `null` = übersprungen.
Future<OwnedFeedback?> askOwnedFeedback(
  BuildContext context, {
  Satisfaction? current,
  String? comment,
  String? title,
  String? hint,
}) => showModalBottomSheet<OwnedFeedback>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => _OwnedFeedbackSheet(
    current: current,
    comment: comment,
    title: title,
    hint: hint,
  ),
);

class _OwnedFeedbackSheet extends StatefulWidget {
  const _OwnedFeedbackSheet({
    this.current,
    this.comment,
    this.title,
    this.hint,
  });

  final Satisfaction? current;
  final String? comment;
  final String? title;
  final String? hint;

  @override
  State<_OwnedFeedbackSheet> createState() => _OwnedFeedbackSheetState();
}

class _OwnedFeedbackSheetState extends State<_OwnedFeedbackSheet> {
  late Satisfaction? _rating = widget.current;
  late final _text = TextEditingController(text: widget.comment);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final c = _text.text.trim();
    Navigator.of(context)
        .pop(OwnedFeedback(rating: _rating, comment: c.isEmpty ? null : c));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            key: const Key('satisfaction-sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title ?? l10n.satisfactionQuestion,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                widget.hint ?? l10n.satisfactionHint,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              StarPicker(
                value: _rating,
                onChanged: (s) => setState(() => _rating = s),
              ),
              Text(
                _rating == null
                    ? l10n.starsTapHint
                    : satisfactionLabel(l10n, _rating!),
                key: const Key('star-label'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('owned-comment'),
                controller: _text,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.ownedCommentLabel,
                  hintText: l10n.ownedCommentHint,
                ),
              ),
              const SizedBox(height: 4),
              FilledButton(
                key: const Key('satisfaction-save'),
                onPressed: _rating == null && _text.text.trim().isEmpty
                    ? null
                    : _save,
                child: Text(l10n.actionSave),
              ),
              TextButton(
                key: const Key('satisfaction-skip'),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.satisfactionSkip),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bewertungen der Besitzer: Gesicht, Name, kurzer Satz.
class ProductReviewTile extends StatelessWidget {
  const ProductReviewTile({required this.review, super.key});

  final ProductReview review;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = review;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileAvatar(name: r.name, avatarPreset: r.avatarPreset, radius: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        r.name,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    if (r.isFriend) ...[
                      const SizedBox(width: 6),
                      Text(
                        l10n.reviewFriend,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: StarRating(value: r.rating.stars.toDouble(), size: 14),
                ),
                if (r.comment != null && r.comment!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(r.comment!, style: theme.textTheme.bodyMedium),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Einschätzung aus dem Steckbrief (Profil ohne App) statt aus Likes.
bool _fromTraits(GiftFit fit) =>
    fit.verdict.fromTraits ||
    fit.reasons.any((r) => r.code == 'similar_people');
