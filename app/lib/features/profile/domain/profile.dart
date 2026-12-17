import 'age_group.dart';
import 'birthday.dart';

/// main: eigenes Konto; child: Kind ohne Login; contact: Mensch ohne App
/// (z. B. Mama), gepflegt von mir und von Leuten, die ich einlade.
enum ProfileType { main, child, contact }

enum ProfileVisibility {
  public('public'),
  friends('friends'),
  link('link');

  const ProfileVisibility(this.dbValue);
  final String dbValue;

  static ProfileVisibility fromDb(String? v) =>
      values.firstWhere((e) => e.dbValue == v, orElse: () => friends);
}

/// Ein Profil – der zentrale Akteur (Hauptprofil oder Kinder-Unterprofil).
class Profile {
  const Profile({
    required this.id,
    required this.accountId,
    required this.type,
    required this.name,
    required this.visibility,
    this.handle,
    this.avatarUrl,
    this.avatarPreset,
    this.bio,
    this.birthday,
    this.ageGroup,
    this.onboardedAt,
  });

  final String id;
  final String accountId;
  final ProfileType type;
  final String name;
  final String? handle;
  final String? avatarUrl;
  final String? avatarPreset;
  final String? bio;
  final Birthday? birthday;
  final ProfileVisibility visibility;
  final AgeGroup? ageGroup;
  final DateTime? onboardedAt;

  bool get isChild => type == ProfileType.child;
  bool get isContact => type == ProfileType.contact;
  bool get isOnboarded => onboardedAt != null;

  static const columns =
      'id, account_id, type, name, handle, avatar_url, avatar_preset, bio, '
      'birth_day, birth_month, birth_year, visibility, age_group, onboarded_at';

  factory Profile.fromJson(Map<String, dynamic> json) {
    final day = json['birth_day'] as int?;
    final month = json['birth_month'] as int?;
    return Profile(
      id: json['id'] as String,
      accountId: json['account_id'] as String,
      type: switch (json['type']) {
        'child' => ProfileType.child,
        'contact' => ProfileType.contact,
        _ => ProfileType.main,
      },
      name: json['name'] as String,
      handle: json['handle'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      avatarPreset: json['avatar_preset'] as String?,
      bio: json['bio'] as String?,
      birthday: day != null && month != null
          ? Birthday(day: day, month: month, year: json['birth_year'] as int?)
          : null,
      visibility: ProfileVisibility.fromDb(json['visibility'] as String?),
      ageGroup: AgeGroup.fromDb(json['age_group'] as String?),
      onboardedAt: json['onboarded_at'] == null
          ? null
          : DateTime.parse(json['onboarded_at'] as String),
    );
  }

  Profile copyWith({
    String? name,
    String? handle,
    String? avatarUrl,
    String? avatarPreset,
    String? bio,
    Birthday? birthday,
    ProfileVisibility? visibility,
    DateTime? onboardedAt,
  }) {
    return Profile(
      id: id,
      accountId: accountId,
      type: type,
      name: name ?? this.name,
      handle: handle ?? this.handle,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarPreset: avatarPreset ?? this.avatarPreset,
      bio: bio ?? this.bio,
      birthday: birthday ?? this.birthday,
      visibility: visibility ?? this.visibility,
      ageGroup: ageGroup,
      onboardedAt: onboardedAt ?? this.onboardedAt,
    );
  }
}

/// Alle Profile, die das angemeldete Konto bedient.
class MyProfiles {
  const MyProfiles({
    required this.main,
    this.children = const [],
    this.contacts = const [],
  });

  final Profile main;
  final List<Profile> children;

  /// Profile ohne App, die ich (mit anderen) pflege.
  final List<Profile> contacts;

  List<Profile> get all => [main, ...children, ...contacts];

  Profile? byId(String? id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// Größen und Vorlieben (optional).
class ProfileDetails {
  const ProfileDetails({
    this.clothingSize,
    this.shoeSize,
    this.ringSize,
    this.favoriteColors = const [],
    this.dislikes = const [],
  });

  final String? clothingSize;
  final String? shoeSize;
  final String? ringSize;
  final List<String> favoriteColors;
  final List<String> dislikes;

  factory ProfileDetails.fromJson(Map<String, dynamic> json) => ProfileDetails(
    clothingSize: json['clothing_size'] as String?,
    shoeSize: json['shoe_size'] as String?,
    ringSize: json['ring_size'] as String?,
    favoriteColors: List<String>.from(json['favorite_colors'] as List? ?? []),
    dislikes: List<String>.from(json['dislikes'] as List? ?? []),
  );

  Map<String, dynamic> toJson() => {
    'clothing_size': clothingSize,
    'shoe_size': shoeSize,
    'ring_size': ringSize,
    'favorite_colors': favoriteColors,
    'dislikes': dislikes,
  };
}

/// Lieferadresse – nur für Gruppen sichtbar, die für diese Person sammeln.
class Address {
  const Address({
    required this.recipient,
    required this.street,
    required this.postalCode,
    required this.city,
    this.country = 'DE',
  });

  final String recipient;
  final String street;
  final String postalCode;
  final String city;
  final String country;

  factory Address.fromJson(Map<String, dynamic> json) => Address(
    recipient: json['recipient'] as String,
    street: json['street'] as String,
    postalCode: json['postal_code'] as String,
    city: json['city'] as String,
    country: json['country'] as String? ?? 'DE',
  );

  Map<String, dynamic> toJson() => {
    'recipient': recipient,
    'street': street,
    'postal_code': postalCode,
    'city': city,
    'country': country,
  };
}

/// Link zum Mitpflegen eines Profils (Kind oder Kontakt), gleicher Pfad wie im Web.
String manageInviteLink(String baseUrl, String token) =>
    '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/m/$token';
