import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../data/profile_repository.dart';
import '../domain/birthday.dart';
import '../domain/profile.dart';
import 'categories_provider.dart';
import 'my_profiles_controller.dart';
import 'widgets/birthday_fields.dart';
import 'widgets/interest_chips.dart';

/// Hauptprofil bearbeiten: Basisdaten, Sichtbarkeit, Foto, Interessen,
/// Größen/Vorlieben und Lieferadresse.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Profile _original;
  late final TextEditingController _name;
  late final TextEditingController _handle;
  late final TextEditingController _bio;
  final _clothing = TextEditingController();
  final _shoe = TextEditingController();
  final _ring = TextEditingController();
  final _colors = TextEditingController();
  final _dislikes = TextEditingController();
  final _recipient = TextEditingController();
  final _street = TextEditingController();
  final _postalCode = TextEditingController();
  final _city = TextEditingController();

  Birthday? _birthday;
  late ProfileVisibility _visibility;
  String? _avatarUrl;
  Set<String>? _interests;
  String? _handleError;
  bool _loading = true;
  bool _busy = false;

  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _original = ref.read(myProfilesControllerProvider).requireValue.main;
    _name = TextEditingController(text: _original.name);
    _handle = TextEditingController(text: _original.handle ?? '');
    _bio = TextEditingController(text: _original.bio ?? '');
    _birthday = _original.birthday;
    _visibility = _original.visibility;
    _avatarUrl = _original.avatarUrl;
    _load();
  }

  Future<void> _load() async {
    try {
      final (details, address, interests) = await (
        _repo.fetchDetails(_original.id),
        _repo.fetchAddress(_original.id),
        _repo.fetchInterests(_original.id),
      ).wait;
      _clothing.text = details?.clothingSize ?? '';
      _shoe.text = details?.shoeSize ?? '';
      _ring.text = details?.ringSize ?? '';
      _colors.text = details?.favoriteColors.join(', ') ?? '';
      _dislikes.text = details?.dislikes.join(', ') ?? '';
      _recipient.text = address?.recipient ?? '';
      _street.text = address?.street ?? '';
      _postalCode.text = address?.postalCode ?? '';
      _city.text = address?.city ?? '';
      _interests = interests;
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _handle,
      _bio,
      _clothing,
      _shoe,
      _ring,
      _colors,
      _dislikes,
      _recipient,
      _street,
      _postalCode,
      _city,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static List<String> _split(String text) =>
      text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  static String? _orNull(String text) =>
      text.trim().isEmpty ? null : text.trim();

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (file == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await file.readAsBytes();
      final ext = file.name.contains('.') ? file.name.split('.').last : 'jpg';
      final url = await _repo.uploadAvatar(bytes, extension: ext);
      setState(() => _avatarUrl = url);
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _addressEmpty => [
    _recipient,
    _street,
    _postalCode,
    _city,
  ].every((c) => c.text.trim().isEmpty);

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _handleError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final handle = _handle.text.trim().toLowerCase();
      if (handle != _original.handle &&
          !await _repo.isHandleAvailable(handle)) {
        setState(() => _handleError = l10n.editHandleTaken);
        return;
      }
      await _repo.updateProfile(
        _original.copyWith(
          name: _name.text,
          handle: handle,
          bio: _bio.text,
          birthday: _birthday,
          visibility: _visibility,
          avatarUrl: _avatarUrl,
        ),
      );
      await _repo.saveDetails(
        _original.id,
        ProfileDetails(
          clothingSize: _orNull(_clothing.text),
          shoeSize: _orNull(_shoe.text),
          ringSize: _orNull(_ring.text),
          favoriteColors: _split(_colors.text),
          dislikes: _split(_dislikes.text),
        ),
      );
      await _repo.saveAddress(
        _original.id,
        _addressEmpty
            ? null
            : Address(
                recipient: _recipient.text.trim(),
                street: _street.text.trim(),
                postalCode: _postalCode.text.trim(),
                city: _city.text.trim(),
              ),
      );
      if (_interests != null) {
        await _repo.setInterests(_original.id, _interests!);
      }
      await ref.read(myProfilesControllerProvider.notifier).reload();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.saved)));
        context.pop();
      }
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
    String? required(String? v) =>
        (v ?? '').trim().isEmpty ? l10n.fieldRequired : null;
    String? addressField(String? v) => _addressEmpty ? null : required(v);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileEdit),
        actions: [
          TextButton(
            key: const Key('save-profile'),
            onPressed: _busy || _loading ? null : _save,
            child: Text(l10n.actionSave),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Center(
                    child: Column(
                      children: [
                        ProfileAvatar(
                          name: _name.text,
                          avatarUrl: _avatarUrl,
                          avatarPreset: _original.avatarPreset,
                          radius: 44,
                        ),
                        TextButton(
                          onPressed: _busy ? null : _pickPhoto,
                          child: Text(l10n.editPhoto),
                        ),
                      ],
                    ),
                  ),
                  TextFormField(
                    key: const Key('edit-name'),
                    controller: _name,
                    maxLength: 80,
                    decoration: InputDecoration(labelText: l10n.editName),
                    validator: required,
                  ),
                  TextFormField(
                    key: const Key('edit-handle'),
                    controller: _handle,
                    maxLength: 30,
                    decoration: InputDecoration(
                      labelText: l10n.editHandle,
                      prefixText: '@',
                      helperText: l10n.editHandleHelp,
                      errorText: _handleError,
                    ),
                    validator: (v) =>
                        RegExp(r'^[a-z0-9_.]{3,30}$')
                            .hasMatch((v ?? '').trim().toLowerCase())
                        ? null
                        : l10n.editHandleTaken,
                  ),
                  TextFormField(
                    controller: _bio,
                    maxLength: 300,
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(labelText: l10n.editBio),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.editBirthday, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  BirthdayFields(
                    initial: _birthday,
                    onChanged: (b) =>
                        setState(() => _birthday = b ?? _birthday),
                  ),
                  const SizedBox(height: 24),
                  Text(l10n.editVisibility, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SegmentedButton<ProfileVisibility>(
                    segments: [
                      ButtonSegment(
                        value: ProfileVisibility.public,
                        label: Text(l10n.visibilityPublic),
                      ),
                      ButtonSegment(
                        value: ProfileVisibility.friends,
                        label: Text(l10n.visibilityFriends),
                      ),
                      ButtonSegment(
                        value: ProfileVisibility.link,
                        label: Text(l10n.visibilityLink),
                      ),
                    ],
                    selected: {_visibility},
                    onSelectionChanged: (s) =>
                        setState(() => _visibility = s.first),
                  ),
                  const SizedBox(height: 24),
                  Text(l10n.editInterests, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  ref
                      .watch(categoriesProvider)
                      .when(
                        data: (cats) => InterestChips(
                          categories: cats,
                          selected: _interests ?? {},
                          onChanged: (s) => setState(() => _interests = s),
                        ),
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) => Text(l10n.errorGeneric),
                      ),
                  const SizedBox(height: 8),
                  // Freiwillig: fließt anonym in Vorschläge für Profile ohne App
                  ListTile(
                    key: const Key('edit-traits'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.assignment_outlined),
                    title: Text(l10n.traitsTitleOwn),
                    subtitle: Text(l10n.traitsIntroOwn),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.traits(_original.id)),
                  ),
                  const SizedBox(height: 8),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(l10n.editSizes),
                    children: [
                      TextFormField(
                        controller: _clothing,
                        decoration: InputDecoration(
                          labelText: l10n.sizeClothing,
                        ),
                      ),
                      TextFormField(
                        controller: _shoe,
                        decoration: InputDecoration(labelText: l10n.sizeShoe),
                      ),
                      TextFormField(
                        controller: _ring,
                        decoration: InputDecoration(labelText: l10n.sizeRing),
                      ),
                      TextFormField(
                        controller: _colors,
                        decoration: InputDecoration(
                          labelText: l10n.favoriteColors,
                          helperText: l10n.commaSeparatedHint,
                        ),
                      ),
                      TextFormField(
                        controller: _dislikes,
                        decoration: InputDecoration(
                          labelText: l10n.dislikes,
                          helperText: l10n.commaSeparatedHint,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(l10n.editAddress),
                    subtitle: Text(l10n.addressHint),
                    children: [
                      TextFormField(
                        controller: _recipient,
                        validator: addressField,
                        decoration: InputDecoration(
                          labelText: l10n.addressRecipient,
                        ),
                      ),
                      TextFormField(
                        controller: _street,
                        validator: addressField,
                        decoration: InputDecoration(
                          labelText: l10n.addressStreet,
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _postalCode,
                              validator: addressField,
                              decoration: InputDecoration(
                                labelText: l10n.addressPostalCode,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _city,
                              validator: addressField,
                              decoration: InputDecoration(
                                labelText: l10n.addressCity,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
