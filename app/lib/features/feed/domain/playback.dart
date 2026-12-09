/// Wo Videos herkommen. Echte Videos: Mux-HLS über die Playback-ID.
/// Seed-Videos ("mock-…") nutzen ein Testvideo, bis Mux eingerichtet ist.
class PlaybackConfig {
  const PlaybackConfig({
    required this.muxStreamBase,
    required this.mockVideoUrl,
  });

  final String muxStreamBase;
  final String mockVideoUrl;

  static const mockPrefix = 'mock-';

  Uri? videoUrl(String? playbackId) {
    if (playbackId == null || playbackId.isEmpty) return null;
    if (playbackId.startsWith(mockPrefix)) {
      return mockVideoUrl.isEmpty ? null : Uri.tryParse(mockVideoUrl);
    }
    return Uri.parse('$muxStreamBase/$playbackId.m3u8');
  }
}

/// Welche Seiten vorgeladen werden: die aktuelle, die nächsten [ahead] und
/// [behind] davor (zurückwischen ohne Wartezeit).
Set<int> preloadWindow(
  int current,
  int length, {
  int ahead = 2,
  int behind = 1,
}) {
  if (length <= 0) return const {};
  final from = (current - behind).clamp(0, length - 1);
  final to = (current + ahead).clamp(0, length - 1);
  return {for (var i = from; i <= to; i++) i};
}
