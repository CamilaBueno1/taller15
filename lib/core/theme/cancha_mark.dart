import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// The open outline forms a C around a penalty area and the center spot.
class CanchaMark extends StatelessWidget {
  const CanchaMark({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: CustomPaint(size: Size.square(32), painter: _CanchaPainter()),
  );
}

class _CanchaPainter extends CustomPainter {
  const _CanchaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 72, size.height / 72);
    canvas.translate(-18, -18);
    final lines = Path()
      ..moveTo(74, 29)
      ..lineTo(43, 29)
      ..cubicTo(33, 29, 27, 35, 27, 45)
      ..lineTo(27, 63)
      ..cubicTo(27, 73, 33, 79, 43, 79)
      ..lineTo(74, 79)
      ..moveTo(81, 41)
      ..lineTo(66, 41)
      ..lineTo(66, 67)
      ..lineTo(81, 67);
    canvas.drawPath(
      lines,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(const Offset(54, 54), 4, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(_CanchaPainter oldDelegate) => false;
}
