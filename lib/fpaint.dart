import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';
import 'fcore.dart';
import 'fdraw.dart';

const _bg = Color(0xFF050507);
const _tUp = Color(0xFF26A69A);
const _tDn = Color(0xFFF7525F);
const _grey = Color(0xFF8A93A8);
const _orange = Color(0xFFFF9F1C);
const _blue = Color(0xFF2F8BFF);
const _purple = Color(0xFFB66DFF);

class FChartPainter extends CustomPainter {
  final List<Candle> data;
  final String type, symbol;
  final double visible, offset, last;
  final bool vol, ma, ema, bb, rsi, macd;
  final List<Drawing> drawings;
  final Drawing? draft;
  final Drawing? selected;
  final Offset? cross;
  final Pos? position;
  final List<LimitOrder> orders;
  final double vz, vc;
  final List<void Function()> _tags = [];

  FChartPainter({
    required this.data,
    required this.type,
    required this.symbol,
    required this.visible,
    required this.offset,
    required this.last,
    required this.vol,
    required this.ma,
    required this.ema,
    required this.bb,
    required this.rsi,
    required this.macd,
    required this.drawings,
    required this.draft,
    required this.cross,
    required this.position,
    this.selected,
    this.orders = const [],
    this.vz = 1.0,
    this.vc = 0.0,
  });

  void _text(Canvas canvas, String t, Offset o,
      {Color col = _grey, double size = 11, Color? back}) {
    final tp = TextPainter(
        text: TextSpan(text: t, style: TextStyle(color: col, fontSize: size)),
        textDirection: TextDirection.ltr)
      ..layout();
    if (back != null) {
      canvas.drawRect(
          Rect.fromLTWH(o.dx - 3, o.dy - 1, tp.width + 6, tp.height + 2),
          Paint()..color = back);
    }
    tp.paint(canvas, o);
  }

