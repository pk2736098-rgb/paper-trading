import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';

class LinePainter extends CustomPainter {
  final List<double> data;
  LinePainter(this.data);
  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final lo = data.reduce(min), range = data.reduce(max) - lo;
    final path = Path();
    for (var i = 0; i < data.length; i++) {
      final x = i * size.width / (data.length - 1);
      final y = range == 0
          ? size.height / 2
          : size.height - (data[i] - lo) / range * size.height;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = tone(data.last - data.first)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(LinePainter old) => true;
}

class ChartPainter extends CustomPainter {
  final List<List<double>> data;
  final double visible, offset, last;
  final Pos? position;
  ChartPainter(this.data, this.visible, this.offset, this.position, this.last);

  void label(Canvas canvas, String t, Offset o, Color col, [Color? back]) {
    final tp = TextPainter(
        text: TextSpan(text: t, style: TextStyle(color: col, fontSize: 11)),
        textDirection: TextDirection.ltr)
      ..layout();
    if (back != null) {
      canvas.drawRect(
          Rect.fromLTWH(o.dx - 3, o.dy - 1, tp.width + 6, tp.height + 2),
          Paint()..color = back);
    }
    tp.paint(canvas, o);
  }

  void dashed(Canvas canvas, double y, double w, Paint paint) {
    for (double x = 0; x < w; x += 10) {
      canvas.drawLine(Offset(x, y), Offset(x + 5, y), paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    const axis = 62.0;
    final w = size.width - axis;
    final n = min(max(visible.round(), 5), data.length);
    final end = min(max(data.length - offset.round(), n), data.length);
    final begin = end - n;
    final view = data.sublist(begin, end);
    var hi = view.map((c) => c[1]).reduce(max);
    var lo = view.map((c) => c[2]).reduce(min);
    final pad = (hi - lo) * 0.08;
    hi += pad;
    lo -= pad;
    final range = hi == lo ? 1.0 : hi - lo;
    double y(double v) => (hi - v) / range * size.height;

    final grid = Paint()
      ..color = const Color(0xFF222838)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final gy = size.height * i / 4;
      canvas.drawLine(Offset(0, gy), Offset(w, gy), grid);
      label(canvas, priceText(hi - range * i / 4), Offset(w + 4, gy - 6),
          Colors.grey);
    }

    final step = w / n;
    for (var i = 0; i < view.length; i++) {
      final c = view[i];
      final x = i * step + step / 2;
      final paint = Paint()
        ..color = tone(c[3] - c[0])
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(x, y(c[1])), Offset(x, y(c[2])), paint);
      canvas.drawRect(
          Rect.fromLTRB(x - step * .35, y(max(c[0], c[3])), x + step * .35,
              y(min(c[0], c[3])) + 1),
          paint);
    }

    if (last >= lo && last <= hi) {
      final col = tone(view.last[3] - view.last[0]);
      dashed(canvas, y(last), w, Paint()..color = col..strokeWidth = 1);
      label(canvas, priceText(last), Offset(w + 4, y(last) - 6), Colors.white,
          col);
    }

    final ps = position;
    if (ps != null) {
      final isLong = ps.qty > 0;
      final profit = (last - ps.entry) * ps.qty;
      final pct = ps.margin == 0 ? 0.0 : profit / ps.margin * 100;
      final dir = isLong ? 1.0 : -1.0;
      final liqPrice = ps.entry - dir * 0.9 * ps.margin / ps.qty.abs();

      if (ps.entry >= lo && ps.entry <= hi) {
        dashed(canvas, y(ps.entry), w,
            Paint()..color = gold..strokeWidth = 1.4);
        final tag =
            '${isLong ? 'LONG' : 'SHORT'} ${ps.lev}x  ${ps.qty.abs().toStringAsFixed(4)}  ${profit < 0 ? '-' : '+'}\$${profit.abs().toStringAsFixed(2)} (${pct.toStringAsFixed(1)}%)';
        label(canvas, tag, Offset(10, y(ps.entry) - 20), Colors.white,
            tone(profit));
        label(canvas, priceText(ps.entry), Offset(w + 4, y(ps.entry) - 6),
            Colors.black, gold);
      }
      final sl = ps.sl;
      if (sl != null && sl >= lo && sl <= hi) {
        dashed(canvas, y(sl), w, Paint()..color = red..strokeWidth = 1.2);
        label(canvas, 'SL ${priceText(sl)}', Offset(10, y(sl) + 3),
            Colors.white, red);
      }
      final tp = ps.tp;
      if (tp != null && tp >= lo && tp <= hi) {
        dashed(canvas, y(tp), w, Paint()..color = green..strokeWidth = 1.2);
        label(canvas, 'TP ${priceText(tp)}', Offset(10, y(tp) - 16),
            Colors.white, green);
      }
      if (liqPrice >= lo && liqPrice <= hi) {
        dashed(canvas, y(liqPrice), w,
            Paint()..color = Colors.orange..strokeWidth = 1.2);
        label(canvas, 'LIQ ${priceText(liqPrice)}', Offset(10, y(liqPrice) - 16),
            Colors.black, Colors.orange);
      }
    }
  }

  @override
  bool shouldRepaint(ChartPainter old) => true;
}
