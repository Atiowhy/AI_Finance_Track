import 'package:image_picker/image_picker.dart';

class ReceiptImagePicker {
  final ImagePicker _picker;

  ReceiptImagePicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  Future<XFile?> pickFromCamera() async {
    return _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      requestFullMetadata: false,
    );
  }

  Future<XFile?> pickFromGallery() async {
    return _picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
  }

  Future<XFile?> recoverLostImage() async {
    final response = await _picker.retrieveLostData();

    if (response.isEmpty) {
      return null;
    }

    final exception = response.exception;

    if (exception != null) {
      throw exception;
    }

    final files = response.files;

    if (files != null && files.isNotEmpty) {
      return files.first;
    }

    return null;
  }
}
