import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/domain/age_group.dart';
import '../../profile/domain/birthday.dart';
import '../../profile/presentation/categories_provider.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../../profile/presentation/widgets/birthday_fields.dart';
import '../../profile/presentation/widgets/interest_chips.dart';
import '../../profile/presentation/widgets/labels.dart';

/// Kinder-Unterprofil anlegen: Name, Geburtstag, gezeichneter Avatar, Interessen.
class CreateChildScreen extends ConsumerStatefulWidget {
  const CreateChildScreen({super.key});

  @override
  ConsumerState<CreateChildScreen> createState() => _CreateChildScreenState();
}

class _CreateChildScreenState extends ConsumerState<CreateChildScreen> {
  final _name = TextEditingController();
  Birthday? _birthday;
  String _avatar = AvatarPreset.all.first.id;
  Set<String> _interests = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  AgeGroup? get _ageGroup => _birthday == null
      ? null
      : AgeGroup.forBirthday(_birthday!, DateTime.now());

  bool get _valid => _name.text.trim().isNotEmpty && _ageGroup != null;

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      final child = await ref
          .read(profileRepositoryProvider)
          .createChild(
            name: _name.text,
            birthday: _birthday!,
            avatarPreset: _avatar,
            interests: _interests,
          );
      await ref.read(myProfilesControllerProvider.notifier).reload();
      // Direkt ins Kinderprofil wechseln: der nächste Like gilt dem Kind
      await ref.read(activeProfileIdProvider.notifier).select(child.id);
      if (mounted) context.pop();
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
    final ageGroup = _ageGroup;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.childCreateTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextField(
              key: const Key('child-name'),
              controller: _name,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l10n.childNameLabel),
            ),
            const SizedBox(height: 8),
            Text(l10n.editBirthday, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            BirthdayFields(
              yearRequired: true,
              firstYear: DateTime.now().year - 17,
              onChanged: (b) => setState(() => _birthday = b),
            ),
            const SizedBox(height: 8),
            if (_birthday != null)
              Text(
                ageGroup == null
                    ? l10n.childTooOld
                    : l10n.childAgeGroupPreview(ageGroupLabel(l10n, ageGroup)),
                key: const Key('child-age-preview'),
                style: TextStyle(
                  color: ageGroup == null ? theme.colorScheme.error : null,
                ),
              ),
            const SizedBox(height: 24),
            Text(l10n.childAvatar, style: theme.textTheme.titleMedium),
            Text(l10n.childAvatarHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final preset in AvatarPreset.all)
                  InkWell(
                    key: Key('avatar-${preset.id}'),
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _avatar = preset.id),
                    child: ProfileAvatar(
                      name: '',
                      avatarPreset: preset.id,
                      radius: 26,
                      ringColor: _avatar == preset.id
                          ? theme.colorScheme.primary
                          : Colors.transparent,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text(l10n.childInterests, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            ref
                .watch(categoriesProvider)
                .when(
                  data: (cats) => InterestChips(
                    categories: cats,
                    selected: _interests,
                    onChanged: (s) => setState(() => _interests = s),
                  ),
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => Text(l10n.errorGeneric),
                ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        child: FilledButton(
          key: const Key('child-create'),
          onPressed: _valid && !_busy ? _create : null,
          child: Text(l10n.childCreate),
        ),
      ),
    );
  }
}
