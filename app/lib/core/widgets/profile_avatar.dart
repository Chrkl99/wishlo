import 'package:material_ui/material_ui.dart';

/// Gezeichnete Avatare (Pflicht für Kinderprofile, optional für Erwachsene).
/// Die IDs werden in `profiles.avatar_preset` gespeichert.
class AvatarPreset {
  const AvatarPreset(this.id, this.icon, this.color);

  final String id;
  final IconData icon;
  final Color color;

  static const all = [
    AvatarPreset('fox', Icons.pets, Color(0xFFFF8A5B)),
    AvatarPreset('bunny', Icons.cruelty_free, Color(0xFFE59AC8)),
    AvatarPreset('bird', Icons.flutter_dash, Color(0xFF5BA4FF)),
    AvatarPreset('bee', Icons.emoji_nature, Color(0xFFF2C14E)),
    AvatarPreset('rocket', Icons.rocket_launch, Color(0xFF7A6CF0)),
    AvatarPreset('ball', Icons.sports_soccer, Color(0xFF3DBE8B)),
    AvatarPreset('palette', Icons.palette, Color(0xFFEF6B6B)),
    AvatarPreset('music', Icons.music_note, Color(0xFF1FB5A8)),
    AvatarPreset('star', Icons.star, Color(0xFFFFB547)),
    AvatarPreset('leaf', Icons.eco, Color(0xFF6BBF59)),
    AvatarPreset('bear', Icons.child_care, Color(0xFFB98A62)),
    AvatarPreset('castle', Icons.castle, Color(0xFF8C2F6B)),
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
        backgroundColor: preset.color.withValues(alpha: 0.2),
        child: Icon(preset.icon, color: preset.color, size: radius),
      );
    } else {
      avatar = CircleAvatar(
        radius: radius,
        backgroundColor: scheme.primaryContainer,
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
