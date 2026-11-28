import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/models/learning_models.dart';

/// Dessins vectoriels locaux des silhouettes usuelles de signalisation.
/// Ils restent nets sur toutes les tailles et fonctionnent hors connexion.
class RoadSignArtwork extends StatelessWidget {
  const RoadSignArtwork({
    super.key,
    required this.kind,
    this.size = 72,
    this.semanticLabel,
    this.imageBytes,
  });

  final RoadSignKind kind;
  final double size;
  final String? semanticLabel;
  final Uint8List? imageBytes;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: semanticLabel ?? _defaultLabel(kind),
    child: SizedBox.square(
      dimension: size,
      child: imageBytes == null
          ? CustomPaint(painter: _RoadSignPainter(kind))
          : Image.memory(imageBytes!, fit: BoxFit.contain),
    ),
  );

  String _defaultLabel(RoadSignKind kind) => switch (kind) {
    RoadSignKind.dangerCurve => 'Panneau triangulaire de danger, virage',
    RoadSignKind.slipperyRoad =>
      'Panneau triangulaire de danger, chaussée glissante',
    RoadSignKind.noEntry => 'Panneau rond rouge, sens interdit',
    RoadSignKind.speedLimit => 'Panneau rond de limitation de vitesse',
    RoadSignKind.straightAhead =>
      'Panneau bleu, direction tout droit obligatoire',
    RoadSignKind.cycleTrack => 'Panneau bleu, piste cyclable',
    RoadSignKind.parking => 'Panneau bleu de stationnement',
    RoadSignKind.pedestrianCrossing => 'Panneau de danger, passage piéton',
    RoadSignKind.stop => 'Panneau STOP rouge octogonal',
    RoadSignKind.yield => 'Panneau triangulaire de cédez-le-passage',
  };
}

class _RoadSignPainter extends CustomPainter {
  const _RoadSignPainter(this.kind);
  final RoadSignKind kind;

