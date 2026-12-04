import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Image validation + compression for uploads (FR-FILE-03/05; NFR-PERF-04).
/// Shared by record attachments now and pet photos (#12) later.
abstract final class ImageCompressor {
  static const maxInputBytes = 15 * 1024 * 1024; // 15 MB sanity limit
  static const allowedMimeTypes = {'image/jpeg', 'image/jpg', 'image/png'};

  /// Compresses to JPEG, max 1600px on the long edge, quality 80 — plenty
  /// for record/photo viewing and small enough for the 2 GB target device.
  static Future<Uint8List> compressFile(String path) async {
    final result = await FlutterImageCompress.compressWithFile(
      path,
      minWidth: 1600,
      minHeight: 1600,
      quality: 80,
      format: CompressFormat.jpeg,
    );
    if (result == null) {
      throw StateError('Could not process the image. Try another photo.');
    }
    return result;
  }

  static void validate({required String mimeType, required int sizeBytes}) {
    if (!allowedMimeTypes.contains(mimeType.toLowerCase())) {
      throw StateError('Only JPG and PNG images are supported.');
    }
    if (sizeBytes <= 0 || sizeBytes > maxInputBytes) {
      throw StateError('Image is too large (max 15 MB).');
    }
  }
}
