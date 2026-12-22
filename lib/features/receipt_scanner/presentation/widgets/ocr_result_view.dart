import 'package:flutter/material.dart';

import '../../domain/models/ocr_result.dart';

class OcrResultView extends StatelessWidget {
  const OcrResultView({
    super.key,
    required this.result,
    required this.sourceLabel,
  });

  final OcrResult result;
  final String sourceLabel;

  Widget _buildMetric(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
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

  Widget _buildTextLine(OcrTextNode line) {
    final box = line.boundingBox;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(line.text, style: const TextStyle(fontWeight: FontWeight.w600)),

          const SizedBox(height: 4),

          Text(
            'X: ${box.left.toStringAsFixed(0)} | '
            'Y: ${box.top.toStringAsFixed(0)}',
          ),

          Text(
            'Width: ${box.width.toStringAsFixed(0)} | '
            'Height: ${box.height.toStringAsFixed(0)}',
          ),

          if (line.confidence != null)
            Text(
              'Confidence ML Kit: '
              '${line.confidence!.toStringAsFixed(3)}',
            ),

          const Divider(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Hasil OCR — $sourceLabel',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            const SizedBox(height: 12),

            _buildMetric('Waktu OCR', '${result.processingTimeMs} ms'),

            _buildMetric('Text Blocks', '${result.blockCount}'),

            _buildMetric('Text Lines', '${result.lineCount}'),

            _buildMetric('Text Elements', '${result.elementCount}'),

            _buildMetric('Panjang teks', '${result.characterCount}'),

            const Divider(),

            const SizedBox(height: 8),

            Text(
              'Raw OCR Text',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            const SizedBox(height: 12),

            if (!result.hasText)
              const Text('Tidak ada teks yang terdeteksi.')
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),

                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLowest,

                  borderRadius: BorderRadius.circular(12),
                ),

                child: SelectableText(
                  result.text,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),

            if (result.lines.isNotEmpty) ...[
              const SizedBox(height: 12),

              ExpansionTile(
                tilePadding: EdgeInsets.zero,

                title: const Text('Lihat koordinat teks'),

                children: result.lines.map(_buildTextLine).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
