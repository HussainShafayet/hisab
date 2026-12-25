import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hishab/features/categories/presentation/category_style.dart';

/// A category's icon: the app's own drawing where there is one, else the
/// Material icon of the same key. Colored and sized like an `Icon`.
class CategoryMark extends StatelessWidget {
  const CategoryMark(this.icon, {this.size, super.key});

  /// Icon key, see `categoryIcons`.
  final String icon;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    final draw = categoryDrawings[icon];
    if (draw == null) return Icon(categoryIconFor(icon), size: side);
    return SizedBox.square(
      dimension: side,
      child: CustomPaint(
        painter: _MarkPainter(draw, theme.color ?? Colors.black87),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.draw, this.color);

  final void Function(MarkPen pen) draw;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 24, size.height / 24);
    draw(MarkPen(canvas, color));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.draw != draw || old.color != color;
}

/// Draws on a square of 24 by 24 in two shades of one color: the shape in
/// full, what is behind or inside it softer.
class MarkPen {
  MarkPen(this._canvas, Color color)
    : _full = Paint()..color = color,
      _soft = Paint()..color = color.withValues(alpha: color.a * 0.5),
      _line = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

  final Canvas _canvas;
  final Paint _full;
  final Paint _soft;
  final Paint _line;

  Paint _paint(bool soft) => soft ? _soft : _full;

  void box(
    double left,
    double top,
    double right,
    double bottom, {
    double corner = 1.5,
    bool soft = false,
  }) => _canvas.drawRRect(
    RRect.fromLTRBR(left, top, right, bottom, Radius.circular(corner)),
    _paint(soft),
  );

  void dot(double x, double y, double radius, {bool soft = false}) =>
      _canvas.drawCircle(Offset(x, y), radius, _paint(soft));

  /// A filled shape through [points]: x, y, x, y and so on.
  void shape(List<double> points, {bool soft = false}) => _canvas.drawPath(
    Path()..addPolygon([
      for (var i = 0; i < points.length; i += 2)
        Offset(points[i], points[i + 1]),
    ], true),
    _paint(soft),
  );

  void path(Path path, {bool soft = false}) =>
      _canvas.drawPath(path, _paint(soft));

  void line(Path path) => _canvas.drawPath(path, _line);

  void stroke(double x1, double y1, double x2, double y2) =>
      _canvas.drawLine(Offset(x1, y1), Offset(x2, y2), _line);

  /// The lower half of a round bowl.
  void bowl(double left, double top, double right, double depth) => path(
    Path()..addArc(
      Rect.fromLTRB(left, top - depth, right, top + depth),
      0,
      math.pi,
    ),
  );

  void steam(double x, double top) => line(
    Path()
      ..moveTo(x, top + 4)
      ..quadraticBezierTo(x - 1.6, top + 3, x, top + 2)
      ..quadraticBezierTo(x + 1.6, top + 1, x, top),
  );

  void heart(double x, double y, double size, {bool soft = false}) => path(
    Path()
      ..moveTo(x, y + size)
      ..cubicTo(
        x - size * 1.7,
        y - size * 0.1,
        x - size * 0.9,
        y - size * 1.2,
        x,
        y - size * 0.35,
      )
      ..cubicTo(
        x + size * 0.9,
        y - size * 1.2,
        x + size * 1.7,
        y - size * 0.1,
        x,
        y + size,
      )
      ..close(),
    soft: soft,
  );
}

Path _drop(double x, double top, double bottom, double half) {
  final middle = top + (bottom - top) * 0.62;
  return Path()
    ..moveTo(x, top)
    ..cubicTo(
      x + half * 0.5,
      top + (middle - top) * 0.5,
      x + half,
      middle - 2,
      x + half,
      middle,
    )
    ..cubicTo(x + half, bottom + 0.4, x - half, bottom + 0.4, x - half, middle)
    ..cubicTo(
      x - half,
      middle - 2,
      x - half * 0.5,
      top + (middle - top) * 0.5,
      x,
      top,
    )
    ..close();
}

