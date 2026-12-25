import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:hishab/core/files/image_pdf.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/fonts.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/percent.dart';
import 'package:hishab/features/reports/domain/category_total.dart';
import 'package:hishab/features/reports/domain/report_data.dart';
import 'package:intl/intl.dart';

const _margin = 40.0;
const _bottom = a4Height - 48;

const _ink = Palette.printInk;
const _soft = Palette.printSoft;
const _line = Palette.printLine;

/// Pixels for each point: about 180 a inch, sharp on paper and small to send.
const _scale = 2.5;

/// Draws [data] as a report of A4 pages and returns the PDF. [period] names
/// the time it is about. With [withIncome] false the income, what was kept and
/// everything else that gives the income away is left out.
Future<Uint8List> buildReportPdf(
  ReportData data, {
  required String period,
  required DateTime madeAt,
  bool withIncome = true,
}) async {
  final pages = _Pages();
  final colors = FinanceColors.light;

  pages
    ..text(tr('Taka Gelo Koi'), size: 12, color: Palette.teal, bold: true)
    ..text(tr('Report for {period}', {'period': period}), size: 22, bold: true)
    ..text(
      tr('Made on {date}', {'date': DateFormat('d MMM yyyy').format(madeAt)}),
      size: 10,
      color: _soft,
    )
    ..gap(14);

  final totals = data.totals;
  final kept = totals.income - totals.expense;
  pages.figures([
    if (withIncome) (tr('Income'), formatPoisha(totals.income), colors.income),
    (tr('Expense'), formatPoisha(totals.expense), colors.expense),
    if (withIncome)
      (
        kept < 0 ? tr('Overspent') : tr('Kept'),
        formatPoisha(kept.abs()),
        kept < 0 ? colors.expense : _ink,
      ),
  ]);

  void categories(String title, List<CategoryTotal> list) {
    final shown = [
      for (final c in list)
        if (c.total > 0) c,
    ];
    if (shown.isEmpty) return;
    final shares = percentShares([for (final c in shown) c.total]);
    pages.heading(title);
    for (final (index, c) in shown.indexed) {
      pages.bar(
        c.label,
        formatPoisha(c.total),
        shares[index],
        c.total / shown.first.total,
        Color(c.color),
      );
    }
  }

  categories(tr('Spending by category'), data.categories);
  if (withIncome) categories(tr('Income by category'), data.incomeCategories);

  final accounts = [
    for (final a in data.accounts)
      if (a.expense > 0 || (withIncome && a.income > 0)) a,
  ];
  if (accounts.isNotEmpty) {
    pages
      ..heading(tr('By account'))
      ..row(['', if (withIncome) tr('Income'), tr('Expense')], color: _soft);
    for (final a in accounts) {
      pages.row([
        a.name,
        if (withIncome) formatPoisha(a.income),
        formatPoisha(a.expense),
      ]);
    }
  }

  if (data.topExpenses.isNotEmpty) {
    pages.heading(tr('Top expenses'));
    for (final item in data.topExpenses) {
      pages.row([
        [
          DateFormat('d MMM').format(item.date),
          item.categoryLabel ?? tr('No category'),
          if (item.note.isNotEmpty) item.noteLabel,
        ].join(' · '),
        formatPoisha(item.amount),
      ]);
    }
  }

  if (totals.income == 0 && totals.expense == 0) {
    pages
      ..gap(16)
      ..text(tr('Nothing recorded in this period.'), size: 12);
  }
  pages
    ..gap(16)
    ..text(
      tr('Transfers and balance corrections are not counted.'),
      size: 9,
      color: _soft,
    );
  return pages.finish();
}

/// Draws from the top down and starts a new page when one is full.
class _Pages {
  _Pages() {
    _open();
  }

  final _drawn = <ui.Picture>[];
  late ui.PictureRecorder _recorder;
  late Canvas _canvas;
  double _y = _margin;

  static const _width = a4Width - 2 * _margin;

  void _open() {
    _recorder = ui.PictureRecorder();
    _canvas = Canvas(_recorder)..scale(_scale);
    _canvas.drawRect(
      const Rect.fromLTWH(0, 0, a4Width, a4Height),
      Paint()..color = Colors.white,
    );
    _y = _margin;
  }

  void _close() {
    final number = _painter(
      localizeDigits('${_drawn.length + 1}'),
      size: 9,
      color: _soft,
    );
    number.paint(
      _canvas,
      Offset(a4Width - _margin - number.width, a4Height - 32),
    );
    number.dispose();
    _drawn.add(_recorder.endRecording());
  }

