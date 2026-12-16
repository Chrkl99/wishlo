import 'dart:async';
import 'dart:io';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/my_video.dart';
import '../domain/upload_draft.dart';
import '../domain/shop_link.dart';

part 'upload_repository.g.dart';

/// Upload, Shop-Link-Prüfung und eigene Videos. Ob ein Upload erlaubt ist
/// (nur Creator, Tageslimit, Länge, Auflösung, Links) entscheidet das Backend.
abstract interface class UploadRepository {
  Future<UploadStart> start(UploadDraft draft);

  /// Lädt die Datei zum Video-Dienst hoch und meldet den Fortschritt (0..1).
  Future<void> sendFile(
    String uploadUrl,
    PickedVideo video, {
    required void Function(double progress) onProgress,
  });

  /// Lädt die Fotos eines Foto-Beitrags hoch (Fortschritt 0..1).
  Future<void> sendImages(
    String uploadUrl,
    List<PickedImage> images, {
    required void Function(double progress) onProgress,
  });

  Future<List<MyVideo>> myVideos(String mainProfileId);
  Future<void> delete(String videoId);

  /// Links auslesen lassen (Name, Bild, Preis, Verfügbarkeit). Das Ergebnis
  /// speichert das Backend; der Upload übernimmt es von dort.
  Future<List<ShopLinkCheck>> checkLinks(VideoKind kind, List<String> urls);
}

@Riverpod(keepAlive: true)
UploadRepository uploadRepository(Ref ref) =>
    SupabaseUploadRepository(ref.watch(supabaseClientProvider));

class SupabaseUploadRepository implements UploadRepository {
  SupabaseUploadRepository(this._client);

  final SupabaseClient _client;

  static const _videoColumns =
      'id, status, created_at, caption, thumbnail_url, moderation_reason, '
      'is_ad, duration_ms, kind, brand, review_reason, products(title)';

  @override
  Future<UploadStart> start(UploadDraft draft) => guard(() async {
    final res = await _client.functions.invoke(
      'create-upload',
      body: draft.toRequest(),
    );
    return UploadStart.fromJson(res.data as Map<String, dynamic>);
  });

  @override
  Future<void> sendFile(
    String uploadUrl,
    PickedVideo video, {
    required void Function(double progress) onProgress,
  }) => guard(() async {
    final file = File(video.path);
    final total = await file.length();
    final client = HttpClient();
    try {
      final request = await client.putUrl(Uri.parse(uploadUrl));
      request.contentLength = total;
      request.headers.contentType = ContentType('video', 'mp4');
      var sent = 0;
      await request.addStream(
        file.openRead().map((chunk) {
          sent += chunk.length;
          onProgress(total == 0 ? 1 : sent / total);
          return chunk;
        }),
      );
      final response = await request.close();
      await response.drain<void>();
      if (response.statusCode >= 300) {
        throw AppFailure.unexpected('upload ${response.statusCode}');
      }
    } finally {
      client.close();
    }
  });

  // TODO(backend): Speicherort und Ablauf für Foto-Beiträge festlegen
  // (z. B. Supabase Storage, je Bild eine signierte Upload-URL).
  @override
  Future<void> sendImages(
    String uploadUrl,
    List<PickedImage> images, {
    required void Function(double progress) onProgress,
  }) => guard(() async {
    throw AppFailure.unexpected('photo posts not supported by backend yet');
  });

  @override
  Future<List<MyVideo>> myVideos(String mainProfileId) => guard(() async {
    final rows = await _client
        .from('videos')
        .select(_videoColumns)
        .eq('creator_profile_id', mainProfileId)
        .order('created_at', ascending: false)
        .limit(100);
    // Entfernte Videos bleiben mit Begründung 30 Tage sichtbar (DSA-Hinweis)
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    return rows
        .map(MyVideo.fromJson)
        .where(
          (v) => v.status != VideoStatus.removed || v.createdAt.isAfter(cutoff),
        )
        .toList();
  });

  @override
  Future<void> delete(String videoId) => guard(() async {
    await _client.from('videos').delete().eq('id', videoId);
  });

  @override
  Future<List<ShopLinkCheck>> checkLinks(VideoKind kind, List<String> urls) =>
      guard(() async {
        final res = await _client.functions.invoke(
          'shop-links',
          body: {'kind': kind.dbValue, 'urls': urls},
        );
        final data = res.data as Map<String, dynamic>;
        return (data['checks'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(ShopLinkCheck.fromJson)
            .toList();
      });
}
