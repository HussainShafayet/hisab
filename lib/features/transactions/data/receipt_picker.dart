import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Takes or chooses the photo of a receipt, already made small.
abstract interface class ReceiptPicker {
  /// A JPEG, or null when nothing was chosen.
  Future<Uint8List?> pick({required bool camera});

  /// The photo of a [pick] that never came back, because Android closed the app
  /// while the camera was open. Null when there is none.
  Future<Uint8List?> lost();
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

  @override
  Future<Uint8List?> lost() async {
    try {
      // The photo can arrive a moment after the app has started.
      for (final wait in const [Duration.zero, Duration(milliseconds: 600)]) {
        await Future<void>.delayed(wait);
        final file = (await ImagePicker().retrieveLostData()).file;
        if (file != null) return await file.readAsBytes();
      }
    } on Object {
      // Only Android can do it; the form comes back without the photo.
    }
    return null;
  }
}

final receiptPickerProvider = Provider<ReceiptPicker>(
  (ref) => const PhoneReceiptPicker(),
);