  /// Starts a new page unless [height] still fits on this one.
  void _need(double height) {
    if (_y + height <= _bottom) return;
    _close();
    _open();
  }

  void gap(double height) => _y += height;

  TextPainter _painter(
    String text, {
    double size = 11,
    Color color = _ink,
    bool bold = false,
    double maxWidth = _width,
    int maxLines = 1,
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: appFont,
        fontSize: size,
        color: color,
        fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        fontFeatures: const [ui.FontFeature.tabularFigures()],
      ),
    ),
    textDirection: ui.TextDirection.ltr,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);

  /// Paints and lets go of [painter].
  void _put(TextPainter painter, double x, double y) {
    painter
      ..paint(_canvas, Offset(x, y))
      ..dispose();
  }

  void text(
    String text, {
    double size = 11,
    Color color = _ink,
    bool bold = false,
  }) {
    final p = _painter(text, size: size, color: color, bold: bold, maxLines: 3);
    final height = p.height;
    _need(height);
    _put(p, _margin, _y);
    _y += height + 2;
  }

  /// A heading that is never left alone at the foot of a page.
  void heading(String title) {
    _need(70);
    _y += 18;
    text(title, size: 14, bold: true);
    _y += 4;
  }

  /// The big figures, side by side in boxes.
  void figures(List<(String, String, Color)> boxes) {
    const height = 58.0;
    const space = 10.0;
    _need(height);
    final width = (_width - space * (boxes.length - 1)) / boxes.length;
    for (final (index, (label, amount, color)) in boxes.indexed) {
      final left = _margin + index * (width + space);
      _canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, _y, width, height),
          Corners.tinyRadius,
        ),
        Paint()
          ..color = _line
          ..style = PaintingStyle.stroke,
      );
      _put(
        _painter(label, size: 10, color: _soft, maxWidth: width - 20),
        left + 10,
        _y + 8,
      );
      // A long amount gets smaller letters, so it is never cut.
      var size = 17.0;
      var figure = _painter(amount, size: size, bold: true, color: color);
      while (figure.width > width - 20 && size > 7) {
        figure.dispose();
        size -= 1;
        figure = _painter(amount, size: size, bold: true, color: color);
      }
      _put(figure, left + 10, _y + 26);
    }
    _y += height;
  }

  /// A name, its bar, its share and its amount.
  void bar(
    String name,
    String amount,
    String share,
    double fraction,
    Color color,
  ) {
    const height = 30.0;
    _need(height);
    final right = _painter('$share   $amount', bold: true);
    _put(_painter(name, maxWidth: _width - right.width - 12), _margin, _y);
    _put(right, _margin + _width - right.width, _y);
    final track = Rect.fromLTWH(_margin, _y + 18, _width, 5);
    const round = Corners.tinyRadius;
    _canvas
      ..drawRRect(RRect.fromRectAndRadius(track, round), Paint()..color = _line)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            _margin,
            _y + 18,
            (_width * fraction).clamp(3, _width),
            5,
          ),
          round,
        ),
        Paint()..color = color,
      );
    _y += height;
  }

  /// A line of a table: the first cell on the left, the others on the right.
  void row(List<String> cells, {Color color = _ink}) {
    const height = 22.0;
    const column = 110.0;
    _need(height);
    final first = _width - column * (cells.length - 1);
    if (cells.first.isNotEmpty) {
      _put(
        _painter(cells.first, color: color, maxWidth: first - 8),
        _margin,
        _y + 2,
      );
    }
    for (final (index, cell) in cells.skip(1).indexed) {
      final p = _painter(cell, color: color, maxWidth: column);
      _put(p, _margin + first + column * (index + 1) - p.width, _y + 2);
    }
    _y += height;
    _canvas.drawLine(
      Offset(_margin, _y - 2),
      Offset(_margin + _width, _y - 2),
      Paint()
        ..color = _line
        ..strokeWidth = 0.5,
    );
  }

  Future<Uint8List> finish() async {
    _close();
    final pdf = ImagePdf();
    final width = (a4Width * _scale).round();
    final height = (a4Height * _scale).round();
    for (final picture in _drawn) {
      final image = await picture.toImage(width, height);
      final bytes = await image.toByteData();
      pdf.addPage((
        width: width,
        height: height,
        rgb: rgbOf(bytes!.buffer.asUint8List()),
      ));
      image.dispose();
      picture.dispose();
    }
    return pdf.finish();
  }
}
