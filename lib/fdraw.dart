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

double dwMul = 1.0;

Paint _ln(Color c, [double w = 2]) => Paint()
  ..color = c
  ..strokeWidth = w * dwMul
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
  if (k == 'extline') {
    final dx = x2 - x1, dy = y2 - y1;
    final len = sqrt(dx * dx + dy * dy);
    if (len > 0.5) {
      final f = 6000 / len;
      canvas.drawLine(Offset(x1 - dx * f, y1 - dy * f),
          Offset(x1 + dx * f, y1 + dy * f), _ln(_bl));
    }
    canvas.drawCircle(Offset(x1, y1), 4, Paint()..color = _bl);
    canvas.drawCircle(Offset(x2, y2), 4, Paint()..color = _bl);
    return true;
  }
  if (k == 'crossline') {
    canvas.drawLine(Offset(0, y1), Offset(w, y1), _ln(_or, 1.4));
    canvas.drawLine(Offset(x1, 0), Offset(x1, mh), _ln(_or, 1.4));
    canvas.drawCircle(Offset(x1, y1), 4, Paint()..color = _or);
    return true;
  }
  if (k == 'fibext') {
    final diff = d.p2 - d.p1;
    final xl = min(x1, x2);
    const lv = [0.0, 0.618, 1.0, 1.618, 2.618];
    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), _ln(_bl, 1.4));
    for (final r in lv) {
      final pr = d.p2 + diff * r;
      final y = g.yOf(pr);
      canvas.drawLine(Offset(xl, y), Offset(w, y), _ln(_bl.withAlpha(170), 1.2));
      _lbl(canvas, '$r  (${priceText(pr)})', Offset(xl + 6, y - 16),
          size: 10.5, back: const Color(0xAA1B1F2A));
    }
    return true;
  }
  if (k == 'fibchan') {
    final off = (d.pts != null && d.pts!.isNotEmpty) ? d.pts![0] : 0.0;
    const lv = [0.0, 0.382, 0.618, 1.0, 1.618];
    for (final r in lv) {
      final ya = g.yOf(d.p1 + off * r), yb = g.yOf(d.p2 + off * r);
      canvas.drawLine(Offset(x1, ya), Offset(x2, yb),
          _ln(r == 0 ? _bl : _bl.withAlpha(170), r == 0 ? 2 : 1.2));
      _lbl(canvas, '$r', Offset(x2 + 6, yb - 8), size: 10.5);
    }
    canvas.drawCircle(Offset(x1, y1), 4, Paint()..color = _bl);
    canvas.drawCircle(Offset(x2, y2), 4, Paint()..color = _bl);
    return true;
  }
  if (k == 'abcd' || k == 'elliott') {
    final pp = d.pts ?? <double>[];
    final pts = <Offset>[
      for (var i = 0; i + 1 < pp.length; i += 2)
        Offset(g.xOf(g.idxOfTime(pp[i])), g.yOf(pp[i + 1]))
    ];
    final names = k == 'abcd'
        ? const ['A', 'B', 'C', 'D']
        : const ['0', '1', '2', '3', '4', '5'];
    if (k == 'abcd' && pts.length >= 4) {
      canvas.drawLine(pts[0], pts[2], _ln(_bl.withAlpha(150), 1.1));
      canvas.drawLine(pts[1], pts[3], _ln(_bl.withAlpha(150), 1.1));
    }
    for (var i = 0; i < pts.length; i++) {
      if (i > 0) canvas.drawLine(pts[i - 1], pts[i], _ln(_bl, 2));
      canvas.drawCircle(pts[i], 4, Paint()..color = _bl);
      _lbl(canvas, names[i], pts[i] + const Offset(-4, -22),
          back: const Color(0xCC1B1F2A));
    }
    return true;
  }
  if (k == 'path') {
    final pp = d.pts ?? <double>[];
    final pts = <Offset>[
      for (var i = 0; i + 1 < pp.length; i += 2)
        Offset(g.xOf(g.idxOfTime(pp[i])), g.yOf(pp[i + 1]))
    ];
    for (var i = 1; i < pts.length; i++) {
      canvas.drawLine(pts[i - 1], pts[i], _ln(_or, 2.2));
    }
    for (final o in pts) {
      canvas.drawCircle(o, 3.5, Paint()..color = _or);
    }
    if (pts.length >= 2) {
      final a = atan2(pts.last.dy - pts[pts.length - 2].dy,
          pts.last.dx - pts[pts.length - 2].dx);
      for (final sd in [0.5, -0.5]) {
        canvas.drawLine(
            pts.last,
            Offset(pts.last.dx - 13 * cos(a - sd), pts.last.dy - 13 * sin(a - sd)),
            _ln(_or, 2.2));
      }
    }
    return true;
  }
  if (k == 'circle') {
    final r = sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1));
    canvas.drawCircle(Offset(x1, y1), r, Paint()..color = _bl.withAlpha(40));
    canvas.drawCircle(Offset(x1, y1), r, _ln(_bl, 1.6));
    canvas.drawCircle(Offset(x1, y1), 3, Paint()..color = _bl);
    return true;
  }
  if (k == 'arrowmarker') {
    final a = atan2(y2 - y1, x2 - x1);
    canvas.drawLine(Offset(x1, y1), Offset(x2 - 12 * cos(a), y2 - 12 * sin(a)),
        _ln(_bl, 5));
    final hp = Path()
      ..moveTo(x2, y2)
      ..lineTo(x2 - 20 * cos(a - 0.42), y2 - 20 * sin(a - 0.42))
      ..lineTo(x2 - 20 * cos(a + 0.42), y2 - 20 * sin(a + 0.42))
      ..close();
    canvas.drawPath(hp, Paint()..color = _bl);
    return true;
  }
  if (k == 'arrup' || k == 'arrdn' || k == 'arrlf' || k == 'arrrt') {
    final col = k == 'arrup' ? _teal : (k == 'arrdn' ? _rd : _bl);
    final base = <Offset>[
      const Offset(0, -14),
      const Offset(14, 2),
      const Offset(6, 2),
      const Offset(6, 14),
      const Offset(-6, 14),
      const Offset(-6, 2),
      const Offset(-14, 2),
    ];
    final path = Path();
    for (var i = 0; i < base.length; i++) {
      var o = base[i];
      if (k == 'arrdn') o = Offset(o.dx, -o.dy);
      if (k == 'arrlf') o = Offset(o.dy, o.dx);
      if (k == 'arrrt') o = Offset(-o.dy, o.dx);
      final pt = Offset(x1 + o.dx, y1 + o.dy);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = col.withAlpha(235));
    canvas.drawPath(path, _ln(Colors.white.withAlpha(150), 1));
    return true;
  }
  if (k.startsWith('note:') || k == 'pnote') {
    final t = k == 'pnote' ? '\$ ${priceText(d.p1)}' : k.substring(5);
    _noteBox(canvas, t, Offset(x1, y1), const Color(0xE62F8BFF));
    return true;
  }
  if (k.startsWith('cmt:')) {
    _noteBox(canvas, k.substring(4), Offset(x1, y1), const Color(0xE6FF9F1C),
        bubble: true);
    return true;
  }
  if (k.startsWith('pin:')) {
    final pin = Path()
      ..moveTo(x1, y1)
      ..lineTo(x1 - 8, y1 - 14)
      ..arcToPoint(Offset(x1 + 8, y1 - 14),
          radius: const Radius.circular(9), clockwise: true)
      ..close();
    canvas.drawPath(pin, Paint()..color = _rd);
    canvas.drawCircle(Offset(x1, y1 - 20), 3.2, Paint()..color = Colors.white);
    if (k.length > 4) {
      _lbl(canvas, k.substring(4), Offset(x1 + 12, y1 - 28),
          back: const Color(0xCC1B1F2A));
    }
    return true;
  }
  return false;
}

