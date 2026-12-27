import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class _CompressRequest {
  final Uint8List bytes;
  final int maxDimension;
  final int quality;

  const _CompressRequest({
    required this.bytes,
    required this.maxDimension,
    required this.quality,
  });
}

class OptimizedImagePayload {
  final Uint8List bytes;
  final String mimeType;

  const OptimizedImagePayload({
    required this.bytes,
    required this.mimeType,
  });
}

/// Compresses large photos (especially from Chrome Web where image_picker
/// ignores maxWidth/imageQuality) down to ~80-150KB JPEG before uploading to Gemini,
/// slashing upload + vision token time from minutes to ~3-5 seconds.
class ImageOptimizerService {
  /// Skip re-encoding if image is already compact (<= 260 KB)
  static const int _skipThresholdBytes = 260 * 1024;

  static Future<OptimizedImagePayload> optimizeForVision(
    Uint8List originalBytes, {
    String originalMimeType = 'image/jpeg',
    int maxDimension = 960,
    int quality = 74,
  }) async {
    if (originalBytes.length <= _skipThresholdBytes) {
      return OptimizedImagePayload(
        bytes: originalBytes,
        mimeType: originalMimeType,
      );
    }

    try {
      final req = _CompressRequest(
        bytes: originalBytes,
        maxDimension: maxDimension,
        quality: quality,
      );
      final compressed = kIsWeb
          ? _compressSync(req)
          : await compute(_compressSync, req);

      if (compressed != null && compressed.length < originalBytes.length) {
        return OptimizedImagePayload(
          bytes: compressed,
          mimeType: 'image/jpeg',
        );
      }
    } catch (_) {
      // Safe fallback to original bytes if format isn't supported
    }

    return OptimizedImagePayload(
      bytes: originalBytes,
      mimeType: originalMimeType,
    );
  }

  static Uint8List? _compressSync(_CompressRequest req) {
    final decoded = img.decodeImage(req.bytes);
    if (decoded == null) return null;

    img.Image working = decoded;
    if (decoded.width > req.maxDimension || decoded.height > req.maxDimension) {
      working = decoded.width >= decoded.height
          ? img.copyResize(decoded, width: req.maxDimension)
          : img.copyResize(decoded, height: req.maxDimension);
    }

    return Uint8List.fromList(
      img.encodeJpg(working, quality: req.quality),
    );
  }
}
