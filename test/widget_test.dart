import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import 'package:finance_tracker/features/receipt_scanner/'
    'data/services/receipt_image_picker.dart';

import 'package:finance_tracker/features/receipt_scanner/'
    'presentation/pages/receipt_scanner_page.dart';

class FakeReceiptImagePicker extends ReceiptImagePicker {
  bool cameraCalled = false;
  bool galleryCalled = false;

  @override
  Future<XFile?> recoverLostImage() async {
    return null;
  }

  @override
  Future<XFile?> pickFromCamera() async {
    cameraCalled = true;
    return null;
  }

  @override
  Future<XFile?> pickFromGallery() async {
    galleryCalled = true;
    return null;
  }
}

void main() {
  testWidgets('Receipt scanner menampilkan pilihan kamera dan galeri', (
    tester,
  ) async {
    final imagePicker = FakeReceiptImagePicker();

    await tester.pumpWidget(
      MaterialApp(home: ReceiptScannerPage(imagePicker: imagePicker)),
    );

    await tester.pumpAndSettle();

    expect(find.text('Scan Struk'), findsOneWidget);
    expect(find.text('Belum ada struk'), findsOneWidget);
    expect(find.text('Ambil Foto'), findsOneWidget);
    expect(find.text('Pilih dari Galeri'), findsOneWidget);
  });

  testWidgets('Pembatalan kamera tidak menyebabkan error', (tester) async {
    final imagePicker = FakeReceiptImagePicker();

    await tester.pumpWidget(
      MaterialApp(home: ReceiptScannerPage(imagePicker: imagePicker)),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Ambil Foto'));
    await tester.pumpAndSettle();

    expect(imagePicker.cameraCalled, isTrue);
    expect(find.text('Belum ada struk'), findsOneWidget);
  });

  testWidgets('Pembatalan galeri tidak menyebabkan error', (tester) async {
    final imagePicker = FakeReceiptImagePicker();

    await tester.pumpWidget(
      MaterialApp(home: ReceiptScannerPage(imagePicker: imagePicker)),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Pilih dari Galeri'));
    await tester.pumpAndSettle();

    expect(imagePicker.galleryCalled, isTrue);
    expect(find.text('Belum ada struk'), findsOneWidget);
  });
}
