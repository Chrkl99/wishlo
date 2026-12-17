import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:video_player/video_player.dart';

import '../domain/upload_draft.dart';

part 'media_picker.g.dart';

enum VideoOrigin { camera, gallery }

/// Video aufnehmen oder aus der Galerie wählen und die Eckdaten auslesen.
/// Abstrahiert, damit der Upload-Ablauf ohne Kamera testbar ist.
abstract interface class MediaPicker {
  /// null, wenn der Nutzer abbricht.
  Future<PickedVideo?> pick(VideoOrigin origin);

  /// Mehrere Fotos aus der Galerie; leer, wenn der Nutzer abbricht.
  Future<List<PickedImage>> pickImages();
}

@Riverpod(keepAlive: true)
MediaPicker mediaPicker(Ref ref) => DeviceMediaPicker();

class DeviceMediaPicker implements MediaPicker {
  final _picker = ImagePicker();

  @override
  Future<PickedVideo?> pick(VideoOrigin origin) async {
    final file = await _picker.pickVideo(
      source: origin == VideoOrigin.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      // Bei der Aufnahme direkt begrenzen; Galerie-Videos werden gekürzt
      maxDuration: origin == VideoOrigin.camera ? UploadLimits.maxClip : null,
    );
    if (file == null) return null;
    return probe(file.path);
  }

  @override
  Future<List<PickedImage>> pickImages() async {
    final files = await _picker.pickMultiImage(limit: UploadLimits.imagesMax);
    return [for (final f in files) PickedImage(path: f.path)];
  }

  /// Liest Länge und Format mit dem Player (keine zusätzliche Bibliothek).
  static Future<PickedVideo> probe(String path) async {
    final controller = VideoPlayerController.file(File(path));
    try {
      await controller.initialize();
      final v = controller.value;
      var width = v.size.width.round();
      var height = v.size.height.round();
      if (v.rotationCorrection % 180 != 0) (width, height) = (height, width);
      return PickedVideo(
        path: path,
        duration: v.duration,
        width: width,
        height: height,
        sizeBytes: await File(path).length(),
      );
    } finally {
      await controller.dispose();
    }
  }
}
