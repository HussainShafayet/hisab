import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Takes or chooses the photo of a receipt, already made small.
abstract interface class ReceiptPicker {
  /// A JPEG, or null when nothing was chosen.
  Future<Uint8List?> pick({required bool camera});
}

/// Uses the phone's own camera app and photo picker, so the app asks for no
/// permission. A receipt is long and narrow; at this size its small print can
/// be read and it takes about 100 to 200 KB.
class PhoneReceiptPicker implements ReceiptPicker {
  const PhoneReceiptPicker();

  @override
  Future<Uint8List?> pick({required bool camera}) async {
    final file = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1800,
      imageQuality: 60,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }
}

final receiptPickerProvider = Provider<ReceiptPicker>(
  (ref) => const PhoneReceiptPicker(),
);
