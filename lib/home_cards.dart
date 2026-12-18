import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';
import 'market_data.dart';
import 'tvchart.dart';

const _india = <String>[
  '^NSEI',
  '^NSEBANK',
  '^BSESN',
  '^CNXIT',
  'RELIANCE.NS',
  'TCS.NS',
  'HDFCBANK.NS',
  'INFY.NS',
  'SBIN.NS',
];

const _crypto = <String>[
  'BTCUSDT',
  'ETHUSDT',
  'SOLUSDT',
  'BNBUSDT',
  'XRPUSDT',
  'DOGEUSDT',
  'ADAUSDT',
  'LTCUSDT',
];

const _fx = <String>[
  'EURUSD=X',
  'GBPUSD=X',
  'USDJPY=X',
  'USDINR=X',
  'AUDUSD=X',
  'USDCAD=X',
  'USDCHF=X',
  'EURINR=X',
];

class AreaSpark extends CustomPainter {
  final List<double> data;
  final Color color;
  AreaSpark(this.data, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final lo = data.reduce(min), hi = data.reduce(max);
    final range = hi - lo == 0 ? 1.0 : hi - lo;
    final top = size.height * 0.42, bottom = size.height - 6;
    double y(double v) => bottom - (v - lo) / range * (bottom - top);
    final n = data.length;
    final pts = [
      for (var i = 0; i < n; i++)
        Offset(i / (n - 1) * size.width, y(data[i]))
    ];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < n; i++) {
      final a = pts[i - 1], b = pts[i];
      final mx = (a.dx + b.dx) / 2;
      path.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    final shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withAlpha(110), color.withAlpha(0)])
        .createShader(Rect.fromLTWH(0, top, size.width, size.height - top));
    canvas.drawPath(fill, Paint()..shader = shader);
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(AreaSpark old) => true;
}

class HomeSections extends StatefulWidget {
  const HomeSections({super.key});
  @override
  State<HomeSections> createState() => _HomeSectionsState();
}

class _HomeSectionsState extends State<HomeSections> {
  @override
  void initState() {
    super.initState();
    market.start();
    market.focus([..._india, ..._crypto, ..._fx]);
  }

  Widget _card(BuildContext context, String s, double w) {
    final has = store.price.containsKey(s);
    final p = store.price[s] ?? 0.0;
    final c = store.change[s] ?? 0.0;
    final col = c >= 0 ? green : red;
    return GestureDetector(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => TvChartPage(s))),
      child: Container(
        width: w,
        height: 124,
        margin: const EdgeInsets.only(right: 12, bottom: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1B2236), Color(0xFF0D1220)]),
          border: Border.all(color: const Color(0x33FFFFFF)),
          boxShadow: const [
            BoxShadow(
                color: Color(0xAA000000), blurRadius: 12, offset: Offset(0, 7)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(children: [
            Positioned.fill(
                child: CustomPaint(
                    painter: AreaSpark(
                        store.spark[s] ?? const <double>[], col))),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(quoteLabel(s),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE8ECF8)))),
                      if (has) ...[
                        Icon(
                            c >= 0
                                ? Icons.arrow_drop_up
                                : Icons.arrow_drop_down,
                            color: col,
                            size: 20),
                        Text('${c >= 0 ? '+' : ''}${c.toStringAsFixed(2)}%',
                            style: TextStyle(
                                color: col,
                                fontSize: 12,
                                fontWeight: FontWeight.bold)),
                      ],
                    ]),
                    const Spacer(),
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(has ? fmtPrice(s, p) : '--',
                            style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Colors.white))),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _row(
      BuildContext context, String title, Color tc, List<String> syms) {
    final w = MediaQuery.of(context).size.width * 0.43;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(2, 20, 0, 10),
          child: Text(title,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w700, color: tc))),
      SizedBox(
        height: 140,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          itemCount: syms.length,
          itemBuilder: (c, i) => _card(c, syms[i], w),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, market]),
        builder: (context, _) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _row(context, 'India market', const Color(0xFFE5484D), _india),
          _row(context, 'Crypto', const Color(0xFF4F9CFF), _crypto),
          _row(context, 'Forex', const Color(0xFFC084FC), _fx),
        ]),
      );
}