  static const _red = Color(0xFFD9232E);
  static const _blue = Color(0xFF1769AA);
  static const _ink = Color(0xFF171A18);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 100;
    canvas.save();
    canvas.translate(
      (size.width - 100 * scale) / 2,
      (size.height - 100 * scale) / 2,
    );
    canvas.scale(scale);
    switch (kind) {
      case RoadSignKind.dangerCurve:
        _triangle(canvas);
        _curveArrow(canvas);
        break;
      case RoadSignKind.slipperyRoad:
        _triangle(canvas);
        _slipperyCar(canvas);
        break;
      case RoadSignKind.noEntry:
        _noEntry(canvas);
        break;
      case RoadSignKind.speedLimit:
        _speedLimit(canvas);
        break;
      case RoadSignKind.straightAhead:
        _blueCircle(canvas);
        _straightArrow(canvas);
        break;
      case RoadSignKind.cycleTrack:
        _blueCircle(canvas);
        _bicycle(canvas);
        break;
      case RoadSignKind.parking:
        _parking(canvas);
        break;
      case RoadSignKind.pedestrianCrossing:
        _triangle(canvas);
        _pedestrian(canvas);
        break;
      case RoadSignKind.stop:
        _stop(canvas);
        break;
      case RoadSignKind.yield:
        _yield(canvas);
        break;
    }
    canvas.restore();
  }

  void _triangle(Canvas canvas) {
    final outer = Path()
      ..moveTo(50, 5)
      ..lineTo(96, 89)
      ..lineTo(4, 89)
      ..close();
    _raised(canvas, outer, _red);
    final inner = Path()
      ..moveTo(50, 14)
      ..lineTo(87, 82)
      ..lineTo(13, 82)
      ..close();
    canvas.drawPath(
      inner,
      Paint()
        ..color = const Color(0xFFFFFEFA)
        ..isAntiAlias = true,
    );
  }

  void _yield(Canvas canvas) {
    final outer = Path()
      ..moveTo(5, 12)
      ..lineTo(95, 12)
      ..lineTo(50, 94)
      ..close();
    _raised(canvas, outer, _red);
    final inner = Path()
      ..moveTo(14, 19)
      ..lineTo(86, 19)
      ..lineTo(50, 84)
      ..close();
    canvas.drawPath(
      inner,
      Paint()
        ..color = const Color(0xFFFFFEFA)
        ..isAntiAlias = true,
    );
  }

  void _noEntry(Canvas canvas) {
    _circle(canvas, 50, 50, 43, _red, shadow: true);
    _circle(canvas, 50, 50, 34, const Color(0xFFFFFEFA));
    _circle(canvas, 50, 50, 29, _red);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(17, 43, 83, 57),
        const Radius.circular(3),
      ),
      Paint()
        ..color = Colors.white
        ..isAntiAlias = true,
    );
  }

  void _speedLimit(Canvas canvas) {
    _circle(canvas, 50, 50, 44, _red, shadow: true);
    _circle(canvas, 50, 50, 36, const Color(0xFFFFFEFA));
    _label(canvas, '50', 29, _ink, weight: FontWeight.w900);
  }

  void _blueCircle(Canvas canvas) {
    _circle(canvas, 50, 50, 43, _blue, shadow: true);
    _circle(canvas, 50, 50, 35, _blue);
  }

  void _straightArrow(Canvas canvas) {
    final stem = Paint()
      ..color = Colors.white
      ..isAntiAlias = true
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(50, 75), const Offset(50, 30), stem);
    final head = Path()
      ..moveTo(32, 43)
      ..lineTo(50, 22)
      ..lineTo(68, 43)
      ..close();
    canvas.drawPath(
      head,
      Paint()
        ..color = Colors.white
        ..isAntiAlias = true,
    );
  }

  void _curveArrow(Canvas canvas) {
    final paint = Paint()
      ..color = _ink
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final curve = Path()
      ..moveTo(48, 74)
      ..cubicTo(48, 62, 45, 54, 47, 43)
      ..cubicTo(49, 32, 58, 27, 68, 25);
    canvas.drawPath(curve, paint);
    final head = Path()
      ..moveTo(58, 17)
      ..lineTo(76, 23)
      ..lineTo(62, 37)
      ..close();
    canvas.drawPath(
      head,
      Paint()
        ..color = _ink
        ..isAntiAlias = true,
    );
  }

  void _slipperyCar(Canvas canvas) {
    final carPaint = Paint()
      ..color = _ink
      ..isAntiAlias = true;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(32, 38, 69, 57),
        const Radius.circular(7),
      ),
      carPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(39, 38)
        ..lineTo(45, 29)
        ..lineTo(59, 29)
        ..lineTo(65, 38)
        ..close(),
      carPaint,
    );
    for (final x in [40.0, 61.0]) {
      canvas.drawCircle(Offset(x, 58), 4, carPaint);
    }
    final skid = Paint()
      ..color = _ink
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    for (var index = 0; index < 3; index++) {
      final y = 65.0 + index * 5;
      canvas.drawPath(
        Path()
          ..moveTo(36, y)
          ..quadraticBezierTo(42, y - 5, 48, y)
          ..quadraticBezierTo(54, y + 5, 61, y),
        skid,
      );
    }
  }

  void _bicycle(Canvas canvas) {
    final line = Paint()
      ..color = Colors.white
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawCircle(const Offset(31, 64), 12, line);
    canvas.drawCircle(const Offset(69, 64), 12, line);
    canvas.drawPath(
      Path()
        ..moveTo(31, 64)
        ..lineTo(43, 43)
        ..lineTo(54, 64)
        ..lineTo(31, 64)
        ..moveTo(43, 43)
        ..lineTo(69, 64)
        ..lineTo(58, 64),
      line,
    );
    canvas.drawLine(const Offset(38, 40), const Offset(48, 40), line);
    canvas.drawCircle(
      const Offset(53, 30),
      4,
      Paint()
        ..color = Colors.white
        ..isAntiAlias = true,
    );
    canvas.drawLine(const Offset(52, 35), const Offset(46, 47), line);
    canvas.drawLine(const Offset(46, 47), const Offset(57, 51), line);
    canvas.drawLine(const Offset(57, 51), const Offset(63, 42), line);
  }

  void _pedestrian(Canvas canvas) {
    final line = Paint()
      ..color = _ink
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawCircle(
      const Offset(53, 29),
      5,
      Paint()
        ..color = _ink
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      Path()
        ..moveTo(51, 36)
        ..lineTo(44, 52)
        ..lineTo(55, 58)
        ..lineTo(62, 48)
        ..moveTo(45, 51)
        ..lineTo(36, 60)
        ..moveTo(54, 58)
        ..lineTo(49, 72)
        ..moveTo(55, 58)
        ..lineTo(67, 69)
        ..moveTo(45, 41)
        ..lineTo(35, 48),
      line,
    );
  }

  void _parking(Canvas canvas) {
    final panel = RRect.fromRectAndRadius(
      const Rect.fromLTRB(10, 7, 90, 93),
      const Radius.circular(8),
    );
    _raised(canvas, Path()..addRRect(panel), _blue);
    _label(canvas, 'P', 69, Colors.white, weight: FontWeight.w700);
  }

  void _stop(Canvas canvas) {
    final outer = _octagon(50, 50, 45);
    _raised(canvas, outer, Colors.white);
    final inner = _octagon(50, 50, 40);
    canvas.drawPath(
      inner,
      Paint()
        ..color = _red
        ..isAntiAlias = true,
    );
    _label(canvas, 'STOP', 20, Colors.white, weight: FontWeight.w900);
  }

  Path _octagon(double centerX, double centerY, double radius) {
    final path = Path();
    for (var index = 0; index < 8; index++) {
      final angle = (-22.5 + index * 45) * math.pi / 180;
      final point = Offset(
        centerX + radius * math.cos(angle),
        centerY + radius * math.sin(angle),
      );
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  void _label(
    Canvas canvas,
    String text,
    double fontSize,
    Color color, {
    required FontWeight weight,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: weight,
          fontFamily: 'Roboto',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: 78);
    painter.paint(
      canvas,
      Offset((100 - painter.width) / 2, 50 - painter.height / 2),
    );
  }

  void _circle(
    Canvas canvas,
    double x,
    double y,
    double radius,
    Color color, {
    bool shadow = false,
  }) {
    if (shadow) {
      canvas.drawCircle(
        Offset(x, y + 1),
        radius,
        Paint()
          ..color = const Color(0x22000000)
          ..isAntiAlias = true,
      );
    }
    canvas.drawCircle(
      Offset(x, y),
      radius,
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );
  }

  void _raised(Canvas canvas, Path path, Color color) {
    canvas.drawShadow(path, const Color(0x38000000), 2, false);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _RoadSignPainter oldDelegate) =>
      kind != oldDelegate.kind;
}
