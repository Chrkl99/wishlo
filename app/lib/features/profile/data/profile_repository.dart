import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/birthday.dart';
import '../../../core/config/env.dart';
import '../domain/profile.dart';

part 'profile_repository.g.dart';

abstract interface class ProfileRepository {
  Future<MyProfiles> fetchMyProfiles();
  Future<List<String>> fetchCategories();
  Future<Set<String>> fetchInterests(String profileId);
  Future<void> setInterests(String profileId, Set<String> interests);
  Future<void> completeOnboarding({
    required String name,
    required Birthday birthday,
    required Set<String> interests,
  });
  Future<bool> isHandleAvailable(String handle);
  Future<void> updateProfile(Profile profile);
  Future<String> uploadAvatar(Uint8List bytes, {required String extension});
  Future<ProfileDetails?> fetchDetails(String profileId);
  Future<void> saveDetails(String profileId, ProfileDetails details);
  Future<Address?> fetchAddress(String profileId);
  Future<void> saveAddress(String profileId, Address? address);
  Future<Profile> createChild({
    required String name,
    required Birthday birthday,
    required String avatarPreset,
    required Set<String> interests,
  });

  /// Profil für jemanden ohne App (z. B. Mama).
  Future<Profile> createContact({required String name});

  /// Link, mit dem andere das Profil mitpflegen können.
  Future<String> contactInviteLink(String profileId);

  /// Einladung zum Mitpflegen annehmen; liefert die Profil-ID.
  Future<String> acceptManageInvite(String token);

