import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'common.dart';
import 'keep_colors.dart';
import 'market_data.dart';
import 'logos.dart';
import 'perp_widgets.dart';
import 'trade_perp.dart';
import 'tvchart.dart';

const _up = Color(0xFF26A69A);
const _dn = Color(0xFFF7525F);

String _commas(double v) {
  final s = fmtNum(v);
  final parts = s.split('.');
  final ip = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return parts.length > 1 ? '$ip.${parts[1]}' : ip;
}

String fmtNum(double v) =>
    v.toStringAsFixed(v.abs() >= 100 ? 2 : (v.abs() >= 1 ? 3 : 5));

class ChartTab extends StatefulWidget {
  const ChartTab({super.key});
  @override
  State<ChartTab> createState() => _ChartTabState();
}

class _ChartTabState extends State<ChartTab> {
  String sym = 'BTCUSDT';
  String tf = '15m';
  List<List<double>> candles = [];
  List<int> times = [];
  double visible = 60, offset = 0, startVisible = 60;
  double _w = 360;
  int _tick = 0;
  Timer? timer;

  Inst? get inst => instOf(sym);

  Future<void> fetch() async {
    final s = sym, f = tf;
    try {
      List rows;
      if (isYahoo(s)) {
        rows = await yahooKlines(s, f);
      } else {
        final r = await http.get(Uri.https(host, '/api/v3/klines',
            {'symbol': s, 'interval': f, 'limit': '300'}));
        if (r.statusCode != 200) return;
        rows = jsonDecode(r.body) as List;
      }
      if (!mounted || s != sym || f != tf || rows.isEmpty) return;
      setState(() {
        candles = [
          for (final k in rows)
            [for (var i = 1; i <= 4; i++) double.parse('${k[i]}')]
        ];
        times = [for (final k in rows) (k[0] as num).toInt()];
      });
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    market.start();
    market.quoteNow(sym);
    fetch();
    timer = Timer.periodic(const Duration(seconds: 3), (_) {
      _tick++;
      fetch();
      if (_tick % 2 == 0) market.quoteNow(sym);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _reset() {
    offset = 0;
    visible = 60;
    candles = [];
    times = [];
  }

  void setSym(String s) {
    setState(() {
      sym = s;
      _reset();
    });
    market.quoteNow(s);
    fetch();
  }

  void setTf(String t) {
    setState(() {
      tf = t;
      _reset();
    });
    fetch();
  }

  void onScale(ScaleUpdateDetails d) {
    setState(() {
      final maxVisible = max(10.0, candles.length.toDouble());
      if (d.scale != 1.0) {
        visible = cl(startVisible / d.scale, 10.0, maxVisible);
      }
      final step = _w / visible;
      offset = cl(offset + d.focalPointDelta.dx / step, 0.0,
          max(0.0, candles.length - visible));
    });
  }

  void pick() {
    var cat = inst?.cat ?? 'crypto';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: pPanel,
      builder: (c) => StatefulBuilder(
        builder: (c, set) {
          Widget chip(String t, String k) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(t),
                  selected: cat == k,
                  onSelected: (_) => set(() => cat = k),
                ),
              );
          return SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(children: [
                  chip('Crypto', 'crypto'),
                  chip('India', 'in'),
                  chip('Forex', 'fx'),
                ]),
              ),
              SymPicker(cat, (s) {
                Navigator.pop(c);
                setSym(s);
              }, key: ValueKey(cat)),
            ]),
          );
        },
      ),
    );
  }

  String _unit() {
    final i = inst;
    if (i == null || i.cat == 'crypto') return 'USD';
    if (i.cat == 'fx') return '';
    return i.group == 'Indices' ? 'pts' : 'INR';
  }

  String _src() {
    final i = inst;
    if (i == null || i.cat == 'crypto') return 'Binance';
    if (i.cat == 'fx') return 'Forex';
    return i.group == 'Indices' ? 'Index' : 'NSE';
  }

  String _span() {
    if (times.length < 2) return '';
    final d = (times.last - times.first) / 86400000.0;
    if (d >= 1.5) return 'past ${d.round()} days';
    final h = (d * 24).round();
    return 'past ${max(h, 1)} hours';
  }

  Widget _head(double p, double c) {
    final i = inst;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: pick,
      child: Row(children: [
        symLogo(sym, 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                child: Text(quoteLabel(sym),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down, size: 24),
            ]),
            Text(
                '${i == null || i.cat == 'crypto' ? name(sym) : i.title} • ${_src()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Colors.grey)),
          ]),
        ),
      ]),
    );
  }

  Widget _price(double p, double c) {
    final shown = p > 0 ? p : (candles.isEmpty ? 0.0 : candles.last[3]);
    final i = inst;
    final isFx = i != null && i.cat == 'fx';
    final txt = shown == 0
        ? '--'
        : (isFx
            ? shown.toStringAsFixed(shown >= 20 ? 3 : 5)
            : _commas(shown));
    double rd = 0, rp = 0;
    if (candles.length > 1) {
      final a = candles.first[0], b = candles.last[3];
      rd = b - a;
      rp = a == 0 ? 0 : rd / a * 100;
    }
    String sg(double v) => v >= 0 ? '+' : '-';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(txt,
                style: const TextStyle(
                    fontSize: 42,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.5)),
          ),
        ),
        const SizedBox(width: 6),
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Text(_unit(),
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w600, color: Colors.grey)),
        ),
      ]),
      const SizedBox(height: 2),
      Text(
          '${sg(c)}${c.abs().toStringAsFixed(2)}%  24h',
          style: TextStyle(
              fontSize: 17, fontWeight: FontWeight.w600, color: c < 0 ? _dn : _up)),
      if (candles.length > 1) ...[
        const SizedBox(height: 4),
        Text(
            '${sg(rd)}${fmtNum(rd.abs())}  ${sg(rp)}${rp.abs().toStringAsFixed(2)}%  ${_span()}',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: rd < 0 ? _dn : _up)),
      ],
    ]);
  }

  Widget _tfChip(String t) {
    final on = t == tf;
    return GestureDetector(
      onTap: () => setTf(t),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: on ? const Color(0xFF2A2E39) : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(t,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: on ? Colors.white : Colors.grey)),
      ),
    );
  }

  Widget _tfRow() => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final t in frames) _tfChip(t),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => TvChartPage(sym))),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.fullscreen, size: 26),
              ),
            ),
          ]);

  Widget _lsBtn(String t, bool isLong) {
    final c1 = isLong ? const Color(0xFF2ED573) : const Color(0xFFFF5A5F);
    final c2 = isLong ? const Color(0xFF14A44D) : const Color(0xFFD62839);
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => PerpTradePage(sym, startLong: isLong))),
        child: KeepColors(child: Container(
          height: 54,
          margin: EdgeInsets.only(right: isLong ? 10 : 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(27),
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c1, c2]),
            boxShadow: [
              BoxShadow(
                  color: c2.withOpacity(0.45),
                  blurRadius: 14,
                  offset: const Offset(0, 5)),
            ],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(isLong ? Icons.trending_up : Icons.trending_down,
                color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Text(t,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ]),
        )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, market]),
        builder: (context, _) {
          final p = store.price[sym] ?? 0.0;
          final c = store.change[sym] ?? 0.0;
          final position = store.pos[sym];
          final last = p > 0 ? p : (candles.isEmpty ? 0.0 : candles.last[3]);
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _head(p, c),
                const SizedBox(height: 10),
                _price(p, c),
                const SizedBox(height: 6),
                Expanded(
                  child: LayoutBuilder(builder: (context, cs) {
                    _w = cs.maxWidth;
                    return GestureDetector(
                      onScaleStart: (_) => startVisible = visible,
                      onScaleUpdate: onScale,
                      child: SizedBox(
                        width: double.infinity,
                        height: double.infinity,
                        child: candles.isEmpty
                            ? const Center(
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : CustomPaint(
                                painter: _TvPainter(candles, times, visible,
                                    offset, position, last, tf)),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 4),
                _tfRow(),
                const SizedBox(height: 10),
                Row(children: [_lsBtn('Long', true), _lsBtn('Short', false)]),
                const SizedBox(height: 12),
              ]);
        },
      );
}

class _TvPainter extends CustomPainter {
  final List<List<double>> data;
  final List<int> times;
  final double visible, offset, last;
  final Pos? position;
  final String tf;
  _TvPainter(this.data, this.times, this.visible, this.offset, this.position,
      this.last, this.tf);

  static const _mon = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  void label(Canvas canvas, String t, Offset o, Color col,
      {Color? back, double fs = 12, FontWeight fw = FontWeight.w500}) {
    final tp = TextPainter(
        text: TextSpan(
            text: t,
            style: TextStyle(color: col, fontSize: fs, fontWeight: fw)),
        textDirection: TextDirection.ltr)
      ..layout();
    if (back != null) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(o.dx - 5, o.dy - 2, tp.width + 10, tp.height + 4),
              const Radius.circular(5)),
          Paint()..color = back);
    }
    tp.paint(canvas, o);
  }

  double textW(String t, double fs) {
    final tp = TextPainter(
        text: TextSpan(text: t, style: TextStyle(fontSize: fs)),
        textDirection: TextDirection.ltr)
      ..layout();
    return tp.width;
  }

  void dashed(Canvas canvas, double y, double w, Paint paint) {
    for (double x = 0; x < w; x += 9) {
      canvas.drawLine(Offset(x, y), Offset(x + 4.5, y), paint);
    }
  }

  String ax(double v, double step) {
    if (v >= 10000 && step >= 100) return '${(v / 1000).toStringAsFixed(1)}K';
    return fmtNum(v);
  }

  String tlabel(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int x) => x.toString().padLeft(2, '0');
    if (tf == '1d') return '${d.day} ${_mon[d.month - 1]}';
    if (d.hour == 0 && d.minute == 0) return '${d.day}';
    return '${two(d.hour)}:${two(d.minute)}';
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    const bottom = 24.0, right = 6.0;
    final w = size.width - right;
    final h = size.height - bottom;
    final n = min(max(visible.round(), 5), data.length);
    final end = min(max(data.length - offset.round(), n), data.length);
    final begin = end - n;
    final view = data.sublist(begin, end);
    var hi = view.map((c) => c[1]).reduce(max);
    var lo = view.map((c) => c[2]).reduce(min);
    final pad = (hi - lo) * 0.12;
    hi += pad;
    lo -= pad;
    final range = hi == lo ? 1.0 : hi - lo;
    double y(double v) => (hi - v) / range * h;

    // y axis labels (left, inside chart)
    final stepV = range / 4;
    for (var i = 1; i <= 3; i++) {
      final v = hi - range * i / 4;
      label(canvas, ax(v, stepV), Offset(6, y(v) - 7), Colors.grey, fs: 12);
    }

    // candles
    final step = w / n;
    for (var i = 0; i < view.length; i++) {
      final c = view[i];
      final x = i * step + step / 2;
      final col = c[3] >= c[0] ? _up : _dn;
      final paint = Paint()
        ..color = col
        ..strokeWidth = 1.4;
      canvas.drawLine(Offset(x, y(c[1])), Offset(x, y(c[2])), paint);
      final top = y(max(c[0], c[3]));
      var bot = y(min(c[0], c[3]));
      if (bot - top < 1.2) bot = top + 1.2;
      canvas.drawRect(
          Rect.fromLTRB(x - step * .36, top, x + step * .36, bot), paint);
    }

    // x axis labels
    if (times.length == data.length) {
      final cnt = n >= 40 ? 4 : 3;
      for (var k = 0; k < cnt; k++) {
        final idx = ((view.length - 1) * (k + 0.5) / cnt).round();
        final t = tlabel(times[begin + idx]);
        final x = idx * step + step / 2;
        label(canvas, t, Offset(x - textW(t, 12) / 2, h + 5), Colors.grey,
            fs: 12);
      }
    }

    // last price line + tag
    if (last >= lo && last <= hi) {
      final col = view.last[3] >= view.last[0] ? _up : _dn;
      dashed(canvas, y(last), w,
          Paint()
            ..color = col.withOpacity(0.8)
            ..strokeWidth = 1);
      final t = fmtNum(last);
      final tw = textW(t, 12) + 10;
      label(canvas, t, Offset(size.width - tw - 2, y(last) - 8), Colors.white,
          back: col, fw: FontWeight.w700);
    }

    // open position lines
    final ps = position;
    if (ps != null) {
      final isLong = ps.qty > 0;
      final profit = (last - ps.entry) * ps.qty;
      final pct = ps.margin == 0 ? 0.0 : profit / ps.margin * 100;
      final dir = isLong ? 1.0 : -1.0;
      final liq = ps.entry - dir * 0.9 * ps.margin / ps.qty.abs();
      if (ps.entry >= lo && ps.entry <= hi) {
        dashed(canvas, y(ps.entry), w,
            Paint()
              ..color = gold
              ..strokeWidth = 1.4);
        final tag =
            '${isLong ? 'LONG' : 'SHORT'} ${ps.lev}x  ${profit < 0 ? '-' : '+'}\$${profit.abs().toStringAsFixed(2)} (${pct.toStringAsFixed(1)}%)';
        label(canvas, tag, Offset(46, y(ps.entry) - 24), Colors.white,
            back: profit < 0 ? _dn : _up, fs: 11, fw: FontWeight.w700);
      }
      void line(double? v, String t, Color col) {
        if (v == null || v < lo || v > hi) return;
        dashed(canvas, y(v), w,
            Paint()
              ..color = col
              ..strokeWidth = 1.2);
        label(canvas, '$t ${fmtNum(v)}', Offset(46, y(v) + 3), Colors.white,
            back: col, fs: 11, fw: FontWeight.w700);
      }

      line(ps.sl, 'SL', _dn);
      line(ps.tp, 'TP', _up);
      line(liq, 'LIQ', Colors.orange);
    }
  }

  @override
  bool shouldRepaint(_TvPainter old) => true;
}
