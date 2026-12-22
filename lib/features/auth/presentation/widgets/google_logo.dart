import 'package:flutter/material.dart';

/// The standard multi-color Google "G" logo, drawn from Google's official
/// brand asset paths (48x48 view box) so no icon font or image asset is
/// needed. Used by the Google sign-in buttons on Sign Up and Sign In.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: const _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  static const _viewBox = 48.0;

  static const _paths = [
    (
      color: Color(0xFF4285F4),
      data:
          'M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z',
    ),
    (
      color: Color(0xFF34A853),
      data:
          'M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z',
    ),
    (
      color: Color(0xFFFBBC05),
      data:
          'M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l2.85-2.22.81-.62z',
    ),
    (
      color: Color(0xFFEA4335),
      data:
          'M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z',
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _viewBox;
    canvas.scale(scale, scale);
    final fill = Paint()..style = PaintingStyle.fill;
    for (final (:color, :data) in _paths) {
      canvas.drawPath(_parsePath(data), fill..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Minimal SVG-path subset (M/L/C/H/V/S, relative m/l/c/h/v/s, Z) — enough
/// for the fixed Google brand paths above. Tracks the last cubic control
/// point for smooth (S/s) curves.
Path _parsePath(String d) {
  final tokens = RegExp(r'[A-Za-z]|-?(?:\d*\.)?\d+')
      .allMatches(d)
      .map((m) => m[0]!)
      .toList();
  final path = Path();
  var i = 0;
  var cmd = '';
  var x = 0.0, y = 0.0;
  // Second control point of the previous curve, for S/s reflection.
  var ctrlX = 0.0, ctrlY = 0.0;

  double number() => double.parse(tokens[i++]);

  void resetCtrl() {
    ctrlX = x;
    ctrlY = y;
  }

  while (i < tokens.length) {
    final token = tokens[i];
    if (token.length == 1 && token.contains(RegExp('[A-Za-z]'))) {
      cmd = token;
      i++;
      if (cmd == 'Z' || cmd == 'z') {
        path.close();
        continue;
      }
      if (cmd == 'M' || cmd == 'm') {
        final px = number(), py = number();
        if (cmd == 'm') {
          x += px;
          y += py;
        } else {
          x = px;
          y = py;
        }
        path.moveTo(x, y);
        resetCtrl();
        // Subsequent coordinate pairs after M are implicit lineto.
        cmd = cmd == 'm' ? 'l' : 'L';
        continue;
      }
      continue;
    }
    switch (cmd) {
      case 'C':
        final x1 = number(), y1 = number(), x2 = number(), y2 = number(),
            px = number(), py = number();
        path.cubicTo(x1, y1, x2, y2, px, py);
        x = px;
        y = py;
        ctrlX = x2;
        ctrlY = y2;
      case 'c':
        final x1 = number(), y1 = number(), x2 = number(), y2 = number(),
            dx = number(), dy = number();
        path.relativeCubicTo(x1, y1, x2, y2, dx, dy);
        ctrlX = x + x2;
        ctrlY = y + y2;
        x += dx;
        y += dy;
      case 'S':
        final x2 = number(), y2 = number(), px = number(), py = number();
        path.cubicTo(2 * x - ctrlX, 2 * y - ctrlY, x2, y2, px, py);
        ctrlX = x2;
        ctrlY = y2;
        x = px;
        y = py;
      case 's':
        final x2 = number(), y2 = number(), dx = number(), dy = number();
        path.cubicTo(2 * x - ctrlX, 2 * y - ctrlY, x + x2, y + y2, x + dx,
            y + dy);
        ctrlX = x + x2;
        ctrlY = y + y2;
        x += dx;
        y += dy;
      case 'L':
        x = number();
        y = number();
        path.lineTo(x, y);
        resetCtrl();
      case 'l':
        final dx = number(), dy = number();
        x += dx;
        y += dy;
        path.relativeLineTo(dx, dy);
        resetCtrl();
      case 'H':
        x = number();
        path.lineTo(x, y);
        resetCtrl();
      case 'h':
        final dx = number();
        x += dx;
        path.relativeLineTo(dx, 0);
        resetCtrl();
      case 'V':
        y = number();
        path.lineTo(x, y);
        resetCtrl();
      case 'v':
        final dy = number();
        y += dy;
        path.relativeLineTo(0, dy);
        resetCtrl();
      default:
        throw FormatException('Unsupported path command: $cmd');
    }
  }
  return path;
}
