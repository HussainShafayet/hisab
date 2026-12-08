import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The longest side of a photo kept as a category icon, in pixels.
const iconPhotoSide = 128;

/// The biggest photo file read, in bytes: a bigger one is refused before it
/// is read, so the phone never has to hold a huge file.
const iconPhotoMaxBytes = 10 * 1024 * 1024;

/// The kinds of file offered when choosing a photo.
const iconPhotoExtensions = [
  'jpg',
  'jpeg',
  'png',
  'webp',
  'gif',
  'bmp',
  'heic',
];

/// Makes a chosen photo small enough to keep as a category icon: a PNG whose
/// longest side is at most [iconPhotoSide]. Null when it is not a picture
/// the phone can read.
Future<Uint8List?> shrinkIconPhoto(Uint8List bytes) async {
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) {
        final scale = iconPhotoSide / math.max(width, height);
        if (scale >= 1) return ui.TargetImageSize(width: width, height: height);
        return ui.TargetImageSize(
          width: math.max(1, (width * scale).round()),
          height: math.max(1, (height * scale).round()),
        );
      },
    );
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    frame.image.dispose();
    codec.dispose();
    return data?.buffer.asUint8List();
  } on Object {
    return null;
  }
}

/// [shrinkIconPhoto], given to the app so tests can use a quick stand-in.
final iconPhotoShrinkerProvider =
    Provider<Future<Uint8List?> Function(Uint8List)>((ref) => shrinkIconPhoto);
