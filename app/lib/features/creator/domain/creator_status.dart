/// Stand der eigenen Creator-Bewerbung.
enum CreatorApplicationState { none, pending, accepted, rejected }

/// Eigener Creator-Status (aus `get_my_creator_status`).
class CreatorStatus {
  const CreatorStatus({
    required this.state,
    this.isAdmin = false,
    this.canUpload = false,
    this.displayName,
    this.rejectReason,
    this.appliedAt,
    this.decidedAt,
    this.commissionBp,
  });

  factory CreatorStatus.fromJson(Map<String, dynamic> json) => CreatorStatus(
    state: switch (json['status']) {
      'pending' => CreatorApplicationState.pending,
      'accepted' => CreatorApplicationState.accepted,
      'rejected' => CreatorApplicationState.rejected,
      _ => CreatorApplicationState.none,
    },
    isAdmin: json['is_admin'] as bool? ?? false,
    canUpload: json['can_upload'] as bool? ?? false,
    displayName: json['display_name'] as String?,
    rejectReason: json['reject_reason'] as String?,
    appliedAt: _date(json['applied_at']),
    decidedAt: _date(json['decided_at']),
    commissionBp: (json['commission_bp'] as num?)?.toInt(),
  );

  static const none = CreatorStatus(state: CreatorApplicationState.none);

  final CreatorApplicationState state;

  /// Wishlo-Team: lädt ohne Bewerbung und ohne Prüfung hoch.
  final bool isAdmin;

  /// Angenommene Creator und Admins.
  final bool canUpload;
  final String? displayName;
  final String? rejectReason;
  final DateTime? appliedAt;
  final DateTime? decidedAt;

  /// Provisionsanteil in Basispunkten (7000 = 70 %).
  final int? commissionBp;

  /// Bewerben möglich: noch nie beworben oder abgelehnt (und kein Admin).
  bool get canApply =>
      !isAdmin &&
      !canUpload &&
      (state == CreatorApplicationState.none ||
          state == CreatorApplicationState.rejected);

  static DateTime? _date(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toLocal() : null;
}

/// Eingaben des Bewerbungsformulars.
class CreatorApplication {
  const CreatorApplication({
    required this.displayName,
    required this.socialUrl,
    required this.followerCount,
    required this.description,
    required this.acceptGuidelines,
    required this.acceptTerms,
  });

  final String displayName;
  final String socialUrl;
  final int followerCount;
  final String description;
  final bool acceptGuidelines;
  final bool acceptTerms;
}

/// Prüft einen Instagram-/TikTok-Link wie das Backend
/// (`app.normalize_social_url`); null = ungültig.
String? normalizeSocialUrl(String input) {
  var v = input.trim();
  if (v.isEmpty) return null;
  if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(v)) {
    v = 'https://$v';
  }
  v = v.replaceFirst(RegExp(r'^http://', caseSensitive: false), 'https://');
  final ok = RegExp(
    r'^https://((www|m)\.)?(instagram\.com|tiktok\.com)/\S+$',
    caseSensitive: false,
  ).hasMatch(v);
  return ok ? v : null;
}

/// Followerzahl aus freier Eingabe („12.400“, „12 400“); null = ungültig.
int? parseFollowerCount(String input) {
  final digits = input.replaceAll(RegExp(r'[\s.,]'), '');
  if (digits.isEmpty || !RegExp(r'^\d{1,10}$').hasMatch(digits)) return null;
  final n = int.parse(digits);
  return n <= 1000000000 ? n : null;
}
