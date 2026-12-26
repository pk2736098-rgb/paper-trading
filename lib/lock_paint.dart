import 'dart:math';
import 'package:flutter/material.dart';

const lkBlue = Color(0xFF3556E0);
const lkGreen = Color(0xFF2DCB84);
const lkRed = Color(0xFFE5484D);

class LockPainter extends CustomPainter {
  final double idle, spin, open, bad, dx;
  final bool checking;
  LockPainter(this.idle, this.spin, this.open, this.checking,
      [this.bad = 0.0, this.dx = 0.0]);

  @override
  void paint(Canvas canvas, Size size) {
    final e = Curves.easeOutCubic.transform(open.clamp(0.0, 1.0).toDouble());
    final cx = size.width / 2;
    final bob = sin(idle * 2 * pi) * 2.0;
    const bodyW = 124.0, bodyH = 96.0;
    final bodyTop = 72.0 + bob;
    final bodyRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - bodyW / 2, bodyTop, bodyW, bodyH),
        const Radius.circular(28));
    final bc = Offset(cx, bodyTop + bodyH / 2);
    final accent = Color.lerp(Color.lerp(lkBlue, lkGreen, e)!, lkRed, bad)!;
    canvas.save();
    canvas.translate(dx, 0);

    // hara glow (unlock par)
    if (e > 0) {
      canvas.drawCircle(
          bc,
          160,
          Paint()
            ..shader = RadialGradient(colors: [
              lkGreen.withOpacity(0.45 * e),
              lkGreen.withOpacity(0.0)
            ]).createShader(Rect.fromCircle(center: bc, radius: 160)));
    }

    // galat MPIN par laal glow
    if (bad > 0) {
      canvas.drawCircle(
          bc,
          170,
          Paint()
            ..shader = RadialGradient(colors: [
              lkRed.withOpacity(0.38 * bad),
              lkRed.withOpacity(0.0)
            ]).createShader(Rect.fromCircle(center: bc, radius: 170)));
    }

    // gol ring
    for (var i = 0; i < 3; i++) {
      final ph = (idle + i / 3) % 1.0;
      final r = 80.0 + i * 30 + sin(ph * 2 * pi) * 3;
      final base = Color.lerp(
          Color.lerp(const Color(0xFFB4BCDA), lkGreen, e)!, lkRed, bad)!;
      canvas.drawCircle(
          bc,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = base.withOpacity(0.32 - i * 0.07 + 0.12 * e + 0.2 * bad));
    }

    // unlock par failne wala ring
    if (open > 0 && open < 1) {
      canvas.drawCircle(
          bc,
          60 + open * 100,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = lkGreen.withOpacity((1 - open) * 0.7));
    }

    // checking ke ghumte arc
    if (checking) {
      final a = spin * 2 * pi;
      canvas.drawArc(
          Rect.fromCircle(center: bc, radius: 92),
          a,
          1.3,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round
            ..color = lkBlue.withOpacity(0.75));
      canvas.drawArc(
          Rect.fromCircle(center: bc, radius: 114),
          -a * 0.7 + 2,
          0.9,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round
            ..color = lkBlue.withOpacity(0.4));
    }

    // shackle (U)
    final legL = cx - 34, legR = cx + 34;
    final baseY = bodyTop + 30;
    final topY = bodyTop - 52;
    final path = Path()
      ..moveTo(legL, baseY)
      ..lineTo(legL, topY + 34)
      ..arcToPoint(Offset(legR, topY + 34),
          radius: const Radius.circular(34), clockwise: true)
      ..lineTo(legR, baseY);
    canvas.save();
    canvas.translate(0, -14 * e);
    canvas.translate(legL, bodyTop + 14);
    canvas.rotate(-0.30 * e);
    canvas.translate(-legL, -(bodyTop + 14));
    canvas.drawPath(
        path.shift(const Offset(3, 6)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round
          ..color = const Color(0x33505A80)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 15
          ..strokeCap = StrokeCap.round
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFC3C9D8),
                Color(0xFFFAFBFE),
                Color(0xFFA7AEC1)
              ]).createShader(Rect.fromLTRB(legL - 10, topY, legR + 10, baseY)));
    canvas.drawPath(
        path.shift(const Offset(-2, -1)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withOpacity(0.85));
    canvas.restore();

    // body ki shadow
    canvas.drawRRect(
        bodyRect.shift(const Offset(0, 16)),
        Paint()
          ..color = const Color(0x668E9AC4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    canvas.drawRRect(
        bodyRect.shift(const Offset(0, 6)),
        Paint()
          ..color = const Color(0x338E9AC4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    // body
    canvas.drawRRect(
        bodyRect,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF1F3FA),
                Color(0xFFDCE1F0)
              ],
              stops: [
                0.0,
                0.55,
                1.0
              ]).createShader(bodyRect.outerRect));
    // neeche ka halka bevel
    canvas.save();
    canvas.clipRRect(bodyRect);
    final band = Rect.fromLTRB(bodyRect.left, bodyRect.bottom - 28,
        bodyRect.right, bodyRect.bottom);
    canvas.drawRect(
        band,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00B9C1DC), Color(0x59B9C1DC)]).createShader(band));
    canvas.restore();
    if (bad > 0) {
      canvas.drawRRect(bodyRect, Paint()..color = lkRed.withOpacity(0.2 * bad));
    }
    canvas.drawRRect(
        bodyRect.deflate(1.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFFFFF), Color(0xFFCCD3E8)])
              .createShader(bodyRect.outerRect));

    // keyhole
    final kc = Offset(cx - 4, bodyTop + bodyH * 0.53);
    canvas.drawCircle(
        kc,
        31,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFDDE2F1), Color(0xFFFFFFFF)])
              .createShader(Rect.fromCircle(center: kc, radius: 31)));
    canvas.drawCircle(
        kc,
        31,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFFD3D9EB));
    final ringRect = Rect.fromCircle(center: kc, radius: 24);
    final rot = checking ? spin * 2 * pi : e * pi / 2;
    final ringCol = checking
        ? lkBlue
        : Color.lerp(Color.lerp(const Color(0xFFC1C9E2), lkGreen, e)!, lkRed, bad)!;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..color = ringCol;
    for (var i = 0; i < 4; i++) {
      canvas.drawArc(ringRect, rot + i * pi / 2 + 0.3, pi / 2 - 0.6, false,
          ringPaint);
    }
    // slot (khade se leta hua)
    canvas.save();
    canvas.translate(kc.dx, kc.dy);
    canvas.rotate(e * pi / 2);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 9, height: 28),
            const Radius.circular(4.5)),
        Paint()
          ..color = Color.lerp(
              Color.lerp(const Color(0xFF1A1C28), const Color(0xFF0D5C3F), e)!,
              const Color(0xFF9B1C23),
              bad)!);
    canvas.restore();

    // LED
    final led = Offset(cx + bodyW / 2 - 20, bodyTop + 20);
    final pulse = 0.5 + 0.5 * sin(idle * 2 * pi * 2);
    canvas.drawCircle(
        led,
        10,
        Paint()
          ..color = accent.withOpacity(0.18 + 0.18 * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawCircle(led, 5.5, Paint()..color = accent);
    canvas.restore();
  }

  @override
  bool shouldRepaint(LockPainter old) => true;
}
