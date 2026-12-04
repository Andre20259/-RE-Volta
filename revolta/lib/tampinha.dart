import 'dart:math';

import 'package:flutter/material.dart';

import 'package:revolta/theme.dart';

/// Tampinha's three poses from the mascot sheet.
enum TampinhaMood {
  /// "Olá!": waves, holding a coin (wallet and welcome).
  hello,

  /// "Volta!": cheers with a coin held up (container accepted).
  happy,

  /// "Oops": sad, with a red ✕ (not a Volta container).
  sad,
}

/// Retorna's mascot, a little bottle, drawn in code so it stays sharp at any
/// size. Decorative: the text next to it always says the same thing.
class Tampinha extends StatelessWidget {
  const Tampinha(this.mood, {super.key, this.height = 120});

  final TampinhaMood mood;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: height * _width / _height,
    height: height,
    child: CustomPaint(painter: _TampinhaPainter(mood)),
  );
}

// Drawing units; the painter scales them to the widget's size.
const _width = 160.0;
const _height = 180.0;

const _ink = Color(0xFF1B1B1B);
const _glass = Color(0xFFC3EBDC);
const _water = Color(0xFF7FE0BF);
const _gold = Color(0xFFF2C14E);
const _goldEdge = Color(0xFFD39B2A);
const _blush = Color(0xFFF4A9A0);
const _tear = Color(0xFF9FD3EE);

class _TampinhaPainter extends CustomPainter {
  const _TampinhaPainter(this.mood);

  final TampinhaMood mood;