void _noteBox(Canvas canvas, String t, Offset a, Color back,
    {bool bubble = false}) {
  final tp = TextPainter(
      text: TextSpan(
          text: t,
          style: const TextStyle(
              color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…')
    ..layout(maxWidth: 170);
  final w = tp.width + 18, h = tp.height + 14;
  final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(a.dx - w / 2, a.dy - 26 - h, w, h),
      Radius.circular(bubble ? 12 : 8));
  canvas.drawLine(a, Offset(a.dx, a.dy - 26), _ln(back, 1.6));
  canvas.drawRRect(r, Paint()..color = back);
  tp.paint(canvas, Offset(r.left + 9, r.top + 7));
  canvas.drawCircle(a, 3.6, Paint()..color = back);
}

double _segDist(Offset p, Offset a, Offset b) {
  final dx = b.dx - a.dx, dy = b.dy - a.dy;
  final l2 = dx * dx + dy * dy;
  if (l2 < 0.0001) return (p - a).distance;
  final t = (((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / l2).clamp(0.0, 1.0).toDouble();
  return (p - Offset(a.dx + dx * t, a.dy + dy * t)).distance;
}

// Eraser ke liye: ungli ke point se drawing kitni door hai (pixel me)
double hitDist(Geo g, Drawing d, Offset q, double w, double mh) {
  final k = d.kind;
  final x1 = g.xOf(g.idxOfTime(d.t1)), y1 = g.yOf(d.p1);
  final x2 = g.xOf(g.idxOfTime(d.t2)), y2 = g.yOf(d.p2);
  final pp = d.pts;
  if ((k == 'brush' || k == 'hl' || k == 'xabcd' || k == 'abcd' ||
          k == 'elliott' || k == 'path') &&
      pp != null &&
      pp.length >= 2) {
    var best = 1e9;
    Offset? prev;
    for (var i = 0; i + 1 < pp.length; i += 2) {
      final o = Offset(g.xOf(g.idxOfTime(pp[i])), g.yOf(pp[i + 1]));
      if (prev != null) best = min(best, _segDist(q, prev, o));
      best = min(best, (q - o).distance);
      prev = o;
    }
    return best;
  }
  if (k == 'hline') return (q.dy - y1).abs();
  if (k == 'hray') return q.dx < x1 ? (q - Offset(x1, y1)).distance : (q.dy - y1).abs();
  if (k == 'vline') return (q.dx - x1).abs();
  if (k == 'crossline') return min((q.dy - y1).abs(), (q.dx - x1).abs());
  if (k == 'trend' || k == 'arrow' || k == 'arrowmarker' || k == 'channel' ||
      k == 'fibchan') {
    return _segDist(q, Offset(x1, y1), Offset(x2, y2));
  }
  if (k == 'ray' || k == 'extline') {
    final dx = x2 - x1, dy = y2 - y1;
    final len = sqrt(dx * dx + dy * dy);
    if (len < 0.5) return (q - Offset(x1, y1)).distance;
    final f = 6000 / len;
    final a = k == 'ray' ? Offset(x1, y1) : Offset(x1 - dx * f, y1 - dy * f);
    return _segDist(q, a, Offset(x1 + dx * f, y1 + dy * f));
  }
  if (k == 'circle') {
    final r = sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1));
    return ((q - Offset(x1, y1)).distance - r).abs();
  }
  if (k == 'rect' || k == 'ellipse' || k == 'fib' || k == 'fibext' ||
      k == 'longpos' || k == 'shortpos' || k == 'measure') {
    var r = Rect.fromPoints(Offset(x1, y1), Offset(x2, y2)).inflate(8);
    if (k == 'fib' || k == 'fibext') {
      r = Rect.fromLTRB(min(x1, x2), r.top - 40, w, r.bottom + 40);
    }
    if (k == 'longpos' || k == 'shortpos') {
      r = Rect.fromLTRB(min(x1, x2), r.top - 60, max(max(x1, x2), min(x1, x2) + 70),
          r.bottom + 60);
    }
    return r.contains(q) ? 0.0 : 1e9;
  }
  // text, emoji, note, pin, arrows ... : ek point
  return max(0.0, (q - Offset(x1, y1 - 12)).distance - 20);
}

const _multiKinds = {'xabcd', 'abcd', 'elliott', 'path', 'brush', 'hl'};

bool _oneAnchor(String k) =>
    const {'hline', 'hray', 'vline', 'crossline', 'pnote', 'arrup', 'arrdn',
      'arrlf', 'arrrt'}.contains(k) ||
    k.startsWith('text:') ||
    k.startsWith('emoji:') ||
    k.startsWith('note:') ||
    k.startsWith('pin:') ||
    k.startsWith('cmt:');

Offset _px(Geo g, double t, double p) => Offset(g.xOf(g.idxOfTime(t)), g.yOf(p));

// Drawing ke pakadne wale gol point (pixel me)
List<Offset> anchorsPx(Geo g, Drawing d, double w) {
  final k = d.kind;
  if (_multiKinds.contains(k)) {
    final pp = d.pts ?? <double>[];
    final all = <Offset>[
      for (var i = 0; i + 1 < pp.length; i += 2) _px(g, pp[i], pp[i + 1])
    ];
    if ((k == 'brush' || k == 'hl') && all.length > 1) {
      return [all.first, all.last];
    }
    return all;
  }
  final a = _px(g, d.t1, d.p1);
  if (_oneAnchor(k)) {
    return [Offset(min(max(a.dx, 14.0), max(15.0, w - 14)), a.dy)];
  }
  return [a, _px(g, d.t2, d.p2)];
}

void moveAnchor(Geo g, Drawing d, int i, Offset px) {
  final t = g.timeOfIdx(g.idxOf(px.dx)), p = g.pOf(px.dy);
  final k = d.kind;
  if (_multiKinds.contains(k)) {
    final pp = d.pts;
    if (pp == null || pp.isEmpty) return;
    var idx = i * 2;
    if ((k == 'brush' || k == 'hl') && i == 1) idx = pp.length - 2;
    if (idx + 1 < pp.length) {
      pp[idx] = t;
      pp[idx + 1] = p;
    }
    return;
  }
  if (i == 0) {
    d.t1 = t;
    d.p1 = p;
    if (_oneAnchor(k)) {
      d.t2 = t;
      d.p2 = p;
    }
  } else {
    d.t2 = t;
    d.p2 = p;
  }
}

void shiftDrawing(Geo g, Drawing d, Offset dl) {
  void mv(double t, double p, void Function(double, double) set) {
    final o = _px(g, t, p) + dl;
    set(g.timeOfIdx(g.idxOf(o.dx)), g.pOf(o.dy));
  }

  mv(d.t1, d.p1, (t, p) {
    d.t1 = t;
    d.p1 = p;
  });
  mv(d.t2, d.p2, (t, p) {
    d.t2 = t;
    d.p2 = p;
  });
  if (_multiKinds.contains(d.kind) && d.pts != null) {
    final pp = d.pts!;
    for (var i = 0; i + 1 < pp.length; i += 2) {
      mv(pp[i], pp[i + 1], (t, p) {
        pp[i] = t;
        pp[i + 1] = p;
      });
    }
  }
}

void drawHandles(Canvas canvas, Geo g, Drawing d, double w) {
  for (final o in anchorsPx(g, d, w)) {
    canvas.drawCircle(o, 10, Paint()..color = const Color(0x402962FF));
    canvas.drawCircle(o, 6, Paint()..color = Colors.white);
    canvas.drawCircle(
        o,
        6,
        Paint()
          ..color = const Color(0xFF2962FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }
}

// TP/SL chip (jab set na ho) ki jagah, entry se thoda upar/neeche
double posChipY(Geo g, Pos ps, bool isTp, double mh) {
  final dir = ps.qty > 0 ? 1.0 : -1.0;
  final ye = g.yOf(ps.entry);
  final y = isTp ? ye - dir * 46 : ye + dir * 46;
  return min(max(y, 16.0), max(20.0, mh - 16));
}

String posQty(Pos ps) {
  final q = ps.qty.abs();
  return q >= 1 ? q.toStringAsFixed(2) : q.toStringAsFixed(4);
}

String posUsd(double v) =>
    '${v < 0 ? '\u2212' : '+'}${v.abs().toStringAsFixed(2)} USD';

String posTpslText(Pos ps, double v) =>
    '${posQty(ps)}  |  ${posUsd((v - ps.entry) * ps.qty)}';

double posBoxW(String? left, String right) {
  final rp = TextPainter(
      text: TextSpan(
          text: right,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr)
    ..layout();
  var lw = 24.0;
  if (left != null) {
    final lp = TextPainter(
        text: TextSpan(
            text: left,
            style:
                const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
        textDirection: TextDirection.ltr)
      ..layout();
    lw = max(26.0, lp.width + 14);
  }
  return lw + rp.width + 20;
}

// TP/SL box ka rectangle (ungli se kheenchne ke liye)
Rect posBoxRect(double w, double y, String? left, String right) {
  final total = posBoxW(left, right);
  return Rect.fromLTRB(w - 32 - total, y - 12, w - 32, y + 12);
}

// Entry box ke bagal ka X button
Rect entryXRect(Pos ps, double w, double last, double ye) {
  final b = posBoxRect(w, ye, posQty(ps), posUsd((last - ps.entry) * ps.qty));
  return Rect.fromLTWH(b.left - 32, ye - 12, 26, 24);
}
