import 'package:material_ui/material_ui.dart';

/// Zwei-Wege-Schalter ganz oben (Entdecken: "Für dich | Freunde",
/// Profil: "Für mich | Freunde"). Gleiche Form überall; [onVideo] für
/// dunklen Videohintergrund.
class TopSwitch<T> extends StatelessWidget {
  const TopSwitch({
    required this.value,
    required this.segments,
    required this.onChanged,
    this.onVideo = false,
    super.key,
  });

  final T value;
  final List<(T, String, Key)> segments;
  final ValueChanged<T> onChanged;
  final bool onVideo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SegmentedButton<T>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        backgroundColor: onVideo
            ? const Color(0x40000000)
            : scheme.surfaceContainerHigh,
        foregroundColor: onVideo ? Colors.white : scheme.onSurfaceVariant,
        selectedBackgroundColor: onVideo ? Colors.white : scheme.onSurface,
        selectedForegroundColor: onVideo ? Colors.black : scheme.surface,
        side: BorderSide(
          color: onVideo ? const Color(0x33FFFFFF) : Colors.transparent,
        ),
      ),
      segments: [
        for (final (v, label, key) in segments)
          ButtonSegment(
            value: v,
            label: Text(label, key: key),
          ),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}
