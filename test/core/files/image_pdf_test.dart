import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/files/image_pdf.dart';

void main() {
  test('drops the alpha', () {
    expect(rgbOf(Uint8List.fromList([1, 2, 3, 255, 4, 5, 6, 255])), [
      1,
      2,
      3,
      4,
      5,
      6,
    ]);
  });

  test('the table at the end points at every object', () {
    final pdf = ImagePdf();
    final red = Uint8List.fromList([255, 0, 0, 0, 255, 0]);
    pdf
      ..addPage((width: 2, height: 1, rgb: red))
      ..addPage((width: 1, height: 2, rgb: red));
    final bytes = pdf.finish();
    // One letter for each byte, so places in the text are places in the file.
    final text = latin1.decode(bytes);

    expect(text, startsWith('%PDF-1.4'));
    expect(text, endsWith('%%EOF\n'));
    expect(text, contains('/Count 2'));

    final start = int.parse(
      RegExp(r'startxref\n(\d+)').firstMatch(text)!.group(1)!,
    );
    expect(text.substring(start), startsWith('xref\n0 9\n'));
    final places = RegExp(r'(\d{10}) 00000 n')
        .allMatches(text)
        .map((m) => int.parse(m.group(1)!))
        .toList();
    expect(places, hasLength(8));
    for (final (index, place) in places.indexed) {
      expect(text.substring(place), startsWith('${index + 1} 0 obj'));
    }
  });

  test('the picture is in it, packed', () {
    final red = Uint8List.fromList([255, 0, 0, 0, 255, 0]);
    final bytes = (ImagePdf()..addPage((width: 2, height: 1, rgb: red)))
        .finish();
    final text = latin1.decode(bytes);
    final length = int.parse(
      RegExp(r'/FlateDecode /Length (\d+)').firstMatch(text)!.group(1)!,
    );
    final from =
        text.indexOf('stream\n', text.indexOf('/FlateDecode')) +
        'stream\n'.length;

    expect(zlib.decode(bytes.sublist(from, from + length)), red);
  });
}