/// The app's own drawings, by the key of the icon they stand for. The kinds
/// of category most people use have one.
final categoryDrawings = <String, void Function(MarkPen)>{
  // A bowl of rice, steaming.
  'restaurant': (p) => p
    ..path(Path()..addOval(const Rect.fromLTRB(5, 8.5, 19, 17)), soft: true)
    ..bowl(2.5, 13, 21.5, 8)
    ..box(8, 20, 16, 22, corner: 1)
    ..steam(9.5, 2.5)
    ..steam(14.5, 2.5),
  // A shopping basket with greens.
  'local_grocery_store': (p) => p
    ..dot(8, 8, 3.4, soft: true)
    ..dot(13, 6.4, 3.6, soft: true)
    ..dot(17, 8.6, 2.8, soft: true)
    ..box(2, 10, 22, 13, corner: 1.4)
    ..shape([3.6, 13.8, 20.4, 13.8, 18.6, 21.5, 5.4, 21.5]),
  // Cha in a small glass.
  'local_cafe': (p) => p
    ..shape([5.5, 9, 18.5, 9, 16.8, 22, 7.2, 22], soft: true)
    ..shape([6, 12.5, 18, 12.5, 16.8, 22, 7.2, 22])
    ..steam(9.5, 2.5)
    ..steam(14.5, 2.5),
  'directions_bus': (p) => p
    ..path(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRRect(
          RRect.fromLTRBR(3.5, 2.5, 20.5, 19, const Radius.circular(3)),
        )
        ..addRRect(
          RRect.fromLTRBR(5.8, 5.5, 18.2, 12, const Radius.circular(1.2)),
        )
        ..addOval(const Rect.fromLTRB(6, 14, 8.4, 16.4))
        ..addOval(const Rect.fromLTRB(15.6, 14, 18, 16.4)),
    )
    ..dot(7.5, 20, 2)
    ..dot(16.5, 20, 2)
    ..box(1.5, 8, 3, 12, corner: 0.7, soft: true)
    ..box(21, 8, 22.5, 12, corner: 0.7, soft: true),
  // A CNG: the green three-wheeler.
  'local_taxi': (p) => p
    ..path(
      Path()
        ..moveTo(3, 12)
        ..quadraticBezierTo(3.4, 4, 10, 4)
        ..lineTo(15, 4)
        ..quadraticBezierTo(18, 5, 19, 12)
        ..close(),
      soft: true,
    )
    ..path(
      Path()
        ..moveTo(2, 11.5)
        ..lineTo(19, 11.5)
        ..quadraticBezierTo(22.5, 12.5, 22.5, 18)
        ..lineTo(2, 18)
        ..close(),
    )
    ..dot(6.5, 19, 2.6)
    ..dot(18.5, 19, 2.6),
  'receipt_long': (p) => p
    ..path(
      Path()..addPolygon(const [
        Offset(5, 2), Offset(19, 2), Offset(19, 22), Offset(16.7, 20.2),
        Offset(14.3, 22), Offset(12, 20.2), Offset(9.7, 22), //
        Offset(7.3, 20.2), Offset(5, 22),
      ], true),
      soft: true,
    )
    ..stroke(8.5, 7, 15.5, 7)
    ..stroke(8.5, 11, 15.5, 11)
    ..stroke(8.5, 15, 12.5, 15),
  // A light bulb with a spark in it.
  'bolt': (p) => p
    ..dot(12, 9.5, 7.5, soft: true)
    ..shape([13.5, 3.5, 8, 11, 11.4, 11, 10.5, 16, 16, 8.5, 12.6, 8.5])
    ..box(9, 17.8, 15, 19.6, corner: 0.9)
    ..box(10, 20.4, 14, 22, corner: 0.8),
  'water_drop': (p) => p
    ..path(_drop(10, 3, 21.5, 7))
    ..path(_drop(19, 2, 9.5, 2.8), soft: true),
  'local_fire_department': (p) => p
    ..path(_drop(12, 1.5, 22, 7.6), soft: true)
    ..path(_drop(12, 10, 22, 4)),
  // A house with a tin roof.
  'home': (p) => p
    ..box(4.5, 10, 19.5, 21.5, corner: 1.5, soft: true)
    ..shape([12, 2, 23, 11.6, 1, 11.6])
    ..box(10, 14.5, 14, 21.5, corner: 0.8),
  'local_hospital': (p) => p
    ..box(2.5, 6.5, 21.5, 21, corner: 3, soft: true)
    ..line(
      Path()
        ..moveTo(8.5, 6)
        ..lineTo(8.5, 3.4)
        ..lineTo(15.5, 3.4)
        ..lineTo(15.5, 6),
    )
    ..box(10.6, 9, 13.4, 18.4, corner: 0.8)
    ..box(7.3, 12.3, 16.7, 15.1, corner: 0.8),
  // A strip of tablets.
  'medical_services': (p) => p
    ..box(3, 3, 21, 21, corner: 3, soft: true)
    ..dot(8.4, 8.4, 2.5)
    ..dot(15.6, 8.4, 2.5)
    ..dot(8.4, 15.6, 2.5)
    ..dot(15.6, 15.6, 2.5),
  'school': (p) => p
    ..path(
      Path()
        ..moveTo(6, 11)
        ..lineTo(6, 17)
        ..quadraticBezierTo(12, 21.5, 18, 17)
        ..lineTo(18, 11)
        ..close(),
      soft: true,
    )
    ..shape([12, 3.5, 23, 9.2, 12, 15, 1, 9.2])
    ..stroke(21.2, 10.4, 21.2, 16.5),
  // An open book.
  'menu_book': (p) => p
    ..shape([11.3, 6, 11.3, 20.5, 2, 18, 2, 3.5])
    ..shape([12.7, 6, 12.7, 20.5, 22, 18, 22, 3.5], soft: true),
  'shopping_bag': (p) => p
    ..line(
      Path()
        ..moveTo(8, 9.5)
        ..lineTo(8, 6.5)
        ..arcToPoint(const Offset(16, 6.5), radius: const Radius.circular(4))
        ..lineTo(16, 9.5),
    )
    ..shape([4.2, 8, 19.8, 8, 21.2, 22, 2.8, 22], soft: true)
    ..shape([3.4, 15.5, 20.6, 15.5, 21.2, 22, 2.8, 22]),
  // A panjabi.
  'checkroom': (p) => p
    ..shape([
      8,
      3,
      16,
      3,
      22.5,
      7.5,
      20,
      12,
      17,
      10.4,
      17,
      22,
      7,
      22,
      7,
      10.4,
      4,
      12, //
      1.5, 7.5,
    ], soft: true)
    ..shape([9, 3, 15, 3, 12, 6.8])
    ..dot(12, 9.4, 0.9)
    ..dot(12, 12.6, 0.9)
    ..dot(12, 15.8, 0.9),
  'card_giftcard': (p) => p
    ..box(3.5, 11, 20.5, 21.5, corner: 1.5, soft: true)
    ..box(2, 7, 22, 11.5, corner: 1.2)
    ..box(10.7, 7, 13.3, 21.5, corner: 0)
    ..line(
      Path()
        ..moveTo(12, 6.6)
        ..cubicTo(6, 6.4, 6.4, 1.4, 9.4, 2.4)
        ..quadraticBezierTo(11.4, 3.2, 12, 6.6)
        ..cubicTo(18, 6.4, 17.6, 1.4, 14.6, 2.4)
        ..quadraticBezierTo(12.6, 3.2, 12, 6.6),
    ),
  // The moon and a star of Eid.
  'celebration': (p) => p
    ..path(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(const Rect.fromLTRB(2, 3.5, 19, 20.5)),
        Path()..addOval(const Rect.fromLTRB(7.5, 1.8, 22, 16.3)),
      ),
    )
    ..shape([
      16.5, 4.5, 17.7, 7.6, 21, 7.8, 18.4, 9.9, 19.3, 13.1, 16.5, 11.3, //
      13.7, 13.1, 14.6, 9.9, 12, 7.8, 15.3, 7.6,
    ], soft: true),
  // A cinema ticket.
  'movie': (p) => p
    ..path(
      Path.combine(
        PathOperation.difference,
        Path()..addRRect(
          RRect.fromLTRBR(1.5, 5, 22.5, 19, const Radius.circular(2)),
        ),
        Path()
          ..addOval(const Rect.fromLTRB(-0.7, 9.8, 3.7, 14.2))
          ..addOval(const Rect.fromLTRB(20.3, 9.8, 24.7, 14.2)),
      ),
      soft: true,
    )
    ..shape([9.6, 8, 16, 12, 9.6, 16]),
  'groups': (p) => p
    ..dot(6, 8.4, 2.8, soft: true)
    ..dot(18, 8.4, 2.8, soft: true)
    ..box(1.5, 12.5, 10.5, 19, corner: 3.2, soft: true)
    ..box(13.5, 12.5, 22.5, 19, corner: 3.2, soft: true)
    ..dot(12, 7.4, 3.6)
    ..box(6.4, 12.4, 17.6, 21, corner: 4),
  // Two notes.
  'payments': (p) => p
    ..box(5, 4, 22.5, 14, corner: 1.8, soft: true)
    ..path(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRRect(
          RRect.fromLTRBR(1.5, 8.5, 19, 20, const Radius.circular(1.8)),
        )
        ..addOval(const Rect.fromLTRB(7.4, 11.4, 13.1, 17.1)),
    ),
  // A shop with an awning.
  'store': (p) => p
    ..box(3.5, 11, 20.5, 21.5, corner: 1.2, soft: true)
    ..shape([4.5, 3, 19.5, 3, 22.5, 10, 1.5, 10])
    ..dot(5, 10.4, 2.6)
    ..dot(9.7, 10.4, 2.6)
    ..dot(14.3, 10.4, 2.6)
    ..dot(19, 10.4, 2.6)
    ..box(12.5, 15, 17, 21.5, corner: 0.6),
  'work': (p) => p
    ..line(
      Path()
        ..moveTo(8.5, 7)
        ..lineTo(8.5, 4)
        ..lineTo(15.5, 4)
        ..lineTo(15.5, 7),
    )
    ..box(2, 7, 22, 20.5, corner: 2.4, soft: true)
    ..box(2, 7, 22, 13.4, corner: 2.4)
    ..box(10.4, 12, 13.6, 16, corner: 0.8),
  // A hand's gift: a heart held up.
  'volunteer_activism': (p) => p
    ..heart(12, 8, 5.4)
    ..path(
      Path()
        ..moveTo(2, 14.5)
        ..quadraticBezierTo(7, 13, 11, 16.4)
        ..lineTo(13, 16.4)
        ..quadraticBezierTo(17, 13, 22, 14.5)
        ..quadraticBezierTo(18, 22, 12, 22)
        ..quadraticBezierTo(6, 22, 2, 14.5)
        ..close(),
      soft: true,
    ),
};
