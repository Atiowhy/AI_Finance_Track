class PreprocessedImage {
  const PreprocessedImage({
    required this.originalPath,
    required this.processedPath,
    required this.originalWidth,
    required this.originalHeight,
    required this.processedWidth,
    required this.processedHeight,
    required this.originalSizeBytes,
    required this.processedSizeBytes,
    required this.processingTimeMs,
  });

  final String originalPath;
  final String processedPath;

  final int originalWidth;
  final int originalHeight;

  final int processedWidth;
  final int processedHeight;

  final int originalSizeBytes;
  final int processedSizeBytes;

  final int processingTimeMs;

  double get originalSizeMb => originalSizeBytes / (1024 * 1024);

  double get processedSizeMb => processedSizeBytes / (1024 * 1024);

  double get sizeReductionPercentage {
    if (originalSizeBytes == 0) {
      return 0;
    }

    return ((1 - processedSizeBytes / originalSizeBytes) * 100);
  }
}
