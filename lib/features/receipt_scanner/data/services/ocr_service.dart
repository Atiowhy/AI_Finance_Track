import 'dart:io';
import 'dart:ui';

import 'package:google_mlkit_text_recognition/'
    'google_mlkit_text_recognition.dart';

import '../../domain/models/ocr_result.dart';

class OcrService {
  OcrService({TextRecognizer Function()? recognizerFactory})
    : _recognizerFactory =
          recognizerFactory ??
          (() => TextRecognizer(script: TextRecognitionScript.latin));

  final TextRecognizer Function() _recognizerFactory;

  bool _isProcessing = false;

  bool get isProcessing => _isProcessing;

  Future<OcrResult> recognizeImage(String imagePath) async {
    if (_isProcessing) {
      throw StateError('OCR sedang berjalan.');
    }

    _isProcessing = true;

    TextRecognizer? recognizer;
    Object? processingError;

    final stopwatch = Stopwatch();

    try {
      // 1. Validate input file
      final file = File(imagePath);

      if (!await file.exists()) {
        throw const FormatException('File gambar tidak ditemukan.');
      }

      if (await file.length() == 0) {
        throw const FormatException('File gambar kosong.');
      }

      // 2. Create ML Kit recognizer
      recognizer = _recognizerFactory();

      // 3. Prepare InputImage
      final inputImage = InputImage.fromFilePath(imagePath);

      // 4. Start processing measurement
      stopwatch.start();

      // 5. Run OCR
      final recognizedText = await recognizer.processImage(inputImage);

      stopwatch.stop();

      // 6. Convert ML Kit result
      return OcrResult(
        imagePath: imagePath,
        text: recognizedText.text,
        blocks: recognizedText.blocks.map(_mapBlock).toList(),
        processingTimeMs: stopwatch.elapsedMilliseconds,
      );
    } catch (error) {
      processingError = error;
      rethrow;
    } finally {
      stopwatch.stop();

      try {
        if (recognizer != null) {
          await recognizer.close();
        }
      } catch (_) {
        // Preserve the original error if OCR failed.
        if (processingError == null) {
          rethrow;
        }
      } finally {
        _isProcessing = false;
      }
    }
  }

  OcrBoundingBox _mapBoundingBox(Rect rect) {
    return OcrBoundingBox(
      left: rect.left,
      top: rect.top,
      right: rect.right,
      bottom: rect.bottom,
    );
  }

  OcrTextNode _mapBlock(TextBlock block) {
    return OcrTextNode(
      text: block.text,
      level: OcrTextLevel.block,
      boundingBox: _mapBoundingBox(block.boundingBox),
      children: block.lines.map(_mapLine).toList(),
    );
  }

  OcrTextNode _mapLine(TextLine line) {
    return OcrTextNode(
      text: line.text,
      level: OcrTextLevel.line,
      boundingBox: _mapBoundingBox(line.boundingBox),
      confidence: line.confidence,
      angle: line.angle,
      children: line.elements.map(_mapElement).toList(),
    );
  }

  OcrTextNode _mapElement(TextElement element) {
    return OcrTextNode(
      text: element.text,
      level: OcrTextLevel.element,
      boundingBox: _mapBoundingBox(element.boundingBox),
      confidence: element.confidence,
      angle: element.angle,
    );
  }
}
