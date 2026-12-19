import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';
import 'market_data.dart';
import 'logos.dart';
import 'tvchart.dart';

const _defIndia = <String>[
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

const _defCrypto = <String>[
  'BTCUSDT',
  'ETHUSDT',
  'SOLUSDT',
  'BNBUSDT',
  'XRPUSDT',
  'DOGEUSDT',
  'ADAUSDT',
  'LTCUSDT',
];

const _defFx = <String>[
  'EURUSD=X',
  'GBPUSD=X',
  'USDJPY=X',
  'USDINR=X',
  'AUDUSD=X',
  'USDCAD=X',
  'USDCHF=X',
  'EURINR=X',
];

class HomeRows extends ChangeNotifier {
  final Map<String, List<String>> rows = {
    'in': List<String>.from(_defIndia),
    'crypto': List<String>.from(_defCrypto),
    'fx': List<String>.from(_defFx),
  };
  bool loaded = false;

  List<String> get allSyms => [
        for (final l in rows.values)
          for (final s in l) s
      ];

  bool has(String cat, String s) => (rows[cat] ?? const <String>[]).contains(s);

  Future<void> load() async {
    loaded = true;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('home_rows_v1');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        for (final k in rows.keys.toList()) {
          final v = d[k];
          if (v is List) rows[k] = List<String>.from(v);
        }
      } catch (_) {}
    }
    market.focus(allSyms);
    notifyListeners();
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('home_rows_v1', jsonEncode(rows));
  }

  void toggle(String cat, String s) {
    final l = rows[cat];
    if (l == null) return;
    if (l.contains(s)) {
      l.remove(s);
    } else {
      l.add(s);
    }
    save();
    market.focus(allSyms);
    notifyListeners();
  }
}

final homeRows = HomeRows();

class AreaSpark extends CustomPainter {
  final List<double> data;
  final Color color;
  AreaSpark(this.data, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final lo = data.reduce(min), hi = data.reduce(max);
    final range = hi - lo == 0 ? 1.0 : hi - lo;
    final top = size.height * 0.40, bottom = size.height - 4;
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
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(AreaSpark old) => true;
}

class _Picker extends StatefulWidget {
  final String cat, title;
  const _Picker(this.cat, this.title);
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final list = [
      for (final i in catalog)
        if (i.cat == widget.cat &&
            (q.isEmpty ||
                i.title.toLowerCase().contains(q) ||
                i.sub.toLowerCase().contains(q) ||
                i.sym.toLowerCase().contains(q)))
          i
    ];
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
            child: Row(children: [
              Expanded(
                  child: Text('${widget.title} me jodo / hatao',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold))),
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done')),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                  hintText: 'Search...', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: homeRows,
              builder: (c, _) => ListView.builder(
                itemCount: list.length,
                itemBuilder: (c, k) {
                  final i = list[k];
                  final on = homeRows.has(widget.cat, i.sym);
                  return ListTile(
                    leading: instLogo(i, 18),
                    title: Text(i.title),
                    subtitle:
                        Text(i.sub, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Icon(
                        on ? Icons.check_circle : Icons.add_circle_outline,
                        color: on ? green : Colors.grey),
                    onTap: () => homeRows.toggle(widget.cat, i.sym),
                  );
                },
              ),
            ),
          ),
        ]),
      ),
    );
  }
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
    if (!homeRows.loaded) {
      homeRows.load();
    } else {
      market.focus(homeRows.allSyms);
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  void _picker(String cat, String title) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151A24),
      builder: (c) => _Picker(cat, title),
    );
  }

  Widget _card(String cat, String s, double w, double h) {
    final has = store.price.containsKey(s);
    final p = store.price[s] ?? 0.0;
    final c = store.change[s] ?? 0.0;
    final col = c >= 0 ? green : red;
    return GestureDetector(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => TvChartPage(s))),
      onLongPress: () {
        homeRows.toggle(cat, s);
        _snack('${instOf(s)?.title ?? s} hata diya');
      },
      child: Container(
        width: w,
        height: h,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1B2236), Color(0xFF0D1220)]),
          border: Border.all(color: const Color(0x33FFFFFF)),
          boxShadow: const [
            BoxShadow(
                color: Color(0xAA000000), blurRadius: 8, offset: Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(children: [
            Positioned.fill(
                child: CustomPaint(
                    painter:
                        AreaSpark(store.spark[s] ?? const <double>[], col))),
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 7, 9, 5),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(quoteLabel(s),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE8ECF8)))),
                      if (has) ...[
                        Icon(
                            c >= 0
                                ? Icons.arrow_drop_up
                                : Icons.arrow_drop_down,
                            color: col,
                            size: 16),
                        Text('${c >= 0 ? '+' : ''}${c.toStringAsFixed(2)}%',
                            style: TextStyle(
                                color: col,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold)),
                      ],
                    ]),
                    const Spacer(),
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(has ? fmtPrice(s, p) : '--',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white))),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _plus(String cat, String title, Color tc, double h) =>
      GestureDetector(
        onTap: () => _picker(cat, title),
        child: Container(
          width: h * 1.1,
          height: h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1B2236), Color(0xFF0D1220)]),
            border: Border.all(color: tc.withAlpha(170)),
          ),
          child: Center(
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: tc.withAlpha(50)),
              child: Icon(Icons.add, color: tc, size: 22),
            ),
          ),
        ),
      );

  Widget _row(String cat, String title, Color tc) {
    final sw = MediaQuery.of(context).size.width;
    final w = sw * 0.42, h = sw * 0.155;
    final syms = homeRows.rows[cat] ?? <String>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(2, 12, 0, 8),
          child: Text(title,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w700, color: tc))),
      SizedBox(
        height: h + 4,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: syms.length + 1,
          itemBuilder: (c, i) => i < syms.length
              ? _card(cat, syms[i], w, h)
              : _plus(cat, title, tc, h),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, market, homeRows]),
        builder: (context, _) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _row('in', 'India market', const Color(0xFFE5484D)),
          _row('crypto', 'Crypto', const Color(0xFF4F9CFF)),
          _row('fx', 'Forex', const Color(0xFFC084FC)),
        ]),
      );
}
