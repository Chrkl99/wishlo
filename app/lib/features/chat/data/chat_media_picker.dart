import 'dart:io';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../upload/data/media_picker.dart';

part 'chat_media_picker.g.dart';

enum ChatMediaKind { image, video }

class PickedChatMedia {
  const PickedChatMedia({
    required this.kind,
    required this.path,
    required this.extension,
    required this.contentType,
    required this.sizeBytes,
    this.width,
    this.height,
    this.duration,
  });

  final ChatMediaKind kind;
  final String path;
  final String extension;
  final String contentType;
  final int sizeBytes;
  final int? width;
  final int? height;
  final Duration? duration;
}

/// Foto oder Video für den Chat wählen. Austauschbar in Tests.
abstract interface class ChatMediaPicker {
  /// null, wenn abgebrochen.
  Future<PickedChatMedia?> pick(ChatMediaKind kind, {required bool camera});
}

class DeviceChatMediaPicker implements ChatMediaPicker {
  final _picker = ImagePicker();

  @override
  Future<PickedChatMedia?> pick(
    ChatMediaKind kind, {
    required bool camera,
  }) async {
    final source = camera ? ImageSource.camera : ImageSource.gallery;
    if (kind == ChatMediaKind.image) {
      // Verkleinert und komprimiert auf dem Gerät
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 82,
      );
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final name = file.name.toLowerCase();
      final ext = name.endsWith('.png')
          ? 'png'
          : name.endsWith('.webp')
          ? 'webp'
          : name.endsWith('.gif')
          ? 'gif'
          : 'jpg';
      return PickedChatMedia(
        kind: kind,
        path: file.path,
        extension: ext,
        contentType: ext == 'jpg' ? 'image/jpeg' : 'image/$ext',
        sizeBytes: bytes.length,
        width: frame.image.width,
        height: frame.image.height,
      );
    }
    final file = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 2),
    );
    if (file == null) return null;
    final probe = await DeviceMediaPicker.probe(file.path);
    final isMov = file.name.toLowerCase().endsWith('.mov');
    return PickedChatMedia(
      kind: kind,
      path: file.path,
      extension: isMov ? 'mov' : 'mp4',
      contentType: isMov ? 'video/quicktime' : 'video/mp4',
      sizeBytes: await File(file.path).length(),
      width: probe.width,
      height: probe.height,
      duration: probe.duration,
    );
  }
}

@Riverpod(keepAlive: true)
ChatMediaPicker chatMediaPicker(Ref ref) => DeviceChatMediaPicker();
