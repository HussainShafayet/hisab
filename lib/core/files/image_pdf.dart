import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// One page of a PDF as a picture: [rgb] is 3 bytes for each pixel, row by
/// row.
typedef PdfPagePicture = ({int width, int height, Uint8List rgb});

/// The size of A4 in points, which is what a PDF measures in.
const a4Width = 595.0;
const a4Height = 842.0;

/// Drops the alpha of [rgba] (4 bytes a pixel, all of them solid).
Uint8List rgbOf(Uint8List rgba) {
  final rgb = Uint8List(rgba.length ~/ 4 * 3);
  for (var from = 0, to = 0; from < rgba.length; from += 4, to += 3) {
    rgb[to] = rgba[from];
    rgb[to + 1] = rgba[from + 1];
    rgb[to + 2] = rgba[from + 2];
  }
  return rgb;
}

/// Adds pages to a PDF where every page is one picture that fills an A4
/// sheet. The app draws the pages itself, so Bangla letters join as they do on
/// the screen; the usual PDF writers do not shape Bangla.
class ImagePdf {
  final _out = BytesBuilder();

  /// Where each object starts; object 1 is the first.
  final _offsets = <int, int>{};
  final _pages = <int>[];

  /// 1 is the catalog and 2 the list of pages, written last.
  int _next = 3;

  ImagePdf() {
    _text('%PDF-1.4\n');
    // Bytes over 127 tell a mail program that this is not plain text.
    _out.add([0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);
  }

  void _text(String text) => _out.add(latin1.encode(text));

  void _object(int id, String dictionary, [List<int>? stream]) {
    _offsets[id] = _out.length;
    _text('$id 0 obj\n$dictionary\n');
    if (stream != null) {
      _text('stream\n');
      _out.add(stream);
      _text('\nendstream\n');
    }
    _text('endobj\n');
  }

  void addPage(PdfPagePicture picture) {
    final page = _next;
    final content = page + 1;
    final image = page + 2;
    _next += 3;
    _pages.add(page);
    _object(
      page,
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
      '/Resources << /XObject << /P $image 0 R >> >> '
      '/Contents $content 0 R >>',
    );
    final draw = latin1.encode('q 595 0 0 842 0 0 cm /P Do Q');
    _object(content, '<< /Length ${draw.length} >>', draw);
    final packed = zlib.encode(picture.rgb);
    _object(
      image,
      '<< /Type /XObject /Subtype /Image /Width ${picture.width} '
      '/Height ${picture.height} /ColorSpace /DeviceRGB '
      '/BitsPerComponent 8 /Filter /FlateDecode /Length ${packed.length} >>',
      packed,
    );
  }

  /// The finished file. Nothing can be added after this.
  Uint8List finish() {
    _object(1, '<< /Type /Catalog /Pages 2 0 R >>');
    _object(
      2,
      '<< /Type /Pages /Kids [${_pages.map((p) => '$p 0 R').join(' ')}] '
      '/Count ${_pages.length} >>',
    );
    final table = _out.length;
    _text('xref\n0 $_next\n0000000000 65535 f \n');
    for (var id = 1; id < _next; id++) {
      _text('${'${_offsets[id]}'.padLeft(10, '0')} 00000 n \n');
    }
    _text(
      'trailer\n<< /Size $_next /Root 1 0 R >>\nstartxref\n$table\n%%EOF\n',
    );
    return _out.toBytes();
  }
}
