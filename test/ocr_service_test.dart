import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:google_mlkit_text_recognition/'
    'google_mlkit_text_recognition.dart';

import 'package:finance_tracker/features/receipt_scanner/'
    'data/services/ocr_service.dart';

import 'package:finance_tracker/features/receipt_scanner/'
    'domain/models/ocr_result.dart';

class FakeTextRecognizer extends TextRecognizer {
  FakeTextRecognizer({required this.result, this.shouldFail = false});

  final RecognizedText result;

  final bool shouldFail;

  bool isClosed = false;

  @override
  Future<RecognizedText> processImage(InputImage inputImage) async {
    if (shouldFail) {
      throw StateError('Simulated OCR failure');
    }

    return result;
  }

  @override
  Future<void> close() async {
    isClosed = true;
  }
}

RecognizedText createSampleResult() {
  final element = TextElement(
    text: 'Rp12.000',
    symbols: [],
    boundingBox: const Rect.fromLTRB(100, 200, 220, 230),
    recognizedLanguages: [],
    cornerPoints: [],
    confidence: 0.98,
    angle: 0,
  );

  final line = TextLine(
    text: 'Rp12.000',
    elements: [element],
    boundingBox: const Rect.fromLTRB(100, 200, 220, 230),
    recognizedLanguages: [],
    cornerPoints: [],
    confidence: 0.98,
    angle: 0,
  );

  final block = TextBlock(
    text: 'Rp12.000',
    lines: [line],
    boundingBox: const Rect.fromLTRB(100, 200, 220, 230),
    recognizedLanguages: [],
    cornerPoints: [],
  );

  return RecognizedText(text: 'Rp12.000', blocks: [block]);
}

void main() {
  late Directory tempDirectory;

  late File imageFile;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('ocr_test_');

    imageFile = File(
      '${tempDirectory.path}'
      '${Platform.pathSeparator}'
      'receipt.jpg',
    );

    // Placeholder file for unit testing.
    // No actual image decoding is performed.
    await imageFile.writeAsBytes([1]);
  });

  tearDown(() async {
    if (await imageFile.exists()) {
      await imageFile.delete();
    }

    await tempDirectory.delete();
  });

  test('OCR result berhasil dipetakan ke domain model', () async {
    final recognizer = FakeTextRecognizer(result: createSampleResult());

    final service = OcrService(recognizerFactory: () => recognizer);

    final result = await service.recognizeImage(imageFile.path);

    expect(result.text, 'Rp12.000');
    expect(result.hasText, isTrue);
    expect(result.blockCount, 1);
    expect(result.lineCount, 1);
    expect(result.elementCount, 1);

    expect(result.blocks.first.level, OcrTextLevel.block);

    expect(result.lines.first.level, OcrTextLevel.line);

    expect(result.elements.first.level, OcrTextLevel.element);

    expect(result.elements.first.confidence, 0.98);

    expect(result.elements.first.boundingBox.left, 100);

    expect(result.elements.first.boundingBox.width, 120);

    expect(recognizer.isClosed, isTrue);

    expect(service.isProcessing, isFalse);
  });

  test('OCR tanpa teks menghasilkan empty result', () async {
    final recognizer = FakeTextRecognizer(
      result: RecognizedText(text: '', blocks: []),
    );

    final service = OcrService(recognizerFactory: () => recognizer);

    final result = await service.recognizeImage(imageFile.path);

    expect(result.hasText, isFalse);
    expect(result.blockCount, 0);
    expect(result.lineCount, 0);
    expect(result.elementCount, 0);

    expect(recognizer.isClosed, isTrue);
  });

  test('File yang tidak ditemukan ditolak', () async {
    final service = OcrService();

    final missingPath =
        '${tempDirectory.path}'
        '${Platform.pathSeparator}'
        'missing.jpg';

    await expectLater(
      service.recognizeImage(missingPath),
      throwsA(isA<FormatException>()),
    );

    expect(service.isProcessing, isFalse);
  });

  test('Resource tetap ditutup ketika OCR gagal', () async {
    final recognizer = FakeTextRecognizer(
      result: createSampleResult(),
      shouldFail: true,
    );

    final service = OcrService(recognizerFactory: () => recognizer);

    await expectLater(
      service.recognizeImage(imageFile.path),
      throwsA(isA<StateError>()),
    );

    expect(recognizer.isClosed, isTrue);

    expect(service.isProcessing, isFalse);
  });

  test('File kosong ditolak', () async {
    await imageFile.writeAsBytes([]);

    final service = OcrService();

    await expectLater(
      service.recognizeImage(imageFile.path),
      throwsA(isA<FormatException>()),
    );

    expect(service.isProcessing, isFalse);
  });
}
