import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Vector icon widget faithfully matching `internal/ui/web/js/dom.js` (`I` map)
/// and `internal/ui/web/index.html` window controls.
class ClassicIcon extends StatelessWidget {
  const ClassicIcon(
    this.name, {
    super.key,
    this.size = 16,
    this.color,
    this.strokeWidth = 1.7,
  });

  final String name;
  final double size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? IconTheme.of(context).color ?? const Color(0xFF2A1B16);
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _ClassicIconPainter(
          name: name,
          color: resolved,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _ClassicIconPainter extends CustomPainter {
  const _ClassicIconPainter({
    required this.name,
    required this.color,
    required this.strokeWidth,
  });

  final String name;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final isWinCtrl = name == 'windowMin' ||
        name == 'windowMax' ||
        name == 'windowRestore' ||
        name == 'windowClose';
    final viewBox = isWinCtrl ? 12.0 : 24.0;
    final scale = size.width / viewBox;
    canvas.save();
    canvas.scale(scale, scale);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = isWinCtrl ? 1.35 : strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (name) {
      case 'power':
        canvas.drawLine(const Offset(12, 3.75), const Offset(12, 11.25), stroke);
        // M7.1 6.6a7.25 7.25 0 1 0 9.8 0
        final p = Path()
          ..moveTo(7.1, 6.6)
          ..arcToPoint(
            const Offset(16.9, 6.6),
            radius: const Radius.circular(7.25),
            largeArc: true,
            clockwise: false,
          );
        canvas.drawPath(p, stroke);
      case 'plus':
        canvas.drawLine(const Offset(12, 5.5), const Offset(12, 18.5), stroke);
        canvas.drawLine(const Offset(5.5, 12), const Offset(18.5, 12), stroke);
      case 'minus':
        canvas.drawLine(const Offset(5.5, 12), const Offset(18.5, 12), stroke);
      case 'undo':
        final p = Path()
          ..moveTo(8.5, 5.5)
          ..lineTo(4.75, 9.25)
          ..lineTo(8.5, 13.0)
          ..moveTo(4.75, 9.25)
          ..lineTo(13.75, 9.25)
          ..arcToPoint(
            const Offset(13.75, 19.25),
            radius: const Radius.circular(5),
            clockwise: true,
          )
          ..lineTo(9.5, 19.25);
        canvas.drawPath(p, stroke);
      case 'more':
        canvas.drawCircle(const Offset(5.5, 12), 1.5, fill);
        canvas.drawCircle(const Offset(12, 12), 1.5, fill);
        canvas.drawCircle(const Offset(18.5, 12), 1.5, fill);
      case 'copy':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(8.75, 8.75, 11, 11),
            const Radius.circular(2.5),
          ),
          stroke,
        );
        final p = Path()
          ..moveTo(15.25, 8.75)
          ..lineTo(15.25, 7)
          ..arcToPoint(
            const Offset(13, 4.75),
            radius: const Radius.circular(2.25),
            clockwise: false,
          )
          ..lineTo(7, 4.75)
          ..arcToPoint(
            const Offset(4.75, 7),
            radius: const Radius.circular(2.25),
            clockwise: false,
          )
          ..lineTo(4.75, 13)
          ..arcToPoint(
            const Offset(7, 15.25),
            radius: const Radius.circular(2.25),
            clockwise: false,
          )
          ..lineTo(8.75, 15.25);
        canvas.drawPath(p, stroke);
      case 'x':
        canvas.drawLine(const Offset(6.75, 6.75), const Offset(17.25, 17.25), stroke);
        canvas.drawLine(const Offset(17.25, 6.75), const Offset(6.75, 17.25), stroke);
      case 'folder':
        final p = Path()
          ..moveTo(3.75, 7.5)
          ..arcToPoint(
            const Offset(6, 5.25),
            radius: const Radius.circular(2.25),
            clockwise: true,
          )
          ..lineTo(9.1, 5.25)
          ..cubicTo(9.7, 5.25, 10.27, 5.52, 10.65, 5.98)
          ..lineTo(11.75, 7.25)
          ..lineTo(18, 7.25)
          ..arcToPoint(
            const Offset(20.25, 9.5),
            radius: const Radius.circular(2.25),
            clockwise: true,
          )
          ..lineTo(20.25, 16.75)
          ..arcToPoint(
            const Offset(18, 19),
            radius: const Radius.circular(2.25),
            clockwise: true,
          )
          ..lineTo(6, 19)
          ..arcToPoint(
            const Offset(3.75, 16.75),
            radius: const Radius.circular(2.25),
            clockwise: true,
          )
          ..close();
        canvas.drawPath(p, stroke);
      case 'screen':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3.25, 4.75, 17.5, 11.5),
            const Radius.circular(2.25),
          ),
          stroke,
        );
        canvas.drawLine(const Offset(9, 19.5), const Offset(15, 19.5), stroke);
        canvas.drawLine(const Offset(12, 16.25), const Offset(12, 19.5), stroke);
      case 'shield':
        final p = Path()
          ..moveTo(12, 3.5)
          ..lineTo(18.75, 6.1)
          ..lineTo(18.75, 11.25)
          ..cubicTo(18.75, 15.45, 15.95, 18.8, 12, 20.5)
          ..cubicTo(8.05, 18.8, 5.25, 15.45, 5.25, 11.25)
          ..lineTo(5.25, 6.1)
          ..close();
        canvas.drawPath(p, stroke);
        final check = Path()
          ..moveTo(9.2, 12.1)
          ..lineTo(11.1, 14.0)
          ..lineTo(14.9, 10.1);
        canvas.drawPath(check, stroke);
      case 'puzzle':
        canvas.save();
        canvas.scale(1.2, 1.2);
        final outer = Path()
          ..moveTo(8.76373, 4)
          ..cubicTo(8.88809, 2.87501, 9.84186, 2, 11, 2)
          ..cubicTo(12.1581, 2, 13.1119, 2.87501, 13.2363, 4)
          ..lineTo(15.5, 4)
          ..cubicTo(16.3284, 4, 17, 4.67157, 17, 5.5)
          ..lineTo(17, 8.75)
          ..lineTo(15.25, 8.75)
          ..cubicTo(14.5596, 8.75, 14, 9.30964, 14, 10)
          ..cubicTo(14, 10.6904, 14.5596, 11.25, 15.25, 11.25)
          ..lineTo(17, 11.25)
          ..lineTo(17, 14.5)
          ..cubicTo(17, 15.3284, 16.3284, 16, 15.5, 16)
          ..lineTo(13.2363, 16)
          ..cubicTo(13.1119, 17.125, 12.1581, 18, 11, 18)
          ..cubicTo(9.84186, 18, 8.88809, 17.125, 8.76373, 16)
          ..lineTo(6.5, 16)
          ..cubicTo(5.67157, 16, 5, 15.3284, 5, 14.5)
          ..lineTo(5, 12.2363)
          ..cubicTo(3.87501, 12.1119, 3, 11.1581, 3, 10)
          ..cubicTo(3, 8.84186, 3.87501, 7.88809, 5, 7.76373)
          ..lineTo(5, 5.5)
          ..cubicTo(5, 4.67157, 5.67157, 4, 6.5, 4)
          ..close();
        final inner = Path()
          ..moveTo(11, 3)
          ..cubicTo(10.3096, 3, 9.75, 3.55964, 9.75, 4.25)
          ..lineTo(9.75, 5)
          ..lineTo(6.5, 5)
          ..cubicTo(6.22386, 5, 6, 5.22386, 6, 5.5)
          ..lineTo(6, 8.75)
          ..lineTo(5.25, 8.75)
          ..cubicTo(4.55964, 8.75, 4, 9.30964, 4, 10)
          ..cubicTo(4, 10.6904, 4.55964, 11.25, 5.25, 11.25)
          ..lineTo(6, 11.25)
          ..lineTo(6, 14.5)
          ..cubicTo(6, 14.7761, 6.22386, 15, 6.5, 15)
          ..lineTo(9.75, 15)
          ..lineTo(9.75, 15.75)
          ..cubicTo(9.75, 16.4404, 10.3096, 17, 11, 17)
          ..cubicTo(11.6904, 17, 12.25, 16.4404, 12.25, 15.75)
          ..lineTo(12.25, 15)
          ..lineTo(15.5, 15)
          ..cubicTo(15.7761, 15, 16, 14.7761, 16, 14.5)
          ..lineTo(16, 12.25)
          ..lineTo(15.25, 12.25)
          ..cubicTo(14.0074, 12.25, 13, 11.2426, 13, 10)
          ..cubicTo(13, 8.75736, 14.0074, 7.75, 15.25, 7.75)
          ..lineTo(16, 7.75)
          ..lineTo(16, 5.5)
          ..cubicTo(16, 5.22386, 15.7761, 5, 15.5, 5)
          ..lineTo(12.25, 5)
          ..lineTo(12.25, 4.25)
          ..cubicTo(12.25, 3.55964, 11.6904, 3, 11, 3)
          ..close();
        final combined = Path()
          ..fillType = PathFillType.evenOdd
          ..addPath(outer, Offset.zero)
          ..addPath(inner, Offset.zero);
        canvas.drawPath(combined, fill);
        canvas.restore();
      case 'feedback':
        final p = Path()
          ..moveTo(6, 4.25)
          ..lineTo(18, 4.25)
          ..arcToPoint(const Offset(20.25, 6.5), radius: const Radius.circular(2.25), clockwise: true)
          ..lineTo(20.25, 14)
          ..arcToPoint(const Offset(18, 16.25), radius: const Radius.circular(2.25), clockwise: true)
          ..lineTo(11.5, 16.25)
          ..lineTo(7.5, 20)
          ..lineTo(7.5, 16.25)
          ..lineTo(6, 16.25)
          ..arcToPoint(const Offset(3.75, 14), radius: const Radius.circular(2.25), clockwise: true)
          ..lineTo(3.75, 6.5)
          ..arcToPoint(const Offset(6, 4.25), radius: const Radius.circular(2.25), clockwise: true)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawLine(const Offset(12, 7.6), const Offset(12, 11.1), stroke);
        canvas.drawLine(const Offset(12, 13.35), const Offset(12.01, 13.35), stroke);
      case 'cat':
        final p = Path()
          ..moveTo(5.25, 4.75)
          ..lineTo(8.85, 7.85)
          ..cubicTo(10.75, 7.3, 13.25, 7.3, 15.15, 7.85)
          ..lineTo(18.75, 4.75)
          ..lineTo(18.75, 12.65)
          ..cubicTo(18.75, 16.75, 15.75, 19.55, 12, 19.55)
          ..cubicTo(8.25, 19.55, 5.25, 16.75, 5.25, 12.65)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawLine(const Offset(9.6, 12.4), const Offset(9.6, 14.0), stroke);
        canvas.drawLine(const Offset(14.4, 12.4), const Offset(14.4, 14.0), stroke);
      case 'pulse':
        final p = Path()
          ..moveTo(3.5, 12)
          ..lineTo(7.1, 12)
          ..lineTo(9.5, 6.5)
          ..lineTo(14.5, 17.5)
          ..lineTo(16.9, 12)
          ..lineTo(20.5, 12);
        canvas.drawPath(p, stroke);
      case 'refresh':
        final p = Path()
          ..moveTo(19.25, 12)
          ..arcToPoint(
            const Offset(17.13, 6.87),
            radius: const Radius.circular(7.25),
            largeArc: true,
            clockwise: true,
          );
        canvas.drawPath(p, stroke);
        final arrow = Path()
          ..moveTo(19.25, 4.75)
          ..lineTo(19.25, 8.25)
          ..lineTo(15.75, 8.25);
        canvas.drawPath(arrow, stroke);
      case 'window':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3.75, 4.75, 16.5, 14.5),
            const Radius.circular(2.25),
          ),
          stroke,
        );
        canvas.drawLine(const Offset(3.75, 9), const Offset(20.25, 9), stroke);
      case 'monitorOff':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.75, 4.25, 18.5, 12),
            const Radius.circular(2.25),
          ),
          stroke,
        );
        canvas.drawLine(const Offset(12, 16.25), const Offset(12, 19.5), stroke);
        canvas.drawLine(const Offset(8, 19.75), const Offset(16, 19.75), stroke);
        canvas.drawLine(const Offset(3.5, 3.5), const Offset(20.5, 20.5), stroke);
      case 'eye':
        final p = Path()
          ..moveTo(2.75, 12)
          ..cubicTo(2.75, 12, 6.15, 5.75, 12, 5.75)
          ..cubicTo(17.85, 5.75, 21.25, 12, 21.25, 12)
          ..cubicTo(21.25, 12, 17.85, 18.25, 12, 18.25)
          ..cubicTo(6.15, 18.25, 2.75, 12, 2.75, 12)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawCircle(const Offset(12, 12), 2.75, stroke);
      case 'eyeOff':
        final p1 = Path()
          ..moveTo(9.9, 6)
          ..arcToPoint(const Offset(12, 5.75), radius: const Radius.circular(9.6), clockwise: true)
          ..cubicTo(17.85, 5.75, 21.25, 12, 21.25, 12)
          ..arcToPoint(const Offset(18.9, 15.05), radius: const Radius.circular(15.6), clockwise: true);
        final p2 = Path()
          ..moveTo(6.55, 7.1)
          ..cubicTo(4.1, 8.85, 2.75, 12, 2.75, 12)
          ..cubicTo(2.75, 12, 6.15, 18.25, 12, 18.25)
          ..arcToPoint(const Offset(16.2, 17.15), radius: const Radius.circular(8.6), clockwise: false);
        canvas.drawPath(p1, stroke);
        canvas.drawPath(p2, stroke);
        canvas.drawLine(const Offset(4.25, 4.25), const Offset(19.75, 19.75), stroke);
        final p3 = Path()
          ..moveTo(10.05, 10.1)
          ..arcToPoint(const Offset(13.9, 13.95), radius: const Radius.circular(2.75), clockwise: false);
        canvas.drawPath(p3, stroke);
      case 'download':
        canvas.drawLine(const Offset(12, 4.25), const Offset(12, 14.75), stroke);
        final p = Path()
          ..moveTo(7.75, 10.75)
          ..lineTo(12, 15)
          ..lineTo(16.25, 10.75);
        canvas.drawPath(p, stroke);
        canvas.drawLine(const Offset(5, 19.25), const Offset(19, 19.25), stroke);
      case 'disk':
        canvas.drawOval(const Rect.fromLTRB(5, 4, 19, 9.5), stroke);
        final p = Path()
          ..moveTo(5, 6.75)
          ..lineTo(5, 17.25)
          ..cubicTo(5, 18.77, 8.13, 20, 12, 20)
          ..cubicTo(15.87, 20, 19, 18.77, 19, 17.25)
          ..lineTo(19, 6.75);
        canvas.drawPath(p, stroke);
        final mid = Path()
          ..moveTo(5, 12)
          ..cubicTo(5, 13.52, 8.13, 14.75, 12, 14.75)
          ..cubicTo(15.87, 14.75, 19, 13.52, 19, 12);
        canvas.drawPath(mid, stroke);
      case 'file':
        final p = Path()
          ..moveTo(6.75, 3.75)
          ..lineTo(13.25, 3.75)
          ..lineTo(17.25, 7.75)
          ..lineTo(17.25, 18.25)
          ..arcToPoint(const Offset(15.25, 20.25), radius: const Radius.circular(2), clockwise: true)
          ..lineTo(6.75, 20.25)
          ..arcToPoint(const Offset(4.75, 18.25), radius: const Radius.circular(2), clockwise: true)
          ..lineTo(4.75, 5.75)
          ..arcToPoint(const Offset(6.75, 3.75), radius: const Radius.circular(2), clockwise: true)
          ..close();
        canvas.drawPath(p, stroke);
        final lines = Path()
          ..moveTo(13, 3.75)
          ..lineTo(13, 8)
          ..lineTo(17.25, 8)
          ..moveTo(8.75, 12.25)
          ..lineTo(15.25, 12.25)
          ..moveTo(8.75, 15.75)
          ..lineTo(13.25, 15.75);
        canvas.drawPath(lines, stroke);
      case 'gear':
        // Approximate 6-tooth gear matching dom.js path translated (0, 1.5)
        final p = Path()
          ..moveTo(9.5, 5.5)
          ..lineTo(10.1, 3.5)
          ..lineTo(13.9, 3.5)
          ..lineTo(14.5, 5.5)
          ..lineTo(16.2, 6.5)
          ..lineTo(18.2, 6.0)
          ..lineTo(20.1, 9.2)
          ..lineTo(18.7, 10.8)
          ..lineTo(18.7, 12.8)
          ..lineTo(20.1, 14.4)
          ..lineTo(18.2, 17.6)
          ..lineTo(16.2, 17.1)
          ..lineTo(14.5, 18.1)
          ..lineTo(13.9, 20.1)
          ..lineTo(10.1, 20.1)
          ..lineTo(9.5, 18.1)
          ..lineTo(7.8, 17.1)
          ..lineTo(5.8, 17.6)
          ..lineTo(3.9, 14.4)
          ..lineTo(5.3, 12.8)
          ..lineTo(5.3, 10.8)
          ..lineTo(3.9, 9.2)
          ..lineTo(5.8, 6.0)
          ..lineTo(7.8, 6.5)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawCircle(const Offset(12, 12), 3, stroke);
      case 'trash':
        canvas.drawLine(const Offset(4.75, 7), const Offset(19.25, 7), stroke);
        canvas.drawLine(const Offset(10, 11), const Offset(10, 16.5), stroke);
        canvas.drawLine(const Offset(14, 11), const Offset(14, 16.5), stroke);
        final body = Path()
          ..moveTo(6.5, 7)
          ..lineTo(7.25, 18)
          ..arcToPoint(const Offset(9.25, 19.75), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(14.75, 19.75)
          ..arcToPoint(const Offset(16.75, 18), radius: const Radius.circular(2), clockwise: false)
          ..lineTo(17.5, 7);
        canvas.drawPath(body, stroke);
        final lid = Path()
          ..moveTo(9.25, 7)
          ..lineTo(9.25, 5.75)
          ..arcToPoint(const Offset(10.75, 4.25), radius: const Radius.circular(1.5), clockwise: true)
          ..lineTo(13.25, 4.25)
          ..arcToPoint(const Offset(14.75, 5.75), radius: const Radius.circular(1.5), clockwise: true)
          ..lineTo(14.75, 7);
        canvas.drawPath(lid, stroke);
      case 'bolt':
        final p = Path()
          ..moveTo(13.25, 3.5)
          ..lineTo(5.75, 13.25)
          ..lineTo(11.25, 13.25)
          ..lineTo(10.75, 20.5)
          ..lineTo(18.25, 10.75)
          ..lineTo(12.75, 10.75)
          ..close();
        canvas.drawPath(p, stroke);
      case 'back':
        final p = Path()
          ..moveTo(16.75, 5.5)
          ..lineTo(16.75, 18.5)
          ..lineTo(6.25, 12)
          ..close();
        canvas.drawPath(p, stroke);
      case 'home':
        canvas.drawCircle(const Offset(12, 12), 6.25, stroke);
      case 'recents':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6, 6, 12, 12),
            const Radius.circular(2),
          ),
          stroke,
        );
      case 'alert':
        final p = Path()
          ..moveTo(10.3, 4.9)
          ..arcToPoint(const Offset(13.7, 4.9), radius: const Radius.circular(2), clockwise: true)
          ..lineTo(20.7, 17)
          ..arcToPoint(const Offset(19, 20), radius: const Radius.circular(2), clockwise: true)
          ..lineTo(5, 20)
          ..arcToPoint(const Offset(3.3, 17), radius: const Radius.circular(2), clockwise: true)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawLine(const Offset(12, 9.75), const Offset(12, 13.75), stroke);
        canvas.drawLine(const Offset(12, 16.75), const Offset(12.01, 16.75), stroke);
      case 'info':
        canvas.drawCircle(const Offset(12, 12), 8.25, stroke);
        canvas.drawLine(const Offset(12, 11), const Offset(12, 16), stroke);
        canvas.drawLine(const Offset(12, 7.9), const Offset(12.01, 7.9), stroke);
      case 'ok':
        canvas.drawCircle(const Offset(12, 12), 8.25, stroke);
        final p = Path()
          ..moveTo(8.6, 12.3)
          ..lineTo(10.9, 14.6)
          ..lineTo(15.4, 9.9);
        canvas.drawPath(p, stroke);
      case 'bad':
        canvas.drawCircle(const Offset(12, 12), 8.25, stroke);
        canvas.drawLine(const Offset(9.3, 9.3), const Offset(14.7, 14.7), stroke);
        canvas.drawLine(const Offset(14.7, 9.3), const Offset(9.3, 14.7), stroke);
      case 'unknown':
        canvas.drawCircle(const Offset(12, 12), 8.25, stroke);
        final p = Path()
          ..moveTo(9.75, 9.6)
          ..arcToPoint(const Offset(14.2, 10.4), radius: const Radius.circular(2.3), clockwise: true)
          ..cubicTo(14.2, 11.95, 12, 12.3, 12, 13.7);
        canvas.drawPath(p, stroke);
        canvas.drawLine(const Offset(12, 16.6), const Offset(12.01, 16.6), stroke);
      case 'chevron':
        final p = Path()
          ..moveTo(8.5, 10)
          ..lineTo(12, 13.5)
          ..lineTo(15.5, 10);
        canvas.drawPath(p, stroke);
      case 'sun':
        canvas.drawCircle(const Offset(12, 12), 3.75, stroke);
        for (final seg in const [
          [Offset(12, 3), Offset(12, 4.75)],
          [Offset(12, 19.25), Offset(12, 21)],
          [Offset(5.64, 5.64), Offset(6.88, 6.88)],
          [Offset(17.12, 17.12), Offset(18.36, 18.36)],
          [Offset(3, 12), Offset(4.75, 12)],
          [Offset(19.25, 12), Offset(21, 12)],
          [Offset(5.64, 18.36), Offset(6.88, 17.12)],
          [Offset(17.12, 6.88), Offset(18.36, 5.64)],
        ]) {
          canvas.drawLine(seg[0], seg[1], stroke);
        }
      case 'moon':
        final p = Path()
          ..moveTo(19.5, 14.6)
          ..arcToPoint(
            const Offset(9.4, 4.5),
            radius: const Radius.circular(7.75),
            clockwise: true,
          )
          ..arcToPoint(
            const Offset(19.5, 14.6),
            radius: const Radius.circular(7.75),
            largeArc: true,
            clockwise: false,
          )
          ..close();
        canvas.drawPath(p, stroke);
      case 'auto':
        canvas.drawCircle(const Offset(12, 12), 8.25, stroke);
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(12, 12), radius: 8.25),
          -math.pi / 2,
          math.pi,
          true,
          fill,
        );
      case 'bulb':
        canvas.drawLine(const Offset(9.5, 17.5), const Offset(14.5, 17.5), stroke);
        canvas.drawLine(const Offset(10.25, 20.25), const Offset(13.75, 20.25), stroke);
        final p = Path()
          ..moveTo(12, 3.75)
          ..arcToPoint(const Offset(8.6, 14.15), radius: const Radius.circular(5.75), clockwise: false)
          ..cubicTo(9.15, 14.55, 9.5, 15.2, 9.5, 15.9)
          ..lineTo(9.5, 16)
          ..lineTo(14.5, 16)
          ..lineTo(14.5, 15.9)
          ..cubicTo(14.5, 15.2, 14.85, 14.55, 15.4, 14.15)
          ..arcToPoint(const Offset(12, 3.75), radius: const Radius.circular(5.75), clockwise: false)
          ..close();
        canvas.drawPath(p, stroke);
      case 'stop':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6.5, 6.5, 11, 11),
            const Radius.circular(2.5),
          ),
          stroke,
        );
      case 'expand':
        final p = Path()
          ..moveTo(14, 4.75)
          ..lineTo(19.25, 4.75)
          ..lineTo(19.25, 10)
          ..moveTo(10, 19.25)
          ..lineTo(4.75, 19.25)
          ..lineTo(4.75, 14)
          ..moveTo(19.25, 4.75)
          ..lineTo(13.25, 10.75)
          ..moveTo(4.75, 19.25)
          ..lineTo(10.75, 13.25);
        canvas.drawPath(p, stroke);
      case 'shrink':
        final p = Path()
          ..moveTo(19.25, 10)
          ..lineTo(14, 10)
          ..lineTo(14, 4.75)
          ..moveTo(4.75, 14)
          ..lineTo(10, 14)
          ..lineTo(10, 19.25)
          ..moveTo(14, 10)
          ..lineTo(19.5, 4.5)
          ..moveTo(10, 14)
          ..lineTo(4.5, 19.5);
        canvas.drawPath(p, stroke);
      case 'camera':
        final p = Path()
          ..moveTo(4, 8.75)
          ..arcToPoint(const Offset(6.25, 6.5), radius: const Radius.circular(2.25), clockwise: true)
          ..lineTo(7.85, 6.5)
          ..lineTo(9.15, 4.5)
          ..lineTo(14.85, 4.5)
          ..lineTo(16.15, 6.5)
          ..lineTo(17.75, 6.5)
          ..arcToPoint(const Offset(20, 8.75), radius: const Radius.circular(2.25), clockwise: true)
          ..lineTo(20, 16.25)
          ..arcToPoint(const Offset(17.75, 18.5), radius: const Radius.circular(2.25), clockwise: true)
          ..lineTo(6.25, 18.5)
          ..arcToPoint(const Offset(4, 16.25), radius: const Radius.circular(2.25), clockwise: true)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawCircle(const Offset(12, 12.4), 3.2, stroke);
      case 'right':
        final p = Path()
          ..moveTo(9.75, 6.5)
          ..lineTo(15.25, 12)
          ..lineTo(9.75, 17.5);
        canvas.drawPath(p, stroke);
      case 'left':
        final p = Path()
          ..moveTo(14.25, 6.5)
          ..lineTo(8.75, 12)
          ..lineTo(14.25, 17.5);
        canvas.drawPath(p, stroke);
      case 'apk':
        final p = Path()
          ..moveTo(12, 3.75)
          ..lineTo(19.25, 7.65)
          ..lineTo(19.25, 16.35)
          ..lineTo(12, 20.25)
          ..lineTo(4.75, 16.35)
          ..lineTo(4.75, 7.65)
          ..close();
        canvas.drawPath(p, stroke);
        final lines = Path()
          ..moveTo(4.9, 7.75)
          ..lineTo(12, 11.6)
          ..lineTo(19.1, 7.75)
          ..moveTo(12, 11.6)
          ..lineTo(12, 20.0);
        canvas.drawPath(lines, stroke);
      case 'import':
        final p = Path()
          ..moveTo(12, 3.75)
          ..lineTo(12, 13.25)
          ..moveTo(8.25, 9.75)
          ..lineTo(12, 13.5)
          ..lineTo(15.75, 9.75)
          ..moveTo(4.75, 13.5)
          ..lineTo(4.75, 17.25)
          ..arcToPoint(const Offset(7.25, 19.75), radius: const Radius.circular(2.5), clockwise: false)
          ..lineTo(16.75, 19.75)
          ..arcToPoint(const Offset(19.25, 17.25), radius: const Radius.circular(2.5), clockwise: false)
          ..lineTo(19.25, 13.5);
        canvas.drawPath(p, stroke);
      case 'keymap':
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(3.75, 8, 7, 7), const Radius.circular(1.8)),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(13.25, 8, 7, 7), const Radius.circular(1.8)),
          stroke,
        );
        canvas.drawLine(const Offset(7.25, 10.25), const Offset(7.25, 12.75), stroke);
        canvas.drawLine(const Offset(6, 11.5), const Offset(8.5, 11.5), stroke);
        canvas.drawLine(const Offset(16.75, 10.4), const Offset(16.75, 12.6), stroke);
      case 'keyboard':
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(3, 6.25, 18, 11.5), const Radius.circular(2.25)),
          stroke,
        );
        for (final pt in const [
          Offset(6.6, 9.75),
          Offset(9.8, 9.75),
          Offset(13, 9.75),
          Offset(16.2, 9.75),
          Offset(6.6, 12.5),
          Offset(17.4, 12.5),
        ]) {
          canvas.drawLine(pt, pt.translate(0.01, 0), stroke);
        }
        canvas.drawLine(const Offset(9.25, 14.75), const Offset(14.75, 14.75), stroke);
      case 'phone':
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(7, 3.25, 10, 17.5), const Radius.circular(2.5)),
          stroke,
        );
        canvas.drawLine(const Offset(10.75, 17.75), const Offset(13.25, 17.75), stroke);
      case 'lock':
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(5.25, 10.5, 13.5, 9), const Radius.circular(2.25)),
          stroke,
        );
        final p = Path()
          ..moveTo(8.25, 10.5)
          ..lineTo(8.25, 8)
          ..arcToPoint(const Offset(15.75, 8), radius: const Radius.circular(3.75), clockwise: true)
          ..lineTo(15.75, 10.5);
        canvas.drawPath(p, stroke);
      case 'swap':
        final p = Path()
          ..moveTo(4.75, 8.75)
          ..lineTo(17.75, 8.75)
          ..moveTo(14.5, 5.25)
          ..lineTo(18, 8.75)
          ..lineTo(14.5, 12.25)
          ..moveTo(19.25, 15.75)
          ..lineTo(6.25, 15.75)
          ..moveTo(9.5, 12.25)
          ..lineTo(6, 15.75)
          ..lineTo(9.5, 19.25);
        canvas.drawPath(p, stroke);
      case 'bag':
        final p = Path()
          ..moveTo(6.25, 8.75)
          ..lineTo(17.75, 8.75)
          ..lineTo(18.65, 17.65)
          ..arcToPoint(const Offset(16.65, 19.85), radius: const Radius.circular(2), clockwise: true)
          ..lineTo(7.35, 19.85)
          ..arcToPoint(const Offset(5.35, 17.65), radius: const Radius.circular(2), clockwise: true)
          ..close();
        canvas.drawPath(p, stroke);
        final handle = Path()
          ..moveTo(9, 8.5)
          ..lineTo(9, 7)
          ..arcToPoint(const Offset(15, 7), radius: const Radius.circular(3), clockwise: true)
          ..lineTo(15, 8.5);
        canvas.drawPath(handle, stroke);
      case 'pin':
        final p = Path()
          ..moveTo(9, 4.75)
          ..lineTo(15, 4.75)
          ..moveTo(10, 4.75)
          ..lineTo(10, 9.85)
          ..lineTo(7.25, 13)
          ..lineTo(7.25, 14.5)
          ..lineTo(16.75, 14.5)
          ..lineTo(16.75, 13)
          ..lineTo(14, 9.85)
          ..lineTo(14, 4.75)
          ..moveTo(12, 14.5)
          ..lineTo(12, 19.5);
        canvas.drawPath(p, stroke);
      case 'pen':
        final p = Path()
          ..moveTo(5, 19)
          ..lineTo(5.9, 15.1)
          ..lineTo(15.8, 5.2)
          ..arcToPoint(const Offset(18.1, 5.2), radius: const Radius.circular(1.6), clockwise: true)
          ..lineTo(18.8, 5.9)
          ..arcToPoint(const Offset(18.8, 8.2), radius: const Radius.circular(1.6), clockwise: true)
          ..lineTo(8.9, 18.1)
          ..close();
        canvas.drawPath(p, stroke);
        canvas.drawLine(const Offset(14, 7), const Offset(17, 10), stroke);
      case 'check':
        final p = Path()
          ..moveTo(5.5, 12.6)
          ..lineTo(9.7, 16.8)
          ..lineTo(18.5, 7.5);
        canvas.drawPath(p, stroke);
      case 'drop':
        final p = Path()
          ..moveTo(13.4, 6.1)
          ..lineTo(17.9, 10.6)
          ..moveTo(15.1, 4.4)
          ..arcToPoint(const Offset(18.1, 4.4), radius: const Radius.circular(2.1), clockwise: true)
          ..lineTo(19.6, 5.9)
          ..arcToPoint(const Offset(19.6, 8.9), radius: const Radius.circular(2.1), clockwise: true)
          ..lineTo(17, 11.5)
          ..lineTo(12.5, 7)
          ..close()
          ..moveTo(13.8, 8.3)
          ..lineTo(5.8, 16.3)
          ..lineTo(5.8, 19)
          ..lineTo(8.5, 19)
          ..lineTo(16.5, 11);
        canvas.drawPath(p, stroke);
      case 'windows':
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(3.75, 7.75, 12.5, 11), const Radius.circular(2)),
          stroke,
        );
        final back = Path()
          ..moveTo(8.25, 7.75)
          ..lineTo(8.25, 6.5)
          ..arcToPoint(const Offset(10, 4.75), radius: const Radius.circular(1.75), clockwise: true)
          ..lineTo(18.5, 4.75)
          ..arcToPoint(const Offset(20.25, 6.5), radius: const Radius.circular(1.75), clockwise: true)
          ..lineTo(20.25, 13.5)
          ..arcToPoint(const Offset(18.5, 15.25), radius: const Radius.circular(1.75), clockwise: true)
          ..lineTo(16.25, 15.25);
        canvas.drawPath(back, stroke);
        canvas.drawLine(const Offset(3.75, 11), const Offset(16.25, 11), stroke);
      case 'layout':
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(3.75, 4.25, 10, 9.5), const Radius.circular(2)),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(16.25, 4.25, 4, 9.5), const Radius.circular(1.6)),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(3.75, 16.25, 4, 3.75), const Radius.circular(1.4)),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(10.25, 16.25, 10, 3.75), const Radius.circular(1.4)),
          stroke,
        );
      case 'select':
        final p = Path()
          ..moveTo(4, 8.25)
          ..lineTo(4, 6.5)
          ..arcToPoint(const Offset(6.5, 4), radius: const Radius.circular(2.5), clockwise: true)
          ..lineTo(8.25, 4)
          ..moveTo(15.75, 4)
          ..lineTo(17.5, 4)
          ..arcToPoint(const Offset(20, 6.5), radius: const Radius.circular(2.5), clockwise: true)
          ..lineTo(20, 8.25)
          ..moveTo(20, 15.75)
          ..lineTo(20, 17.5)
          ..arcToPoint(const Offset(17.5, 20), radius: const Radius.circular(2.5), clockwise: true)
          ..lineTo(15.75, 20)
          ..moveTo(8.25, 20)
          ..lineTo(6.5, 20)
          ..arcToPoint(const Offset(4, 17.5), radius: const Radius.circular(2.5), clockwise: true)
          ..lineTo(4, 15.75)
          ..moveTo(8.6, 12.2)
          ..lineTo(11, 14.6)
          ..lineTo(15.5, 9.8);
        canvas.drawPath(p, stroke);
      case 'rows':
        canvas.drawLine(const Offset(9.75, 6.75), const Offset(19.25, 6.75), stroke);
        canvas.drawLine(const Offset(9.75, 12), const Offset(19.25, 12), stroke);
        canvas.drawLine(const Offset(9.75, 17.25), const Offset(19.25, 17.25), stroke);
        canvas.drawCircle(const Offset(5.5, 6.75), 1.25, fill);
        canvas.drawCircle(const Offset(5.5, 12), 1.25, fill);
        canvas.drawCircle(const Offset(5.5, 17.25), 1.25, fill);
      case 'windowMin':
        canvas.drawLine(const Offset(2.6, 6), const Offset(9.4, 6), stroke);
      case 'windowMax':
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(2.7, 2.7, 6.6, 6.6), const Radius.circular(1.8)),
          stroke,
        );
      case 'windowRestore':
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(2.2, 4, 5.8, 5.8), const Radius.circular(1.5)),
          stroke,
        );
        final p = Path()
          ..moveTo(4.4, 2.2)
          ..lineTo(8.2, 2.2)
          ..arcToPoint(const Offset(9.8, 3.8), radius: const Radius.circular(1.6), clockwise: true)
          ..lineTo(9.8, 7.6);
        canvas.drawPath(p, stroke);
      case 'windowClose':
        canvas.drawLine(const Offset(3.2, 3.2), const Offset(8.8, 8.8), stroke);
        canvas.drawLine(const Offset(8.8, 3.2), const Offset(3.2, 8.8), stroke);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ClassicIconPainter oldDelegate) =>
      oldDelegate.name != name ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
