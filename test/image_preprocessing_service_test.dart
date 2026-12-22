import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:finance_tracker/features/receipt_scanner/'
    'data/services/image_preprocessing_service.dart';

void main() {
  late Directory tempDirectory;
  late ImagePreprocessingService service;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('receipt_test_');

    service = ImagePreprocessingService();
  });

  tearDown(() async {
    await for (final entry in tempDirectory.list()) {
      if (entry is File) {
        await entry.delete();
      }
    }

    await tempDirectory.delete();
  });

  test('Gambar kecil tidak diperbesar', () async {
    final image = img.Image(width: 600, height: 1600);

    final file = File(
      '${tempDirectory.path}'
      '${Platform.pathSeparator}'
      'receipt.png',
    );

    await file.writeAsBytes(img.encodePng(image));

    final result = await service.processImage(file.path);

    addTearDown(() => service.deleteProcessedImage(result));

    expect(result.processedWidth, 600);
    expect(result.processedHeight, 1600);

    expect(result.processedPath, isNot(result.originalPath));

    expect(await file.exists(), isTrue);

    expect(await File(result.processedPath).exists(), isTrue);
  });

  test('Gambar panjang di-resize secara proporsional', () async {
    final image = img.Image(width: 500, height: 5000);

    final file = File(
      '${tempDirectory.path}'
      '${Platform.pathSeparator}'
      'long_receipt.png',
    );

    await file.writeAsBytes(img.encodePng(image));

    final result = await service.processImage(file.path);

    addTearDown(() => service.deleteProcessedImage(result));

    expect(result.processedHeight, 4096);
    expect(result.processedWidth, 410);
  });

  test('File yang tidak ditemukan ditolak', () async {
    final path =
        '${tempDirectory.path}'
        '${Platform.pathSeparator}'
        'missing.png';

    await expectLater(
      service.processImage(path),
      throwsA(isA<FormatException>()),
    );
  });
}
