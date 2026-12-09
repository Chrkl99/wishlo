import 'package:material_ui/material_ui.dart';

/// Text-Overlay aus dem Upload: ein ruhiges Etikett im oberen Drittel,
/// gezeichnet von der App (nicht ins Video eingebrannt).
class VideoTextOverlay extends StatelessWidget {
  const VideoTextOverlay({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IgnorePointer(
      child: Align(
        alignment: const Alignment(0, -0.45),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: DecoratedBox(
            key: const Key('video-overlay-text'),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.colorScheme.secondary.withValues(alpha: 0.8),
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                text,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
