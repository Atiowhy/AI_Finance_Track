import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../../domain/models/preprocessed_image.dart';

class ImagePreprocessingService {
  Future<PreprocessedImage> processImage(String imagePath) {
    return compute(_processImage, imagePath);
  }

  Future<void> deleteProcessedImage(PreprocessedImage image) async {
    final file = File(image.processedPath);

    if (await file.exists()) {
      await file.delete();
    }

    final directory = file.parent;

    if (await directory.exists() && await directory.list().isEmpty) {
      await directory.delete();
    }
  }
}

PreprocessedImage _processImage(String imagePath) {
  final stopwatch = Stopwatch()..start();

  const maxInputBytes = 32 * 1024 * 1024;
  const maxInputPixels = 24000000;
  const maxImageDimension = 4096;

  final originalFile = File(imagePath);

  // 1. File validation
  if (!originalFile.existsSync()) {
    throw const FormatException('File gambar tidak ditemukan.');
  }

  final originalSize = originalFile.lengthSync();

  if (originalSize == 0) {
    throw const FormatException('File gambar kosong.');
  }

  if (originalSize > maxInputBytes) {
    throw const FormatException('Ukuran gambar melebihi batas 32 MB.');
  }

  // 2. Read image bytes
  final bytes = originalFile.readAsBytesSync();

  final decoder = img.findDecoderForData(bytes);

  if (decoder == null) {
    throw const FormatException('Format gambar tidak didukung.');
  }

  // 3. Validate dimensions before full decoding
  final imageInfo = decoder.startDecode(bytes);

  if (imageInfo == null) {
    throw const FormatException('Informasi gambar tidak dapat dibaca.');
  }

  if (imageInfo.width <= 0 ||
      imageInfo.height <= 0 ||
      imageInfo.width * imageInfo.height > maxInputPixels) {
    throw const FormatException(
      'Resolusi gambar terlalu besar atau tidak valid. '
      'Gunakan foto dengan resolusi normal.',
    );
  }

  // 4. Decode the first image frame
  final decodedImage = decoder.decodeFrame(0);

  if (decodedImage == null) {
    throw const FormatException('Gambar tidak dapat diproses.');
  }

  // 5. Correct EXIF orientation if required
  var processedImage = decodedImage;

  if (processedImage.exif.imageIfd.hasOrientation &&
      processedImage.exif.imageIfd.orientation != 1) {
    processedImage = img.bakeOrientation(processedImage);
  }

  final originalWidth = processedImage.width;
  final originalHeight = processedImage.height;

  // 6. Adaptive resize
  final longestSide = math.max(processedImage.width, processedImage.height);

  if (longestSide > maxImageDimension) {
    final scale = maxImageDimension / longestSide;

    final newWidth = math.max(1, (processedImage.width * scale).round());

    final newHeight = math.max(1, (processedImage.height * scale).round());

    processedImage = img.copyResize(
      processedImage,
      width: newWidth,
      height: newHeight,
      interpolation: img.Interpolation.average,
    );
  }

  // 7. Encode optimized image
  final isJpeg = decoder is img.JpegDecoder;

  final processedBytes = isJpeg
      ? img.encodeJpg(processedImage, quality: 95)
      : img.encodePng(processedImage);

  // 8. Save a separate temporary file
  final directory = Directory.systemTemp.createTempSync('atio_receipt_');

  final extension = isJpeg ? 'jpg' : 'png';

  final processedFile = File(
    '${directory.path}'
    '${Platform.pathSeparator}'
    'processed.$extension',
  );

  try {
    processedFile.writeAsBytesSync(processedBytes);
  } catch (_) {
    if (processedFile.existsSync()) {
      processedFile.deleteSync();
    }

    directory.deleteSync();
    rethrow;
  }

  stopwatch.stop();

  // 9. Return processing metrics
  return PreprocessedImage(
    originalPath: imagePath,
    processedPath: processedFile.path,
    originalWidth: originalWidth,
    originalHeight: originalHeight,
    processedWidth: processedImage.width,
    processedHeight: processedImage.height,
    originalSizeBytes: originalSize,
    processedSizeBytes: processedBytes.length,
    processingTimeMs: stopwatch.elapsedMilliseconds,
  );
}
