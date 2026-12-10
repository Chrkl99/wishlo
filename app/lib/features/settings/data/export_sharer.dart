import 'dart:io';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';

part 'export_sharer.g.dart';

/// Legt den Export als Datei ab und öffnet das Teilen-Menü (speichern,
/// mailen, …). In Tests überschreiben.
typedef ExportSharer = Future<void> Function(String json, String subject);

@Riverpod(keepAlive: true)
ExportSharer exportSharer(Ref ref) => (json, subject) async {
  final stamp = DateTime.now().toIso8601String().substring(0, 10);
  final file = File('${Directory.systemTemp.path}/wishlo-export-$stamp.json');
  await file.writeAsString(json, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'application/json')],
      subject: subject,
    ),
  );
};