  String _axisNum(double v, int dec) {
    final t = v.toStringAsFixed(dec);
    final parts = t.split('.');
    final ip = parts[0];
    final neg = ip.startsWith('-');
    final digits = neg ? ip.substring(1) : ip;
    final sb = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) sb.write(',');
      sb.write(digits[i]);
    }
    return '${neg ? '-' : ''}$sb${parts.length > 1 ? '.${parts[1]}' : ''}';
  }

  // Rounded price tag (TradingView jaisa)
  void _pill(Canvas canvas, String t, Offset at, Color back) {
    final tp = TextPainter(
        text: TextSpan(
            text: t,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w800)),
        textDirection: TextDirection.ltr)
      ..layout();
    final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(at.dx, at.dy - tp.height / 2 - 3, tp.width + 12,
            tp.height + 6),
        const Radius.circular(7));
    canvas.drawRRect(r, Paint()..color = back);
    tp.paint(canvas, Offset(at.dx + 6, at.dy - tp.height / 2));
  }

  void _dash(Canvas canvas, Offset a, Offset b, Paint p) {
    final dx = b.dx - a.dx, dy = b.dy - a.dy;
    final len = sqrt(dx * dx + dy * dy);
    if (len == 0) return;
    final n = (len / 9).floor();
    for (var i = 0; i < n; i++) {
      final s = i * 9 / len, e = (i * 9 + 5) / len;
      canvas.drawLine(Offset(a.dx + dx * s, a.dy + dy * s),
          Offset(a.dx + dx * e, a.dy + dy * e), p);
    }
  }

  void _poly(Canvas canvas, List<double?> s, double Function(double) ym,
      Geo g, int a, int b, Color col,
      [double wd = 1.5]) {
    final path = Path();
    var started = false;
    for (var i = a; i <= b; i++) {
      final v = s[i];
      if (v == null) continue;
      final x = g.xOf(i.toDouble()), y = ym(v);
      if (!started) {
        path.moveTo(x, y);
        started = true;
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = wd);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _tags.clear();
    canvas.drawRect(Offset.zero & size, Paint()..color = _bg);
    if (data.isEmpty || size.width < 120 || size.height < 140) return;
    final subs = (rsi ? 1 : 0) + (macd ? 1 : 0);
    final g = Geo(size, data, visible, offset, subs,
        vz: vz, vc: vc, anchor: last > 0 ? last : null);
    final w = g.w, mh = g.mainH;
    if (mh < 60) return;
    final closes = [for (final c in data) c.c];
    final a = max(0, g.start.floor() - 1);
    final b = min(data.length - 1, (g.start + g.visible).ceil() + 1);
    final intraday = g.iv < 86400000;
    final gridP = Paint()
      ..color = const Color(0xFF1B212C)
      ..strokeWidth = 1;
    final faint = Paint()
      ..color = const Color(0xFF1E222B)
      ..strokeWidth = 1;

    // price ke gol (round) number par dabbe ki line + bhaav
    final span = g.hi - g.lo;
    final rough = span / 7;
    final mag = pow(10, (log(rough) / ln10).floor()).toDouble();
    final nrm = rough / mag;
    final stepP = (nrm < 1.5
            ? 1.0
            : nrm < 2.2
                ? 2.0
                : nrm < 3.5
                    ? 2.5
                    : nrm < 7
                        ? 5.0
                        : 10.0) *
        mag;
    var dec = 0;
    while (dec < 6 &&
        ((stepP * pow(10, dec)) - (stepP * pow(10, dec)).round()).abs() >
            1e-6) {
      dec++;
    }
    for (var pr = (g.lo / stepP).ceil() * stepP; pr <= g.hi; pr += stepP) {
      final y = g.yOf(pr);
      if (y < 0 || y > mh) continue;
      _dash(canvas, Offset(0, y), Offset(w, y), faint);
      final label = _axisNum(pr, dec);
      _tags.add(() => _text(canvas, label, Offset(w + 6, y - 6)));
    }
    final every = max(1, (g.visible / 6).round());
    final i0 = (g.start / every).ceil() * every;
    for (var i = i0; i < g.start + g.visible; i += every) {
      if (i < 0 || i >= data.length) continue;
      final x = g.xOf(i.toDouble());
      _dash(canvas, Offset(x, 0), Offset(x, mh), faint);
      final tx = fmtTime(data[i].t, intraday);
      _tags.add(
          () => _text(canvas, tx, Offset(x - 24, size.height - Geo.timeH + 5)));
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, mh));

    if (vol) {
      var vmax = 1.0;
      for (var i = a; i <= b; i++) {
        vmax = max(vmax, data[i].v);
      }
      for (var i = a; i <= b; i++) {
        final c = data[i];
        final bh = mh * 0.2 * c.v / vmax;
        final x = g.xOf(i.toDouble());
        canvas.drawRect(
            Rect.fromLTWH(x - g.step * 0.35, mh - bh, g.step * 0.7, bh),
            Paint()..color = (c.c >= c.o ? green : red).withAlpha(70));
      }
    }

    if (type == 'line' || type == 'area') {
      final path = Path();
      for (var i = a; i <= b; i++) {
        final x = g.xOf(i.toDouble()), y = g.yOf(data[i].c);
        if (i == a) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      if (type == 'area') {
        final fill = Path.from(path)
          ..lineTo(g.xOf(b.toDouble()), mh)
          ..lineTo(g.xOf(a.toDouble()), mh)
          ..close();
        final shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x552F8BFF), Color(0x002F8BFF)])
            .createShader(Rect.fromLTWH(0, 0, w, mh));
        canvas.drawPath(fill, Paint()..shader = shader);
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = _blue
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    } else {
      for (var i = a; i <= b; i++) {
        final c = data[i];
        final x = g.xOf(i.toDouble());
        final col = c.c >= c.o ? _tUp : _tDn;
        final p = Paint()
          ..color = col
          ..strokeWidth = 1.4;
        canvas.drawLine(Offset(x, g.yOf(c.h)), Offset(x, g.yOf(c.l)), p);
        if (type == 'bars') {
          canvas.drawLine(Offset(x - g.step * 0.35, g.yOf(c.o)),
              Offset(x, g.yOf(c.o)), p);
          canvas.drawLine(Offset(x, g.yOf(c.c)),
              Offset(x + g.step * 0.35, g.yOf(c.c)), p);
        } else {
          final top = g.yOf(max(c.o, c.c)), bot = g.yOf(min(c.o, c.c));
          canvas.drawRect(
              Rect.fromLTRB(x - g.step * 0.36, top, x + g.step * 0.36,
                  max(bot, top + 1)),
              p);
        }
      }
    }

    if (ma) _poly(canvas, calcSma(closes, 20), g.yOf, g, a, b, _orange);
    if (ema) _poly(canvas, calcEma(closes, 50), g.yOf, g, a, b, _purple);
    if (bb) {
      final bo = calcBoll(closes, 20, 2);
      _poly(canvas, bo.mid, g.yOf, g, a, b, _blue.withAlpha(150), 1.2);
      _poly(canvas, bo.up, g.yOf, g, a, b, _blue, 1.2);
      _poly(canvas, bo.low, g.yOf, g, a, b, _blue, 1.2);
    }

    void drawOne0(Drawing d) {
      if (drawExtra(canvas, g, d, w, mh)) return;
      final x1 = g.xOf(g.idxOfTime(d.t1)), x2 = g.xOf(g.idxOfTime(d.t2));
      final y1 = g.yOf(d.p1), y2 = g.yOf(d.p2);
      if (d.kind == 'hline') {
        canvas.drawLine(Offset(0, y1), Offset(w, y1),
            Paint()
              ..color = _orange
              ..strokeWidth = 1.4 * dwMul);
        _tags.add(() => _text(canvas, priceText(d.p1), Offset(w + 4, y1 - 6),
            col: Colors.black, back: _orange));
      } else if (d.kind == 'trend') {
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2),
            Paint()
              ..color = _blue
              ..strokeWidth = 2 * dwMul);
        canvas.drawCircle(Offset(x1, y1), 4, Paint()..color = _blue);
        canvas.drawCircle(Offset(x2, y2), 4, Paint()..color = _blue);
      } else if (d.kind == 'rect') {
        final r = Rect.fromPoints(Offset(x1, y1), Offset(x2, y2));
        canvas.drawRect(r, Paint()..color = _blue.withAlpha(40));
        canvas.drawRect(
            r,
            Paint()
              ..color = _blue
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4 * dwMul);
      } else if (d.kind == 'fib') {
        const lv = [0.0, 0.236, 0.382, 0.5, 0.618, 0.786, 1.0];
        const cols = [
          Colors.grey,
          Colors.redAccent,
          Colors.orange,
          Colors.green,
          Colors.teal,
          Colors.lightBlue,
          Colors.grey
        ];
        final xs = min(x1, x2);
        _dash(canvas, Offset(x1, y1), Offset(x2, y2),
            Paint()
              ..color = _grey
              ..strokeWidth = 1);
        for (var k = 0; k < lv.length; k++) {
          final p = d.p1 + (d.p2 - d.p1) * lv[k];
          final y = g.yOf(p);
          canvas.drawLine(Offset(xs, y), Offset(w, y),
              Paint()
                ..color = cols[k]
                ..strokeWidth = 1);
          _text(canvas, '${lv[k]}  (${priceText(p)})', Offset(xs + 4, y - 13),
              col: cols[k]);
        }
      }
    }

    void drawOne(Drawing d) {
      dwMul = d.width > 0 ? d.width / 2 : 1.0;
      if (d.color != 0) {
        canvas.saveLayer(
            Rect.fromLTWH(-60, -60, w + 120, mh + 120),
            Paint()
              ..colorFilter =
                  ColorFilter.mode(Color(d.color), BlendMode.srcIn));
        drawOne0(d);
        canvas.restore();
      } else {
        drawOne0(d);
      }
      dwMul = 1.0;
    }

    for (final d in drawings) {
      drawOne(d);
    }
    final dr = draft;
    if (dr != null) {
      drawOne(dr);
      drawHandles(canvas, g, dr, w);
    }
    final sd = selected;
    if (sd != null) drawHandles(canvas, g, sd, w);

    final ps = position;
    if (ps != null) {
      final isLong = ps.qty > 0;
      final dir = isLong ? 1.0 : -1.0;
      final qs = posQty(ps);
      final ye = g.yOf(ps.entry);
      final cxl = w - 14;
      const cBlue = Color(0xFF2962FF);
      const cGreen = Color(0xFF26A69A);
      const cOr = Color(0xFFFF9800);
      const cBg = Color(0xFF131722);
      String usd(double v) => posUsd(v);
      final profit = (last - ps.entry) * ps.qty;
      final tpv = ps.tp, slv = ps.sl;
      final yt = tpv != null ? g.yOf(tpv) : null;
      final ysl = slv != null ? g.yOf(slv) : null;

      if (yt != null) {
        canvas.drawRect(Rect.fromLTRB(0, min(ye, yt), w, max(ye, yt)),
            Paint()..color = cGreen.withAlpha(40));
      }
      if (ysl != null) {
        canvas.drawRect(Rect.fromLTRB(0, min(ye, ysl), w, max(ye, ysl)),
            Paint()..color = cOr.withAlpha(36));
      }
      var y0 = ye, y1 = ye;
      if (yt != null) {
        y0 = min(y0, yt);
        y1 = max(y1, yt);
      }
      if (ysl != null) {
        y0 = min(y0, ysl);
        y1 = max(y1, ysl);
      }
      final lineP = Paint()
        ..color = cBlue
        ..strokeWidth = 1.3;
      canvas.drawLine(Offset(0, ye), Offset(w, ye), lineP);
      if (y1 > y0) canvas.drawLine(Offset(cxl, y0), Offset(cxl, y1), lineP);

      void dot(double y, Color c, bool filled) {
        canvas.drawCircle(Offset(cxl, y), 5, Paint()..color = filled ? c : cBg);
        canvas.drawCircle(
            Offset(cxl, y),
            5,
            Paint()
              ..color = c
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6);
      }

      void outTag(String t, double y, Color c) {
        final tp = TextPainter(
            text: TextSpan(
                text: t,
                style: TextStyle(
                    color: c, fontSize: 12.5, fontWeight: FontWeight.w700)),
            textDirection: TextDirection.ltr)
          ..layout();
        final r = RRect.fromRectAndRadius(
            Rect.fromLTWH(w + 2, y - tp.height / 2 - 3, tp.width + 12,
                tp.height + 6),
            const Radius.circular(6));
        canvas.drawRRect(r, Paint()..color = cBg);
        canvas.drawRRect(
            r,
            Paint()
              ..color = c
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4);
        tp.paint(canvas, Offset(w + 8, y - tp.height / 2));
      }

      double box(double y, Color c, String? left, String right, Color tc,
          bool arrow) {
        final rp = TextPainter(
            text: TextSpan(
                text: right,
                style: TextStyle(
                    color: tc, fontSize: 12.5, fontWeight: FontWeight.w700)),
            textDirection: TextDirection.ltr)
          ..layout();
        TextPainter? lp;
        if (left != null) {
          lp = TextPainter(
              text: TextSpan(
                  text: left,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800)),
              textDirection: TextDirection.ltr)
            ..layout();
        }
        final lw = lp != null ? max(26.0, lp.width + 14) : 24.0;
        final rx = w - 32;
        final total = posBoxW(left, right);
        final x0 = rx - total;
        final path = Path();
        if (arrow) {
          path
            ..moveTo(x0, y - 12)
            ..lineTo(rx - 8, y - 12)
            ..lineTo(rx, y)
            ..lineTo(rx - 8, y + 12)
            ..lineTo(x0, y + 12)
            ..close();
        } else {
          path.addRRect(RRect.fromLTRBR(
              x0, y - 12, rx, y + 12, const Radius.circular(5)));
        }
        canvas.drawPath(path, Paint()..color = cBg);
        canvas.save();
        canvas.clipPath(path);
        canvas.drawRect(Rect.fromLTRB(x0, y - 12, x0 + lw, y + 12),
            Paint()..color = c);
        canvas.restore();
        canvas.drawPath(
            path,
            Paint()
              ..color = c
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5);
        if (lp != null) {
          lp.paint(canvas, Offset(x0 + (lw - lp.width) / 2, y - lp.height / 2));
        } else {
          final gp = Paint()..color = Colors.white;
          for (var i = 0; i < 2; i++) {
            for (var j = 0; j < 3; j++) {
              canvas.drawCircle(
                  Offset(x0 + lw / 2 - 3 + i * 6, y - 6 + j * 6), 1.3, gp);
            }
          }
        }
        rp.paint(canvas, Offset(x0 + lw + 9, y - rp.height / 2));
        return x0;
      }

      void minus(double y, Color c) {
        canvas.drawCircle(Offset(20, y), 11, Paint()..color = cBg);
        canvas.drawCircle(
            Offset(20, y),
            11,
            Paint()
              ..color = c
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5);
        canvas.drawLine(
            Offset(15, y),
            Offset(25, y),
            Paint()
              ..color = c
              ..strokeWidth = 1.7
              ..strokeCap = StrokeCap.round);
      }

      // TP
      if (yt != null) {
        _dash(canvas, Offset(0, yt), Offset(w, yt),
            Paint()
              ..color = cGreen
              ..strokeWidth = 1.4);
        box(yt, cGreen, null, posTpslText(ps, tpv!), cGreen, true);
        dot(yt, cGreen, true);
        minus(yt, cGreen);
        _tags.add(() => outTag(priceText(tpv!), yt, cGreen));
      } else {
        box(posChipY(g, ps, true, mh), const Color(0xFF6B7080), null, 'TP',
            const Color(0xFF9AA0AE), true);
      }
      // SL
      if (ysl != null) {
        _dash(canvas, Offset(0, ysl), Offset(w, ysl),
            Paint()
              ..color = cOr
              ..strokeWidth = 1.4);
        box(ysl, cOr, null, posTpslText(ps, slv!), cOr, true);
        dot(ysl, cOr, false);
        minus(ysl, cOr);
        _tags.add(() => outTag(priceText(slv!), ysl, cOr));
      } else {
        box(posChipY(g, ps, false, mh), const Color(0xFF6B7080), null, 'SL',
            const Color(0xFF9AA0AE), true);
      }
      // Entry
      final ex0 = box(ye, cBlue, qs, usd(profit), profit >= 0 ? cGreen : red, false);
      final xr = RRect.fromRectAndRadius(
          Rect.fromLTWH(ex0 - 32, ye - 12, 26, 24), const Radius.circular(6));
      canvas.drawRRect(xr, Paint()..color = cBg);
      canvas.drawRRect(
          xr,
          Paint()
            ..color = const Color(0xFF5A6072)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4);
      final xp = Paint()
        ..color = Colors.white
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(ex0 - 25, ye - 5), Offset(ex0 - 13, ye + 5), xp);
      canvas.drawLine(Offset(ex0 - 13, ye - 5), Offset(ex0 - 25, ye + 5), xp);
      dot(ye, cBlue, true);
      _tags.add(() => _pill(canvas, priceText(ps.entry), Offset(w + 2, ye), cBlue));

      // Liquidation
      final liqP = ps.entry - dir * 0.9 * ps.margin / ps.qty.abs();
      final yl = g.yOf(liqP);
      if (yl >= -4 && yl <= mh + 4) {
        _dash(canvas, Offset(0, yl), Offset(w, yl),
            Paint()
              ..color = Colors.orange.withAlpha(200)
              ..strokeWidth = 1.2);
        _text(canvas, 'LIQ', Offset(40, yl - 15),
            col: Colors.white, back: Colors.orange);
        _tags.add(() => _text(canvas, priceText(liqP), Offset(w + 4, yl - 6),
            col: Colors.black, back: Colors.orange));
      }
    }

    for (final o in orders) {
      final y = g.yOf(o.price);
      if (y < -4 || y > mh + 4) continue;
      final col = o.long ? green : red;
      _dash(canvas, Offset(0, y), Offset(w, y),
          Paint()
            ..color = col
            ..strokeWidth = 1.3);
      _text(canvas,
          'LIMIT ${o.long ? 'LONG' : 'SHORT'} ${o.lev}x  ${o.qty.toStringAsFixed(4)}',
          Offset(60, y - 15),
          col: Colors.white, back: col);
      _tags.add(() => _text(canvas, priceText(o.price), Offset(w + 4, y - 6),
          col: Colors.white, back: col));
    }

    final lp = last > 0 ? last : data.last.c;
    final lcol = data.last.c >= data.last.o ? _tUp : _tDn;
    final ly = g.yOf(lp);
    if (ly >= 0 && ly <= mh) {
      _dash(canvas, Offset(0, ly), Offset(w, ly),
          Paint()
            ..color = lcol
            ..strokeWidth = 1);
      _tags.add(() => _pill(canvas, priceText(lp), Offset(w + 2, ly), lcol));
    }
    canvas.restore();

    var k = 0;
    if (rsi) {
      _rsiPane(canvas, g, closes, k, a, b);
      k++;
    }
    if (macd) {
      _macdPane(canvas, g, closes, k, a, b);
    }

    canvas.drawRect(Rect.fromLTWH(w, 0, Geo.axisW, size.height),
        Paint()..color = _bg);
    canvas.drawRect(
        Rect.fromLTWH(0, size.height - Geo.timeH, size.width, Geo.timeH),
        Paint()..color = _bg);
    canvas.drawLine(Offset(w, 0), Offset(w, size.height), gridP);
    for (final t in _tags) {
      t();
    }

    Candle? hov;
    final cr = cross;
    if (cr != null) {
      final cx = min(max(cr.dx, 0.0), w), cy = min(max(cr.dy, 0.0), mh);
      final idx = g.idxOf(cx).round();
      hov = (idx >= 0 && idx < data.length) ? data[idx] : null;
      final sx = hov != null ? g.xOf(idx.toDouble()) : cx;
      final cp = Paint()
        ..color = const Color(0xFFB8C0D4)
        ..strokeWidth = 1;
      _dash(canvas, Offset(sx, 0), Offset(sx, size.height - Geo.timeH), cp);
      _dash(canvas, Offset(0, cy), Offset(w, cy), cp);
      _text(canvas, priceText(g.pOf(cy)), Offset(w + 4, cy - 6),
          col: Colors.white, back: const Color(0xFF2A3140));
      if (hov != null) {
        _text(canvas, fmtTime(hov.t, intraday),
            Offset(sx - 28, size.height - Geo.timeH + 5),
            col: Colors.white, back: const Color(0xFF2A3140));
      }
    }

    final hc = hov ?? data.last;
    final hcol = hc.c >= hc.o ? green : red;
    final chp = hc.o == 0 ? 0.0 : (hc.c - hc.o) / hc.o * 100;
    _text(
        canvas,
        '$symbol  O ${priceText(hc.o)}  H ${priceText(hc.h)}  L ${priceText(hc.l)}  C ${priceText(hc.c)}  ${chp >= 0 ? '+' : ''}${chp.toStringAsFixed(2)}%',
        const Offset(72, 4),
        col: hcol,
        size: 12);
    _text(canvas, 'Vol ${hc.v.toStringAsFixed(2)}', const Offset(72, 21));
  }

  void _rsiPane(Canvas canvas, Geo g, List<double> closes, int k, int a, int b) {
    final top = g.subTop(k), h = Geo.subH, w = g.w;
    final sep = Paint()
      ..color = const Color(0xFF2A3140)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, top), Offset(g.size.width, top), sep);
    final r = calcRsi(closes, 14);
    double ym(double v) => top + 6 + (100 - v) / 100 * (h - 12);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, top, w, h));
    for (final lv in [30.0, 50.0, 70.0]) {
      _dash(canvas, Offset(0, ym(lv)), Offset(w, ym(lv)),
          Paint()
            ..color = const Color(0xFF2A3140)
            ..strokeWidth = 1);
    }
    _poly(canvas, r, ym, g, a, b, _purple, 1.6);
    canvas.restore();
    final v = r.last;
    _tags.add(() => _text(
        canvas, 'RSI 14  ${v == null ? '-' : v.toStringAsFixed(1)}',
        Offset(8, top + 4)));
    _tags.add(() => _text(canvas, '70', Offset(w + 6, ym(70) - 6)));
    _tags.add(() => _text(canvas, '30', Offset(w + 6, ym(30) - 6)));
  }

  void _macdPane(Canvas canvas, Geo g, List<double> closes, int k, int a, int b) {
    final top = g.subTop(k), h = Geo.subH, w = g.w;
    canvas.drawLine(
        Offset(0, top),
        Offset(g.size.width, top),
        Paint()
          ..color = const Color(0xFF2A3140)
          ..strokeWidth = 1);
    final m = calcMacd(closes);
    var mx = 1e-9;
    for (var i = a; i <= b; i++) {
      for (final v in [m.line[i], m.signal[i], m.hist[i]]) {
        if (v != null) mx = max(mx, v.abs());
      }
    }
    double ym(double v) => top + h / 2 - v / mx * (h / 2 - 8);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, top, w, h));
    for (var i = a; i <= b; i++) {
      final hv = m.hist[i];
      if (hv == null) continue;
      final x = g.xOf(i.toDouble());
      final y0 = ym(0), y1 = ym(hv);
      canvas.drawRect(
          Rect.fromLTRB(x - g.step * 0.3, min(y0, y1), x + g.step * 0.3,
              max(y0, y1) + 0.5),
          Paint()..color = (hv >= 0 ? green : red).withAlpha(150));
    }
    _poly(canvas, m.line, ym, g, a, b, _blue, 1.5);
    _poly(canvas, m.signal, ym, g, a, b, _orange, 1.5);
    canvas.restore();
    _tags.add(() => _text(canvas, 'MACD 12 26 9', Offset(8, top + 4)));
  }

  @override
  bool shouldRepaint(FChartPainter old) => true;
}