  /// Steckbrief (Antwortschlüssel "frage:antwort", siehe [traitQuestions]).
  Future<Set<String>> fetchTraits(String profileId);
  Future<void> saveTraits(String profileId, Set<String> traits);
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  @override
  Future<Profile> createContact({required String name}) => guard(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'create_contact_profile',
      params: {'p_name': name.trim()},
    );
    return Profile.fromJson(row);
  });

  /// Einmal einlösbarer Link (14 Tage gültig), mit dem andere mitpflegen.
  @override
  Future<String> contactInviteLink(String profileId) => guard(() async {
    final token = await _client.rpc<String>(
      'create_profile_invite',
      params: {'p_profile_id': profileId},
    );
    return manageInviteLink(MediaEnv.shareBaseUrl, token);
  });

  /// Link aus [contactInviteLink] einlösen; liefert das Profil.
  @override
  Future<String> acceptManageInvite(String token) => guard(
    () => _client.rpc<String>(
      'accept_profile_invite',
      params: {'p_token': token},
    ),
  );

  final SupabaseClient _client;

  @override
  Future<Set<String>> fetchTraits(String profileId) => guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'get_profile_traits',
      params: {'p_profile_id': profileId},
    );
    return {for (final t in rows) t as String};
  });

  @override
  Future<void> saveTraits(String profileId, Set<String> traits) => guard(
    () => _client.rpc<dynamic>(
      'set_profile_traits',
      params: {'p_profile_id': profileId, 'p_traits': traits.toList()},
    ),
  );

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppFailure.notSignedIn();
    return id;
  }

  @override
  Future<MyProfiles> fetchMyProfiles() => guard(() async {
    // Alle Profile, die ich pflege (auch mitgepflegte Kinder und Kontakte)
    final managed = await _client
        .from('profile_managers')
        .select('profile_id')
        .eq('account_id', _uid);
    final rows = await _client
        .from('profiles')
        .select(Profile.columns)
        .inFilter('id', [for (final r in managed) r['profile_id'] as String])
        .order('created_at');
    final profiles = rows.map(Profile.fromJson).toList();
    final main = profiles.firstWhere(
      (p) => p.type == ProfileType.main && p.accountId == _uid,
      orElse: () => throw const AppFailure.notFound(),
    );
    return MyProfiles(
      main: main,
      children: profiles.where((p) => p.isChild).toList(),
      contacts: profiles.where((p) => p.isContact).toList(),
    );
  });

  @override
  Future<List<String>> fetchCategories() => guard(() async {
    final rows = await _client
        .from('categories')
        .select('slug')
        .order('sort_order');
    return [for (final r in rows) r['slug'] as String];
  });

  @override
  Future<Set<String>> fetchInterests(String profileId) => guard(() async {
    final rows = await _client
        .from('profile_interests')
        .select('category_slug')
        .eq('profile_id', profileId);
    return {for (final r in rows) r['category_slug'] as String};
  });

  @override
  Future<void> setInterests(String profileId, Set<String> interests) => guard(
    () => _client.rpc(
      'set_profile_interests',
      params: {'p_profile_id': profileId, 'p_interests': interests.toList()},
    ),
  );

  @override
  Future<void> completeOnboarding({
    required String name,
    required Birthday birthday,
    required Set<String> interests,
  }) => guard(
    () => _client.rpc(
      'complete_onboarding',
      params: {
        'p_name': name.trim(),
        'p_birth_day': birthday.day,
        'p_birth_month': birthday.month,
        'p_birth_year': birthday.year,
        'p_interests': interests.toList(),
      },
    ),
  );

  @override
  Future<bool> isHandleAvailable(String handle) => guard(() async {
    final result = await _client.rpc(
      'is_handle_available',
      params: {'p_handle': handle.trim().toLowerCase()},
    );
    return result == true;
  });

  @override
  Future<void> updateProfile(Profile profile) => guard(
    () => _client
        .from('profiles')
        .update({
          'name': profile.name.trim(),
          'handle': profile.isChild
              ? null
              : profile.handle?.trim().toLowerCase(),
          'bio': profile.bio?.trim().isEmpty ?? true
              ? null
              : profile.bio!.trim(),
          'birth_day': profile.birthday?.day,
          'birth_month': profile.birthday?.month,
          'birth_year': profile.birthday?.year,
          'visibility': profile.isChild ? 'link' : profile.visibility.dbValue,
          'avatar_url': profile.isChild ? null : profile.avatarUrl,
          'avatar_preset': profile.avatarPreset,
        })
        .eq('id', profile.id),
  );

  @override
  Future<String> uploadAvatar(Uint8List bytes, {required String extension}) =>
      guard(() async {
        final ext = extension.toLowerCase().replaceAll('jpeg', 'jpg');
        final path = '$_uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
        await _client.storage
            .from('avatars')
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(
                contentType: ext == 'jpg' ? 'image/jpeg' : 'image/$ext',
                upsert: true,
              ),
            );
        return _client.storage.from('avatars').getPublicUrl(path);
      });

  @override
  Future<ProfileDetails?> fetchDetails(String profileId) => guard(() async {
    final row = await _client
        .from('profile_details')
        .select()
        .eq('profile_id', profileId)
        .maybeSingle();
    return row == null ? null : ProfileDetails.fromJson(row);
  });

  @override
  Future<void> saveDetails(String profileId, ProfileDetails details) => guard(
    () => _client.from('profile_details').upsert({
      'profile_id': profileId,
      ...details.toJson(),
    }),
  );

  @override
  Future<Address?> fetchAddress(String profileId) => guard(() async {
    final row = await _client
        .from('profile_addresses')
        .select()
        .eq('profile_id', profileId)
        .maybeSingle();
    return row == null ? null : Address.fromJson(row);
  });

  @override
  Future<void> saveAddress(String profileId, Address? address) =>
      guard(() async {
        if (address == null) {
          await _client
              .from('profile_addresses')
              .delete()
              .eq('profile_id', profileId);
        } else {
          await _client.from('profile_addresses').upsert({
            'profile_id': profileId,
            ...address.toJson(),
          });
        }
      });

  @override
  Future<Profile> createChild({
    required String name,
    required Birthday birthday,
    required String avatarPreset,
    required Set<String> interests,
  }) => guard(() async {
    final row = await _client.rpc(
      'create_child_profile',
      params: {
        'p_name': name.trim(),
        'p_birth_day': birthday.day,
        'p_birth_month': birthday.month,
        'p_birth_year': birthday.year,
        'p_avatar_preset': avatarPreset,
        'p_interests': interests.toList(),
      },
    );
    return Profile.fromJson(Map<String, dynamic>.from(row as Map));
  });
}

@Riverpod(keepAlive: true)
ProfileRepository profileRepository(Ref ref) =>
    SupabaseProfileRepository(ref.watch(supabaseClientProvider));
