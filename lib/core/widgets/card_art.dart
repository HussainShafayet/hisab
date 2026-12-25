import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hishab/core/theme/fonts.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/motion.dart';

/// The drawings that can sit in the corner of a colored card. None of them
/// looks like a chart: beside real figures that would read as data.
enum CardArt {
  coin,
  notes,
  phone,
  bank,
  bankCard,
  wallet,
  target,
  receipt,
  lens,
}

/// [child] with [art] drawn faintly behind it in the bottom (or top) right
/// corner, partly over the edge. It drifts in once when it first shows and is
/// a still, cached picture after that. It takes no taps and is not read out.
/// The parent clips it to the card's corners.
class ArtBackdrop extends StatelessWidget {
  const ArtBackdrop({
    required this.art,
    required this.child,
    this.atTop = false,
    this.sheen = false,
    this.maxSize = 150,
    this.quiet = false,
    super.key,
  });

  final CardArt art;
  final Widget child;

  /// In the top corner instead of the bottom one.
  final bool atTop;

  /// Whether a band of light passes over the card once as it shows.
  final bool sheen;
  final double maxSize;

  /// Only soft shapes, no outlines, for a card with figures over the drawing:
  /// a line behind a figure reads as if it were struck out.
  final bool quiet;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      Positioned.fill(
        child: ExcludeSemantics(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedFraction(
                value: 1,
                duration: Motion.scene,
                builder: (context, t) => CustomPaint(
                  painter: CardArtPainter(
                    art,
                    t,
                    atTop: atTop,
                    sheen: sheen,
                    maxSize: maxSize,
                    quiet: quiet,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      child,
    ],
  );
}

/// Draws a [CardArt] in white. Every drawing is made on a 100 by 100 sheet and
/// scaled to the card.
class CardArtPainter extends CustomPainter {
  const CardArtPainter(
    this.art,
    this.t, {
    this.atTop = false,
    this.sheen = false,
    this.maxSize = 150,
    this.quiet = false,
  });

  final CardArt art;

  /// 0 (nothing) to 1 (in place).
  final double t;
  final bool atTop;
  final bool sheen;
  final double maxSize;
  final bool quiet;

  @override
  void paint(Canvas canvas, Size size) {
    // A slim card has no room: the drawing would only cross its words.
    if (t <= 0 || size.height < 70) return;
    final side = math.min(size.shortestSide * 1.05, maxSize);
    canvas
      ..save()
      ..translate(
        size.width - side * 0.88 + (1 - t) * side * 0.35,
        atTop ? -side * 0.10 : size.height - side * 0.88,
      )
      ..scale(side / 100);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: quiet ? 0 : 0.20 * t);
    final fill = Paint()..color = Colors.white.withValues(alpha: 0.09 * t);
    switch (art) {
      case CardArt.coin:
        _coin(canvas, const Offset(55, 50), 42, line, fill);
      case CardArt.notes:
        _notes(canvas, line, fill);
      case CardArt.phone:
        _phone(canvas, line, fill);
      case CardArt.bank:
        _bank(canvas, line, fill);
      case CardArt.bankCard:
        _bankCard(canvas, line, fill);
      case CardArt.wallet:
        _wallet(canvas, line, fill);
      case CardArt.target:
        _target(canvas, line, fill);
      case CardArt.receipt:
        _receipt(canvas, line, fill);
      case CardArt.lens:
        _lens(canvas, line, fill);
    }
    canvas.restore();
    if (sheen && t < 1) _sheen(canvas, size);
  }

  /// A band of light from the left edge to the right one, gone at both ends.
  void _sheen(Canvas canvas, Size size) {
    final band = size.width * 0.35;
    final x = -band + (size.width + band) * t;
    final light = 0.22 * math.sin(math.pi * t);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..skew(-0.35, 0)
      ..drawRect(
        Rect.fromLTWH(x + size.height * 0.35, 0, band, size.height),
        Paint()
          ..shader =
              LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: light),
                  Colors.white.withValues(alpha: 0),
                ],
              ).createShader(
                Rect.fromLTWH(x + size.height * 0.35, 0, band, size.height),
              ),
      )
      ..restore();
  }

  void _both(Canvas c, RRect r, Paint line, Paint fill) => c
    ..drawRRect(r, fill)
    ..drawRRect(r, line);

  RRect _box(double x, double y, double w, double h, double r) =>
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));

  /// A coin with a milled edge and the taka sign in it.
  void _coin(Canvas c, Offset at, double r, Paint line, Paint fill) {
    c
      ..drawCircle(at, r, fill)
      ..drawCircle(at, r, line)
      ..drawCircle(at, r * 0.78, line);
    for (var i = 0; i < 28; i++) {
      final a = i * math.pi / 14;
      final way = Offset(math.cos(a), math.sin(a));
      c.drawLine(at + way * (r * 0.86), at + way * (r * 0.93), line);
    }
    final sign = TextPainter(
      text: TextSpan(
        text: '৳',
        style: TextStyle(
          fontFamily: appFont,
          fontSize: r * 1.05,
          height: 1,
          fontWeight: FontWeight.w700,
          color: line.color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    sign
      ..paint(c, at - Offset(sign.width / 2, sign.height / 2))
      ..dispose();
  }

  /// Three bank notes, fanned.
  void _notes(Canvas c, Paint line, Paint fill) {
    for (final turn in [-0.42, -0.21, 0.0]) {
      c
        ..save()
        ..translate(92, 92)
        ..rotate(turn)
        ..translate(-92, -92);
      _both(c, _box(4, 46, 86, 44, 5), line, fill);
      c.restore();
    }
    c
      ..drawCircle(const Offset(47, 68), 13, line)
      ..drawCircle(const Offset(17, 68), 2.5, line)
      ..drawCircle(const Offset(77, 68), 2.5, line);
  }

  /// A phone sending money.
  void _phone(Canvas c, Paint line, Paint fill) {
    c
      ..save()
      ..translate(60, 52)
      ..rotate(0.16)
      ..translate(-60, -52);
    _both(c, _box(40, 8, 44, 84, 8), line, fill);
    c
      ..drawLine(const Offset(56, 16), const Offset(68, 16), line)
      ..drawCircle(const Offset(62, 50), 13, fill)
      ..drawCircle(const Offset(62, 50), 13, line)
      ..drawPath(
        Path()
          ..moveTo(56, 50)
          ..lineTo(61, 55)
          ..lineTo(69, 45),
        line,
      )
      ..restore();
    for (final r in [14.0, 24.0, 34.0]) {
      c.drawArc(
        Rect.fromCircle(center: const Offset(38, 42), radius: r),
        math.pi * 0.8,
        math.pi * 0.45,
        false,
        line,
      );
    }
  }

  /// A bank with its columns.
  void _bank(Canvas c, Paint line, Paint fill) {
    final roof = Path()
      ..moveTo(6, 40)
      ..lineTo(50, 12)
      ..lineTo(94, 40)
      ..close();
    c
      ..drawPath(roof, fill)
      ..drawPath(roof, line)
      ..drawCircle(const Offset(50, 30), 5, line);
    for (final x in [16.0, 36.0, 56.0, 76.0]) {
      _both(c, _box(x, 46, 9, 30, 2), line, fill);
    }
    _both(c, _box(8, 80, 84, 9, 2), line, fill);
  }

  /// A card with its chip and the waves of a tap.
  void _bankCard(Canvas c, Paint line, Paint fill) {
    c
      ..save()
      ..translate(50, 55)
      ..rotate(-0.22)
      ..translate(-50, -55);
    _both(c, _box(2, 26, 94, 60, 8), line, fill);
    _both(c, _box(13, 42, 18, 14, 3), line, fill);
    c
      ..drawLine(const Offset(13, 49), const Offset(31, 49), line)
      ..drawCircle(const Offset(72, 70), 9, line)
      ..drawCircle(const Offset(82, 70), 9, line);
    for (final r in [6.0, 12.0, 18.0]) {
      c.drawArc(
        Rect.fromCircle(center: const Offset(36, 49), radius: r),
        -0.7,
        1.4,
        false,
        line,
      );
    }
    c.restore();
  }

  /// An open wallet with a note sticking out.
  void _wallet(Canvas c, Paint line, Paint fill) {
    c
      ..save()
      ..translate(30, 30)
      ..rotate(-0.14)
      ..translate(-30, -30);
    _both(c, _box(18, 14, 58, 30, 4), line, fill);
    c.restore();
    _both(c, _box(8, 32, 82, 56, 10), line, fill);
    _both(c, _box(62, 50, 34, 20, 10), line, fill);
    c.drawCircle(const Offset(74, 60), 3, line);
  }

  /// A target with an arrow in it.
  void _target(Canvas c, Paint line, Paint fill) {
    const at = Offset(48, 54);
    for (final r in [40.0, 26.0, 12.0]) {
      c
        ..drawCircle(at, r, fill)
        ..drawCircle(at, r, line);
    }
    c
      ..drawLine(at, const Offset(88, 14), line)
      ..drawLine(const Offset(80, 22), const Offset(80, 10), line)
      ..drawLine(const Offset(80, 22), const Offset(92, 22), line);
  }

  /// A till receipt with its torn edge. No printed lines on it: behind a figure
  /// they look like the figure is struck out.
  void _receipt(Canvas c, Paint line, Paint fill) {
    final paper = Path()
      ..moveTo(22, 8)
      ..lineTo(82, 8)
      ..lineTo(82, 88);
    for (var i = 1; i <= 6; i++) {
      paper.lineTo(82 - i * 10, i.isOdd ? 80 : 88);
    }
    paper.close();
    c
      ..drawPath(paper, fill)
      ..drawPath(paper, line);
  }

  /// A magnifying glass over a coin.
  void _lens(Canvas c, Paint line, Paint fill) {
    _coin(c, const Offset(44, 42), 24, line, fill);
    c
      ..drawCircle(const Offset(44, 42), 36, line)
      ..drawLine(const Offset(70, 68), const Offset(94, 92), line)
      ..drawLine(const Offset(74, 64), const Offset(98, 88), line);
  }

  @override
  bool shouldRepaint(CardArtPainter old) =>
      old.art != art ||
      old.t != t ||
      old.atTop != atTop ||
      old.sheen != sheen ||
      old.maxSize != maxSize ||
      old.quiet != quiet;
}
