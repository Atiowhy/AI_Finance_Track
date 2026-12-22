import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/services/receipt_image_picker.dart';
import '../../data/services/image_preprocessing_service.dart';
import '../../data/services/ocr_service.dart';

import '../../domain/models/preprocessed_image.dart';
import '../../domain/models/ocr_result.dart';

import '../widgets/ocr_result_view.dart';

class ReceiptScannerPage extends StatefulWidget {
  const ReceiptScannerPage({super.key, this.imagePicker});

  final ReceiptImagePicker? imagePicker;

  @override
  State<ReceiptScannerPage> createState() => _ReceiptScannerPageState();
}

class _ReceiptScannerPageState extends State<ReceiptScannerPage> {
  // ============================================================
  // SERVICES
  // ============================================================

  late final ReceiptImagePicker _imagePicker;

  final ImagePreprocessingService _preprocessingService =
      ImagePreprocessingService();

  final OcrService _ocrService = OcrService();

  // ============================================================
  // IMAGE STATE
  // ============================================================

  XFile? _selectedImage;

  PreprocessedImage? _processedImage;

  // ============================================================
  // OCR STATE
  // ============================================================

  OcrResult? _originalOcrResult;

  OcrResult? _processedOcrResult;

  // ============================================================
  // UI STATE
  // ============================================================

  bool _isLoading = true;

  bool _isProcessing = false;

  bool _isRecognizing = false;

  bool _showProcessedImage = false;

  String? _errorMessage;

  // ============================================================
  // GETTERS
  // ============================================================

  bool get _isBusy => _isLoading || _isProcessing || _isRecognizing;

  String? get _previewImagePath {
    if (_showProcessedImage && _processedImage != null) {
      return _processedImage!.processedPath;
    }

    return _selectedImage?.path;
  }

  OcrResult? get _activeOcrResult {
    return _showProcessedImage ? _processedOcrResult : _originalOcrResult;
  }

  String get _activeSourceLabel {
    return _showProcessedImage ? 'Processed' : 'Original';
  }

  String get _loadingMessage {
    if (_isRecognizing) {
      return 'Sedang membaca teks struk...';
    }

    if (_isProcessing) {
      return 'Sedang memproses gambar...';
    }

    return 'Sedang mengambil gambar...';
  }

  // ============================================================
  // INITIALIZATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    _imagePicker = widget.imagePicker ?? ReceiptImagePicker();

