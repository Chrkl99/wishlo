import 'package:material_ui/material_ui.dart';

/// Gezeichnete Avatare (Pflicht für Kinderprofile, optional für Erwachsene).
/// Die IDs werden in `profiles.avatar_preset` gespeichert.
class AvatarPreset {
  const AvatarPreset(this.id, this.icon, this.color);

  final String id;
  final IconData icon;
  final Color color;

  static const all = [
    AvatarPreset('fox', Icons.pets, Color(0xFFC98468)),
    AvatarPreset('bunny', Icons.cruelty_free, Color(0xFFB98AA6)),
    AvatarPreset('bird', Icons.flutter_dash, Color(0xFF6F93B8)),
    AvatarPreset('bee', Icons.emoji_nature, Color(0xFFC4A052)),
    AvatarPreset('rocket', Icons.rocket_launch, Color(0xFF857DB5)),
    AvatarPreset('ball', Icons.sports_soccer, Color(0xFF5F9C80)),
    AvatarPreset('palette', Icons.palette, Color(0xFFC07670)),
    AvatarPreset('music', Icons.music_note, Color(0xFF5A9C94)),
    AvatarPreset('star', Icons.star, Color(0xFFC79A55)),
    AvatarPreset('leaf', Icons.eco, Color(0xFF7E9F6C)),
    AvatarPreset('bear', Icons.child_care, Color(0xFFA2856A)),
    AvatarPreset('castle', Icons.castle, Color(0xFF86687F)),
  ];

  static AvatarPreset? byId(String? id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// Rundes Profilbild: Foto, gezeichneter Avatar oder Initiale.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    required this.name,
    this.avatarUrl,
    this.avatarPreset,
    this.radius = 20,
    this.ringColor,
    super.key,
  });

  final String name;
  final String? avatarUrl;
  final String? avatarPreset;
  final double radius;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final preset = AvatarPreset.byId(avatarPreset);
    final Widget avatar;
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      avatar = CircleAvatar(
        radius: radius,
        backgroundColor: scheme.surfaceContainerHighest,
        backgroundImage: NetworkImage(avatarUrl!),
      );
    } else if (preset != null) {
      avatar = CircleAvatar(
        radius: radius,
        backgroundColor: preset.color.withValues(alpha: 0.16),
        child: Icon(preset.icon, color: preset.color, size: radius),
      );
    } else {
      avatar = CircleAvatar(
        radius: radius,
        backgroundColor: scheme.surfaceContainerHighest,
        child: Text(
          name.isEmpty ? '?' : name.characters.first.toUpperCase(),
          style: TextStyle(
            fontSize: radius * 0.9,
            color: scheme.onPrimaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    if (ringColor == null) return avatar;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ringColor!, width: 2.5),
      ),
      child: avatar,
    );
  }
}
