import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'receipt_picker.g.dart';

/// Foto vom Kaufbeleg (Kamera oder Galerie). Austauschbar in Tests.
class PickedReceipt {
  const PickedReceipt(this.bytes, this.extension);

  final Uint8List bytes;
  final String extension;
}

abstract interface class ReceiptPicker {
  /// null, wenn abgebrochen.
  Future<PickedReceipt?> pick({required bool camera});
}

class DeviceReceiptPicker implements ReceiptPicker {
  final _picker = ImagePicker();

  @override
  Future<PickedReceipt?> pick({required bool camera}) async {
    final file = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2400,
      imageQuality: 85,
    );
    if (file == null) return null;
    final name = file.name.toLowerCase();
    final ext = name.endsWith('.png')
        ? 'png'
        : (name.endsWith('.webp') ? 'webp' : 'jpeg');
    return PickedReceipt(await file.readAsBytes(), ext);
  }
}

@Riverpod(keepAlive: true)
ReceiptPicker receiptPicker(Ref ref) => DeviceReceiptPicker();