    _recoverLostImage();
  }

  // ============================================================
  // RECOVER LOST IMAGE
  // ============================================================

  Future<void> _recoverLostImage() async {
    try {
      final image = await _imagePicker.recoverLostImage();

      if (!mounted) return;

      setState(() {
        _selectedImage = image;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Gambar sebelumnya tidak dapat dipulihkan.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // TEMPORARY FILE CLEANUP
  // ============================================================

  Future<void> _deleteTemporaryImage(PreprocessedImage? image) async {
    if (image == null) return;

    try {
      await _preprocessingService.deleteProcessedImage(image);
    } catch (_) {
      // Temporary file cleanup must not crash the app.
    }
  }

  // ============================================================
  // PICK IMAGE
  // ============================================================

  Future<void> _pickImage(ImageSource source) async {
    if (_isBusy) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final XFile? image;

      if (source == ImageSource.camera) {
        image = await _imagePicker.pickFromCamera();
      } else {
        image = await _imagePicker.pickFromGallery();
      }

      if (!mounted) return;

      if (image != null) {
        final previousImage = _processedImage;

        setState(() {
          // Set new image
          _selectedImage = image;

          // Reset previous preprocessing
          _processedImage = null;

          // Reset previous OCR results
          _originalOcrResult = null;
          _processedOcrResult = null;

          // Reset preview
          _showProcessedImage = false;
        });

        await _deleteTemporaryImage(previousImage);
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Gagal mengambil gambar. '
            'Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // IMAGE PREPROCESSING
  // ============================================================

  Future<void> _processSelectedImage() async {
    final selectedImage = _selectedImage;

    if (_isBusy || selectedImage == null || _processedImage != null) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final result = await _preprocessingService.processImage(
        selectedImage.path,
      );

      if (!mounted) {
        await _deleteTemporaryImage(result);
        return;
      }

      setState(() {
        _processedImage = result;
        _showProcessedImage = true;
      });
    } on FormatException catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Gagal memproses gambar. '
            'Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // ============================================================
  // OCR TEXT RECOGNITION
  // ============================================================

  Future<void> _recognizeSelectedImage() async {
    final imagePath = _previewImagePath;

    final processedImage = _processedImage;

    final useProcessedImage = _showProcessedImage;

    if (_isBusy || imagePath == null || processedImage == null) {
      return;
    }

    setState(() {
      _isRecognizing = true;
      _errorMessage = null;

      // Reset only the OCR result being processed.
      // The other result remains available.

      if (useProcessedImage) {
        _processedOcrResult = null;
      } else {
        _originalOcrResult = null;
      }
    });

    try {
      final result = await _ocrService.recognizeImage(imagePath);

      if (!mounted) return;

      setState(() {
        if (useProcessedImage) {
          _processedOcrResult = result;
        } else {
          _originalOcrResult = result;
        }
      });
    } on FormatException catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'OCR gagal membaca gambar. '
            'Silakan coba kembali.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isRecognizing = false;
        });
      } else {
        // Do not delete the temporary image
        // while ML Kit is still processing it.

        await _deleteTemporaryImage(processedImage);
      }
    }
  }

  // ============================================================
  // IMAGE CACHE DIAGNOSTICS
  // ============================================================

  void _logImageCache(String stage) {
    final cache = PaintingBinding.instance.imageCache;

    final cacheSizeMb = cache.currentSizeBytes / (1024 * 1024);

    final maxSizeMb = cache.maximumSizeBytes / (1024 * 1024);

    debugPrint('========== IMAGE CACHE ==========');
    debugPrint('Stage          : $stage');
    debugPrint('Cached Images  : ${cache.currentSize}');
    debugPrint('Cache Size     : ${cacheSizeMb.toStringAsFixed(2)} MiB');
    debugPrint('Maximum Size   : ${maxSizeMb.toStringAsFixed(2)} MiB');
    debugPrint('Live Images    : ${cache.liveImageCount}');
    debugPrint('Pending Images : ${cache.pendingImageCount}');
    debugPrint('=================================');
  }

  // ============================================================
  // CLEAR IMAGE
  // ============================================================

  // ============================================================
  // CLEAR IMAGE
  // ============================================================

  Future<void> _clearImage() async {
    if (_isBusy) return;

    _logImageCache('BEFORE CLEAR');

    final previousImage = _processedImage;

    setState(() {
      _selectedImage = null;

      _processedImage = null;

      _originalOcrResult = null;

      _processedOcrResult = null;

      _showProcessedImage = false;

      _errorMessage = null;
    });

    await _deleteTemporaryImage(previousImage);

    // Menunggu UI selesai melakukan rebuild.
    await WidgetsBinding.instance.endOfFrame;

    if (!mounted) return;

    _logImageCache('AFTER CLEAR');
  }

  // ============================================================
  // IMAGE PREVIEW
  // ============================================================

  Widget _buildImagePreview() {
    final imagePath = _previewImagePath;

    if (imagePath == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey),

            SizedBox(height: 16),

            Text(
              'Belum ada struk',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),

            SizedBox(height: 8),

            Text(
              'Ambil foto atau pilih '
              'e-struk dari galeri.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return InteractiveViewer(
      key: ValueKey(imagePath),

      minScale: 1,

      maxScale: 4,

      child: Center(
        child: Image.file(
          File(imagePath),

          fit: BoxFit.contain,

          cacheHeight: 1800,

          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Text(
                'Gambar tidak dapat ditampilkan. '
                'Silakan pilih gambar lain.',
                textAlign: TextAlign.center,
              ),
            );
          },
        ),
      ),
    );
  }

  // ============================================================
  // ORIGINAL / PROCESSED PREVIEW SELECTOR
  // ============================================================

  Widget _buildPreviewSelector() {
    return Wrap(
      alignment: WrapAlignment.center,

      spacing: 12,

      children: [
        ChoiceChip(
          label: const Text('Original'),

          selected: !_showProcessedImage,

          onSelected: _isBusy
              ? null
              : (_) {
                  setState(() {
                    _showProcessedImage = false;
                    _errorMessage = null;
                  });
                },
        ),

        ChoiceChip(
          label: const Text('Processed'),

          selected: _showProcessedImage,

          onSelected: _isBusy
              ? null
              : (_) {
                  setState(() {
                    _showProcessedImage = true;
                    _errorMessage = null;
                  });
                },
        ),
      ],
    );
  }

  // ============================================================
  // METRIC ROW
  // ============================================================

  Widget _buildMetricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),

      child: Row(
        children: [
          Expanded(child: Text(label)),

          const SizedBox(width: 12),

          Flexible(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PREPROCESSING METRICS
  // ============================================================

  Widget _buildProcessingMetrics() {
    final result = _processedImage;

    if (result == null) {
      return const SizedBox.shrink();
    }

    final reduction = result.sizeReductionPercentage;

    final sizeChange = reduction >= 0
        ? '${reduction.toStringAsFixed(2)}% '
              'lebih kecil'
        : '${reduction.abs().toStringAsFixed(2)}% '
              'lebih besar';

    return Card(
      margin: EdgeInsets.zero,

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Hasil Preprocessing',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            const SizedBox(height: 12),

            _buildMetricRow(
              'Resolusi awal',
              '${result.originalWidth} × '
                  '${result.originalHeight} px',
            ),

            _buildMetricRow(
              'Resolusi hasil',
              '${result.processedWidth} × '
                  '${result.processedHeight} px',
            ),

            const Divider(),

            _buildMetricRow(
              'Ukuran awal',
              '${result.originalSizeMb.toStringAsFixed(2)} MB',
            ),

            _buildMetricRow(
              'Ukuran hasil',
              '${result.processedSizeMb.toStringAsFixed(2)} MB',
            ),

            _buildMetricRow('Perubahan ukuran', sizeChange),

            const Divider(),

            _buildMetricRow('Waktu proses', '${result.processingTimeMs} ms'),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // OCR RESULT COMPARISON
  // ============================================================

  Widget _buildOcrComparison() {
    final original = _originalOcrResult;

    final processed = _processedOcrResult;

    if (original == null || processed == null) {
      return const SizedBox.shrink();
    }

    Widget comparisonRow(
      String label,
      String originalValue,
      String processedValue,
    ) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),

        child: Row(
          children: [
            Expanded(flex: 2, child: Text(label)),

            Expanded(child: Text(originalValue, textAlign: TextAlign.center)),

            Expanded(child: Text(processedValue, textAlign: TextAlign.center)),
          ],
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Perbandingan OCR',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            const SizedBox(height: 12),

            comparisonRow('Parameter', 'Original', 'Processed'),

            const Divider(),

            comparisonRow(
              'Waktu OCR',
              '${original.processingTimeMs} ms',
              '${processed.processingTimeMs} ms',
            ),

            comparisonRow(
              'Blocks',
              '${original.blockCount}',
              '${processed.blockCount}',
            ),

            comparisonRow(
              'Lines',
              '${original.lineCount}',
              '${processed.lineCount}',
            ),

            comparisonRow(
              'Elements',
              '${original.elementCount}',
              '${processed.elementCount}',
            ),

            comparisonRow(
              'Panjang teks',
              '${original.characterCount}',
              '${processed.characterCount}',
            ),

            const Divider(),

            Text(
              original.text == processed.text
                  ? 'Hasil teks identik.'
                  : 'Hasil teks berbeda. '
                        'Bandingkan dengan struk sumber.',
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // LOADING INDICATOR
  // ============================================================

  Widget _buildLoadingIndicator() {
    return Column(
      children: [
        const LinearProgressIndicator(),

        const SizedBox(height: 8),

        Text(_loadingMessage, textAlign: TextAlign.center),
      ],
    );
  }

  // ============================================================
  // RESOURCE CLEANUP
  // ============================================================

  @override
  void dispose() {
    // If OCR is still running, cleanup will be
    // handled by _recognizeSelectedImage().

    if (!_isRecognizing) {
      unawaited(_deleteTemporaryImage(_processedImage));
    }

    super.dispose();
  }

  // ============================================================
  // MAIN UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final activeOcrResult = _activeOcrResult;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Struk'),

        actions: [
          if (_selectedImage != null)
            IconButton(
              tooltip: 'Hapus preview',

              onPressed: _isBusy ? null : _clearImage,

              icon: const Icon(Icons.close),
            ),
        ],
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),

          children: [
            // ==================================================
            // IMAGE PREVIEW
            // ==================================================
            Container(
              height: 300,

              width: double.infinity,

              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLowest,

                borderRadius: BorderRadius.circular(20),

                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),

              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),

                child: _buildImagePreview(),
              ),
            ),

            // ==================================================
            // PREVIEW SELECTOR & PREPROCESSING METRICS
            // ==================================================
            if (_processedImage != null) ...[
              const SizedBox(height: 12),

              _buildPreviewSelector(),

              const SizedBox(height: 16),

              _buildProcessingMetrics(),
            ],

            // ==================================================
            // LOADING INDICATOR
            // ==================================================
            if (_isBusy) ...[
              const SizedBox(height: 16),

              _buildLoadingIndicator(),
            ],

            // ==================================================
            // ERROR MESSAGE
            // ==================================================
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),

              Text(
                _errorMessage!,

                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],

            const SizedBox(height: 20),

            // ==================================================
            // CAMERA BUTTON
            // ==================================================
            FilledButton.icon(
              onPressed: _isBusy ? null : () => _pickImage(ImageSource.camera),

              icon: const Icon(Icons.camera_alt_outlined),

              label: const Text('Ambil Foto'),
            ),

            const SizedBox(height: 12),

            // ==================================================
            // GALLERY BUTTON
            // ==================================================
            OutlinedButton.icon(
              onPressed: _isBusy ? null : () => _pickImage(ImageSource.gallery),

              icon: const Icon(Icons.photo_library_outlined),

              label: const Text('Pilih dari Galeri'),
            ),

            // ==================================================
            // PREPROCESSING BUTTON
            // ==================================================
            if (_selectedImage != null) ...[
              const SizedBox(height: 12),

              FilledButton.icon(
                onPressed: _isBusy || _processedImage != null
                    ? null
                    : _processSelectedImage,

                icon: Icon(
                  _processedImage != null
                      ? Icons.check_circle_outline
                      : Icons.tune,
                ),

                label: Text(
                  _processedImage != null
                      ? 'Gambar Berhasil Diproses'
                      : 'Proses Gambar',
                ),
              ),
            ],

            // ==================================================
            // OCR BUTTON
            // ==================================================
            if (_processedImage != null) ...[
              const SizedBox(height: 12),

              FilledButton.icon(
                onPressed: _isBusy ? null : _recognizeSelectedImage,

                icon: const Icon(Icons.document_scanner_outlined),

                label: Text('Baca OCR $_activeSourceLabel'),
              ),
            ],

            // ==================================================
            // RAW OCR RESULT VIEWER
            // ==================================================
            if (activeOcrResult != null) ...[
              const SizedBox(height: 16),

              OcrResultView(
                key: ValueKey(_activeSourceLabel),

                result: activeOcrResult,

                sourceLabel: _activeSourceLabel,
              ),
            ],

            // ==================================================
            // OCR COMPARISON
            // ==================================================
            if (_originalOcrResult != null && _processedOcrResult != null) ...[
              const SizedBox(height: 16),

              _buildOcrComparison(),
            ],

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