  static Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  static final _green = Paint()..color = AppColors.green;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _width);

    // Shadow and legs.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(80, 170), width: 84, height: 10),
      Paint()..color = const Color(0x1A000000),
    );
    for (final x in const [66.0, 94.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 4, 148, 8, 18),
          const Radius.circular(3),
        ),
        _green,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 166), width: 18, height: 9),
        _green,
      );
    }

    // Arms start inside the body, so they go before it.
    final (left, right) = switch (mood) {
      TampinhaMood.hello => (
        _arm(
          const Offset(42, 102),
          const Offset(30, 100),
          const Offset(28, 114),
        ),
        _arm(
          const Offset(118, 98),
          const Offset(138, 94),
          const Offset(140, 62),
        ),
      ),
      TampinhaMood.happy => (
        _arm(const Offset(42, 96), const Offset(26, 92), const Offset(22, 62)),
        _arm(
          const Offset(118, 96),
          const Offset(134, 92),
          const Offset(138, 62),
        ),
      ),
      TampinhaMood.sad => (
        _arm(
          const Offset(42, 96),
          const Offset(30, 104),
          const Offset(32, 130),
        ),
        _arm(
          const Offset(118, 96),
          const Offset(130, 104),
          const Offset(128, 130),
        ),
      ),
    };
    for (final (path, hand) in [left, right]) {
      canvas.drawPath(path, _line(AppColors.green, 6));
      canvas.drawCircle(hand, 5.5, _green);
    }

    // The bottle: neck, shoulders, body.
    final body = Path()
      ..moveTo(62, 26)
      ..lineTo(62, 38)
      ..cubicTo(62, 50, 40, 50, 40, 70)
      ..lineTo(40, 138)
      ..quadraticBezierTo(40, 154, 56, 154)
      ..lineTo(104, 154)
      ..quadraticBezierTo(120, 154, 120, 138)
      ..lineTo(120, 70)
      ..cubicTo(120, 50, 98, 50, 98, 38)
      ..lineTo(98, 26)
      ..close();
    canvas.drawPath(body, Paint()..color = _glass);
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(const Rect.fromLTWH(30, 106, 100, 22), _green); // label
    canvas.drawLine(
      const Offset(40, 140),
      const Offset(120, 140),
      _line(_water, 3),
    );
    canvas.restore();
    canvas.drawPath(body, _line(AppColors.green, 4));
    canvas.drawLine(
      const Offset(50, 74),
      const Offset(50, 98),
      _line(Colors.white.withValues(alpha: 0.7), 5),
    );
    _logo(canvas, const Offset(80, 117));

    // Cap with its ridges.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(57, 10, 46, 19),
        const Radius.circular(5),
      ),
      _green,
    );
    for (var x = 66.0; x <= 94; x += 7) {
      canvas.drawLine(
        Offset(x, 14),
        Offset(x, 25),
        _line(Colors.white.withValues(alpha: 0.3), 2),
      );
    }

    _face(canvas);

    switch (mood) {
      case TampinhaMood.hello:
        _coin(canvas, const Offset(22, 120));
      case TampinhaMood.happy:
        _coin(canvas, const Offset(142, 50));
        _sparkle(canvas, const Offset(16, 40), 7);
        _sparkle(canvas, const Offset(148, 104), 5);
      case TampinhaMood.sad:
        const badge = Offset(140, 44);
        final red = _line(AppColors.red, 2.5);
        canvas.drawCircle(badge, 11, Paint()..color = Colors.white);
        canvas.drawCircle(badge, 11, red);
        canvas.drawLine(
          badge + const Offset(-4.5, -4.5),
          badge + const Offset(4.5, 4.5),
          red,
        );
        canvas.drawLine(
          badge + const Offset(4.5, -4.5),
          badge + const Offset(-4.5, 4.5),
          red,
        );
    }
  }

  /// A curved arm from the shoulder, and where its hand goes.
  static (Path, Offset) _arm(Offset from, Offset bend, Offset hand) => (
    Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(bend.dx, bend.dy, hand.dx, hand.dy),
    hand,
  );

  void _face(Canvas canvas) {
    final ink = _line(_ink, 2.6);
    for (final x in const [62.0, 98.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 93), width: 10, height: 5),
        Paint()..color = _blush,
      );
    }
    switch (mood) {
      case TampinhaMood.hello || TampinhaMood.sad:
        for (final x in const [70.0, 90.0]) {
          canvas.drawCircle(Offset(x, 83), 4, Paint()..color = _ink);
          canvas.drawCircle(
            Offset(x - 1.3, 81.6),
            1.4,
            Paint()..color = Colors.white,
          );
        }
      case TampinhaMood.happy:
        // Eyes closed in a smile: ^ ^
        for (final x in const [70.0, 90.0]) {
          canvas.drawArc(
            Rect.fromCenter(center: Offset(x, 85), width: 11, height: 9),
            pi + 0.35,
            pi - 0.7,
            false,
            ink,
          );
        }
    }
    switch (mood) {
      case TampinhaMood.hello:
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(80, 90), width: 15, height: 11),
          0.25,
          pi - 0.5,
          false,
          ink,
        );
      case TampinhaMood.happy:
        final mouth = Rect.fromCenter(
          center: const Offset(80, 91),
          width: 17,
          height: 15,
        );
        canvas.drawArc(mouth, 0, pi, true, Paint()..color = _ink);
        canvas.save();
        canvas.clipPath(Path()..addArc(mouth, 0, pi));
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(80, 98), width: 9, height: 6),
          Paint()..color = _blush,
        );
        canvas.restore();
      case TampinhaMood.sad:
        // Brows raised in the middle, a frown and a tear.
        canvas.drawLine(const Offset(64, 76), const Offset(74, 73), ink);
        canvas.drawLine(const Offset(86, 73), const Offset(96, 76), ink);
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(80, 98), width: 15, height: 11),
          pi + 0.35,
          pi - 0.7,
          false,
          ink,
        );
        canvas.drawPath(
          Path()
            ..moveTo(96, 86)
            ..quadraticBezierTo(98.8, 90.5, 98.8, 91.5)
            ..arcToPoint(
              const Offset(93.2, 91.5),
              radius: const Radius.circular(2.8),
            )
            ..quadraticBezierTo(93.2, 90.5, 96, 86),
          Paint()..color = _tear,
        );
    }
  }

  /// The Volta-style circular arrow on the label.
  static void _logo(Canvas canvas, Offset center) {
    const radius = 6.0;
    const start = -0.9;
    const sweep = 5.2;
    final paint = _line(_water, 2.4);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      sweep,
      false,
      paint,
    );
    const end = start + sweep;
    final tip = center + Offset(cos(end), sin(end)) * radius;
    final ahead = Offset(-sin(end), cos(end));
    final side = Offset(-ahead.dy, ahead.dx);
    canvas.drawLine(tip, tip - ahead * 3 + side * 3, paint);
    canvas.drawLine(tip, tip - ahead * 3 - side * 3, paint);
  }

  /// A 10-cent coin.
  static void _coin(Canvas canvas, Offset center) {
    canvas.drawCircle(center, 11, Paint()..color = _gold);
    canvas.drawCircle(center, 11, _line(_goldEdge, 2));
    canvas.drawCircle(center, 7.5, _line(_goldEdge, 1));
    final label = TextPainter(
      text: const TextSpan(
        text: '10',
        style: TextStyle(
          color: Color(0xFF7A4E0E),
          // Android's default anyway; named so the icon render can load it.
          fontFamily: 'Roboto',
          fontSize: 8,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, center - Offset(label.width / 2, label.height / 2));
    label.dispose();
  }

  /// A four-pointed sparkle.
  static void _sparkle(Canvas canvas, Offset c, double r) {
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r),
      Paint()..color = _gold,
    );
  }

  @override
  bool shouldRepaint(_TampinhaPainter old) => old.mood != mood;
}
