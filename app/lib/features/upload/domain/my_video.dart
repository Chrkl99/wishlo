/// Status eines eigenen Videos (setzt nur das Backend).
enum VideoStatus {
  processing,
  review,
  live,
  removed;

  static VideoStatus fromDb(String? v) =>
      values.firstWhere((s) => s.name == v, orElse: () => processing);
}

/// Eigenes Video für "Meine Videos" – inklusive Status und Begründung der
/// Prüfung (DSA: Nutzer erfahren, warum etwas nicht live ist).
class MyVideo {
  const MyVideo({
    required this.id,
    required this.status,
    required this.createdAt,
    required this.productTitle,
    this.caption,
    this.thumbnailUrl,
    this.moderationReason,
    this.isAd = false,
    this.duration,
  });

  final String id;
  final VideoStatus status;
  final DateTime createdAt;
  final String productTitle;
  final String? caption;
  final String? thumbnailUrl;
  final String? moderationReason;
  final bool isAd;
  final Duration? duration;

  factory MyVideo.fromJson(Map<String, dynamic> json) {
    final ms = json['duration_ms'] as int?;
    final product = json['products'] as Map<String, dynamic>?;
    return MyVideo(
      id: json['id'] as String,
      status: VideoStatus.fromDb(json['status'] as String?),
      createdAt: DateTime.parse(json['created_at'] as String),
      productTitle: product?['title'] as String? ?? '',
      caption: json['caption'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
      moderationReason: json['moderation_reason'] as String?,
      isAd: json['is_ad'] as bool? ?? false,
      duration: ms == null ? null : Duration(milliseconds: ms),
    );
  }
}

/// Ergebnis von `create-upload`.
class UploadStart {
  const UploadStart({
    required this.videoId,
    required this.uploadUrl,
    required this.mock,
    this.status,
  });

  final String videoId;

  /// Ziel für den Datei-Upload (Mux Direct Upload); null im Mock-Modus.
  final String? uploadUrl;
  final bool mock;

  /// Im Mock-Modus steht das Ergebnis der Prüfung sofort fest.
  final VideoStatus? status;

  factory UploadStart.fromJson(Map<String, dynamic> json) => UploadStart(
    videoId: json['videoId'] as String,
    uploadUrl: json['uploadUrl'] as String?,
    mock: json['mock'] as bool? ?? false,
    status: json['status'] == null
        ? null
        : VideoStatus.fromDb(json['status'] as String),
  );
}
