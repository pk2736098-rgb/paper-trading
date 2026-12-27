import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';
import 'fcore.dart';

const _teal = Color(0xFF26A69A);
const _rd = Color(0xFFF7525F);
const _bl = Color(0xFF2F8BFF);
const _or = Color(0xFFFF9F1C);

void _lbl(Canvas canvas, String t, Offset at,
    {Color col = Colors.white, Color? back, double size = 12}) {
  final tp = TextPainter(
      text: TextSpan(
          text: t,
          style: TextStyle(
              color: col, fontSize: size, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr)
    ..layout();
  if (back != null) {
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(at.dx - 5, at.dy - 3, tp.width + 10, tp.height + 6),
            const Radius.circular(6)),
        Paint()..color = back);
  }
  tp.paint(canvas, at);
}

Paint _ln(Color c, [double w = 2]) => Paint()
  ..color = c
  ..strokeWidth = w
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round;

String _dur(double ms) {
  final m = (ms.abs() / 60000).round();
  if (m < 60) return '${m}m';
  final h = m ~/ 60;
  if (h < 48) return '${h}h ${m % 60}m';
  return '${h ~/ 24}d ${h % 24}h';
}

// Naye tools ki drawing. true matlab yahin draw ho gaya.
bool drawExtra(Canvas canvas, Geo g, Drawing d, double w, double mh) {
  final k = d.kind;
  final x1 = g.xOf(g.idxOfTime(d.t1)), y1 = g.yOf(d.p1);
  final x2 = g.xOf(g.idxOfTime(d.t2)), y2 = g.yOf(d.p2);

  if (k == 'ray') {
    final dx = x2 - x1, dy = y2 - y1;
    var ex = x2, ey = y2;
    if (dx.abs() > 0.001) {
      final tt = dx > 0 ? (w - x1) / dx : (0 - x1) / dx;
      ex = x1 + dx * tt;
      ey = y1 + dy * tt;
    }
    canvas.drawLine(Offset(x1, y1), Offset(ex, ey), _ln(_bl));
    canvas.drawCircle(Offset(x1, y1), 4, Paint()..color = _bl);
    return true;
  }
  if (k == 'vline') {
    canvas.drawLine(Offset(x1, 0), Offset(x1, mh), _ln(_or, 1.4));
    return true;
  }
  if (k == 'hray') {
    canvas.drawLine(Offset(x1, y1), Offset(w, y1), _ln(_or, 1.6));
    canvas.drawCircle(Offset(x1, y1), 4, Paint()..color = _or);
    return true;
  }
  if (k == 'arrow') {
    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), _ln(_bl, 2.4));
    final a = atan2(y2 - y1, x2 - x1);
    for (final s in [0.5, -0.5]) {
      canvas.drawLine(
          Offset(x2, y2),
          Offset(x2 - 13 * cos(a - s), y2 - 13 * sin(a - s)),
          _ln(_bl, 2.4));
    }
    return true;
  }
  if (k == 'ellipse') {
    final r = Rect.fromPoints(Offset(x1, y1), Offset(x2, y2));
    canvas.drawOval(r, Paint()..color = _bl.withAlpha(40));
    canvas.drawOval(r, _ln(_bl, 1.6));
    return true;
  }
  if (k == 'channel') {
    final off = (d.pts != null && d.pts!.isNotEmpty) ? d.pts![0] : 0.0;
    final y1b = g.yOf(d.p1 + off), y2b = g.yOf(d.p2 + off);
    final path = Path()
      ..moveTo(x1, y1)
      ..lineTo(x2, y2)
      ..lineTo(x2, y2b)
      ..lineTo(x1, y1b)
      ..close();
    canvas.drawPath(path, Paint()..color = _bl.withAlpha(36));
    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), _ln(_bl));
    canvas.drawLine(Offset(x1, y1b), Offset(x2, y2b), _ln(_bl));
    canvas.drawCircle(Offset(x1, y1), 4, Paint()..color = _bl);
    canvas.drawCircle(Offset(x2, y2), 4, Paint()..color = _bl);
    return true;
  }
  if (k == 'xabcd') {
    final pp = d.pts ?? <double>[];
    final pts = <Offset>[
      for (var i = 0; i + 1 < pp.length; i += 2)
        Offset(g.xOf(g.idxOfTime(pp[i])), g.yOf(pp[i + 1]))
    ];
    const names = ['X', 'A', 'B', 'C', 'D'];
    for (var i = 0; i < pts.length; i++) {
      if (i > 0) canvas.drawLine(pts[i - 1], pts[i], _ln(_bl, 2));
      canvas.drawCircle(pts[i], 4, Paint()..color = _bl);
      _lbl(canvas, names[i], pts[i] + const Offset(-4, -22),
          back: const Color(0xCC1B1F2A));
    }
    return true;
  }
  if (k == 'longpos' || k == 'shortpos') {
    final r = (d.p2 - d.p1).abs();
    if (r <= 0) return true;
    final isLong = k == 'longpos';
    final tp = isLong ? d.p1 + r : d.p1 - r;
    final sl = isLong ? d.p1 - r / 2 : d.p1 + r / 2;
    final xl = min(x1, x2);
    var xr = max(x1, x2);
    if (xr - xl < 70) xr = xl + 70;
    final yE = g.yOf(d.p1), yT = g.yOf(tp), yS = g.yOf(sl);
    canvas.drawRect(Rect.fromLTRB(xl, min(yE, yT), xr, max(yE, yT)),
        Paint()..color = _teal.withAlpha(60));
    canvas.drawRect(Rect.fromLTRB(xl, min(yE, yS), xr, max(yE, yS)),
        Paint()..color = _rd.withAlpha(60));
    canvas.drawLine(Offset(xl, yE), Offset(xr, yE), _ln(const Color(0xFFB0B7C8), 1.4));
    canvas.drawLine(Offset(xl, yT), Offset(xr, yT), _ln(_teal, 1.4));
    canvas.drawLine(Offset(xl, yS), Offset(xr, yS), _ln(_rd, 1.4));
    final pt = (tp - d.p1) / d.p1 * 100, ps = (sl - d.p1) / d.p1 * 100;
    _lbl(canvas, 'Target ${priceText(tp)} (${pt.toStringAsFixed(2)}%)',
        Offset(xl + 8, min(yE, yT) + 6),
        back: _teal.withAlpha(200), size: 11);
    _lbl(canvas, 'Stop ${priceText(sl)} (${ps.toStringAsFixed(2)}%)',
        Offset(xl + 8, max(yE, yS) - 24),
        back: _rd.withAlpha(200), size: 11);
    _lbl(canvas, 'R:R 2.0', Offset(xl + 8, yE - 9),
        back: const Color(0xCC1B1F2A), size: 11);
    return true;
  }
  if (k == 'measure') {
    final diff = d.p2 - d.p1;
    final col = diff >= 0 ? _teal : _rd;
    final r = Rect.fromPoints(Offset(x1, y1), Offset(x2, y2));
    canvas.drawRect(r, Paint()..color = col.withAlpha(45));
    canvas.drawRect(r, _ln(col, 1.2));
    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), _ln(col, 1.6));
    final pct = d.p1 == 0 ? 0.0 : diff / d.p1 * 100;
    final bars = (g.idxOfTime(d.t2) - g.idxOfTime(d.t1)).round().abs();
    final txt =
        '${diff < 0 ? '-' : '+'}${priceText(diff.abs())} (${pct.toStringAsFixed(2)}%)  $bars bars  ${_dur(d.t2 - d.t1)}';
    _lbl(canvas, txt, Offset(min(x1, x2) + 6, min(y1, y2) - 26),
        back: col.withAlpha(220), size: 11);
    return true;
  }
  if (k.startsWith('text:')) {
    _lbl(canvas, k.substring(5), Offset(x1, y1),
        back: const Color(0xCC1B1F2A), size: 14);
    return true;
  }
  if (k.startsWith('emoji:')) {
    _lbl(canvas, k.substring(6), Offset(x1 - 14, y1 - 16), size: 26);
    return true;
  }
  if (k == 'brush' || k == 'hl') {
    final pp = d.pts ?? <double>[];
    if (pp.length < 4) return true;
    final path = Path();
    for (var i = 0; i + 1 < pp.length; i += 2) {
      final x = g.xOf(g.idxOfTime(pp[i])), y = g.yOf(pp[i + 1]);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
        path,
        k == 'hl'
            ? _ln(const Color(0x66FFD54F), 14)
            : _ln(const Color(0xFFFFB74D), 2.6));
    return true;
  }
  return false;
}
