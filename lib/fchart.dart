import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'market_http.dart' as http;
import 'market_data.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';
import 'fcore.dart';
import 'fpaint.dart';
import 'trade_perp.dart';

const _types = {
  'candle': 'Candles',
  'bars': 'Bars',
  'line': 'Line',
  'area': 'Area',
  'ha': 'Heikin Ashi',
};

const _hints = {
  'trend': 'Ungli se kheench kar trend line banao',
  'rect': 'Ungli se kheench kar rectangle banao',
  'fib': 'Ungli se kheench kar Fib banao (upar se neeche ya neeche se upar)',
  'hline': 'Jahan line chahiye wahan tap karo',
};

class FullChartPage extends StatefulWidget {
  final String symbol;
  const FullChartPage(this.symbol, {super.key});
  @override
  State<FullChartPage> createState() => _FullChartState();
}

class _FullChartState extends State<FullChartPage> {
  late String sym;
  String tf = '15m';
  List<Candle> candles = [];
  double visible = 70, offset = 0, startVisible = 70;
  double vz = 1.0, vc = 0.0, _startVz = 1.0;
  String _zone = 'body';
  Offset _startPt = Offset.zero;
  String type = 'candle';
  bool vol = true, ma = false, ema = false, bb = false, rsi = false, macd = false;
  String tool = 'cursor';
  Drawing? draft;
  List<Drawing> drawings = [];
  final List<Drawing> redo = [];
  Offset? cross;
  bool landscape = true;
  Size _size = Size.zero;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    sym = widget.symbol;
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _loadDrawings();
    _fetch(full: true);
    timer = Timer.periodic(const Duration(seconds: 3), (_) => _fetch());
  }

  @override
  void dispose() {
    timer?.cancel();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ---------- data ----------

  Future<void> _fetch({bool full = false}) async {
    final s = sym, t = tf;
    final lim = (full || candles.isEmpty) ? 500 : 3;
    try {
      final r = await http.get(Uri.https(host, '/api/v3/klines',
          {'symbol': s, 'interval': t, 'limit': '$lim'}));
      if (r.statusCode != 200 || !mounted || s != sym || t != tf) return;
      final fresh = [
        for (final k in jsonDecode(r.body))
          Candle(
              (k[0] as num).toDouble(),
              double.parse(k[1]),
              double.parse(k[2]),
              double.parse(k[3]),
              double.parse(k[4]),
              double.parse(k[5]))
      ];
      setState(() {
        if (lim > 10) {
          candles = fresh;
        } else {
          for (final c in fresh) {
            var j = candles.length - 1;
            while (j >= 0 && candles[j].t > c.t) {
              j--;
            }
            if (j >= 0 && candles[j].t == c.t) {
              candles[j] = c;
            } else if (j == candles.length - 1) {
              candles.add(c);
            }
          }
        }
      });
    } catch (_) {}
  }

  Future<void> _loadDrawings() async {
    final s = sym;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('drawings_v1');
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final l = m[s];
      if (l is List && mounted && s == sym) {
        setState(() =>
            drawings = [for (final e in l) Drawing.fromJson(e as List)]);
      }
    } catch (_) {}
  }

  Future<void> _saveDrawings() async {
    final s = sym;
    final list = [for (final d in drawings) d.toJson()];
    final p = await SharedPreferences.getInstance();
    Map<String, dynamic> m = {};
    final raw = p.getString('drawings_v1');
    if (raw != null) {
      try {
        m = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {}
    }
    m[s] = list;
    await p.setString('drawings_v1', jsonEncode(m));
  }

  void _setSym(String s) {
    _saveDrawings();
    setState(() {
      sym = s;
      candles = [];
      drawings = [];
      redo.clear();
      draft = null;
      cross = null;
      offset = 0;
      vz = 1.0;
      vc = 0.0;
    });
    _loadDrawings();
    _fetch(full: true);
  }

  List<Candle> get _shown => type == 'ha' ? heikin(candles) : candles;
  int get _subs => (rsi ? 1 : 0) + (macd ? 1 : 0);
  Geo _geo() => Geo(_size, _shown, visible, offset, _subs,
      vz: vz,
      vc: vc,
      anchor: store.price[sym] ?? (candles.isNotEmpty ? candles.last.c : null));

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  // ---------- gestures ----------

  void _beginDraw(Offset pos) {
    if (candles.isEmpty || _size.width < 120) return;
    final g = _geo();
    if (pos.dx > g.w || pos.dy > g.mainH) return;
    final t = g.timeOfIdx(g.idxOf(pos.dx));
    final p = g.pOf(pos.dy);
    setState(() => draft = Drawing(tool, t, p));
  }

  void _updateDraw(Offset pos) {
    final d = draft;
    if (d == null) return;
    final g = _geo();
    final x = min(max(pos.dx, 0.0), g.w), y = min(max(pos.dy, 0.0), g.mainH);
    setState(() {
      d.t2 = g.timeOfIdx(g.idxOf(x));
      d.p2 = g.pOf(y);
    });
  }

  void _endDraw() {
    final d = draft;
    if (d == null) return;
    final moved = (d.t1 - d.t2).abs() > 0 || (d.p1 - d.p2).abs() > 0;
    setState(() {
      if (moved) {
        drawings.add(d);
        redo.clear();
      }
      draft = null;
      tool = 'cursor';
    });
    if (moved) _saveDrawings();
  }

  void _onScaleStart(ScaleStartDetails d) {
    startVisible = visible;
    _startVz = vz;
    _startPt = d.localFocalPoint;
    _zone = 'body';
    if (d.pointerCount == 1 && _size.width > 120) {
      if (d.localFocalPoint.dx > _size.width - Geo.axisW - 18) {
        _zone = 'price';
      } else if (d.localFocalPoint.dy > _size.height - Geo.timeH - 14) {
        _zone = 'time';
      }
    }
    if (_zone == 'body' && tool != 'cursor' && tool != 'hline' && d.pointerCount == 1) {
      _beginDraw(d.localFocalPoint);
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (draft != null) {
      _updateDraw(d.localFocalPoint);
      return;
    }
    if (_size.width < 120 || candles.isEmpty) return;
    if (_zone == 'price') {
      final dy = d.localFocalPoint.dy - _startPt.dy;
      setState(() => vz = cl(_startVz * exp(-dy / 450), 0.2, 12.0));
      return;
    }
    if (_zone == 'time') {
      final dx = d.localFocalPoint.dx - _startPt.dx;
      setState(() => visible = cl(startVisible * exp(dx / 350), 12.0,
          max(15.0, candles.length.toDouble())));
      return;
    }
    if (tool != 'cursor' && d.pointerCount < 2) return;
    final g = _geo();
    setState(() {
      if (vz != 1.0 || vc != 0.0) {
        vc += d.focalPointDelta.dy / g.mainH / vz;
      }
      final maxVisible = max(15.0, candles.length.toDouble());
      if (d.scale != 1.0) {
        visible = cl(startVisible / d.scale, 15.0, maxVisible);
      }
      final step = g.w / visible;
      offset = cl(offset + d.focalPointDelta.dx / step, -visible * 0.4,
          max(0.0, candles.length - visible));
    });
  }

  void _onScaleEnd(ScaleEndDetails d) {
    if (draft != null) _endDraw();
  }

  void _onTapUp(TapUpDetails d) {
    if (_size.width > 120 && d.localPosition.dx > _size.width - Geo.axisW) {
      setState(() {
        vz = 1.0;
        vc = 0.0;
      });
      return;
    }
    if (tool == 'hline') {
      if (candles.isEmpty || _size.width < 120) return;
      final g = _geo();
      final pos = d.localPosition;
      if (pos.dx > g.w || pos.dy > g.mainH) return;
      setState(() {
        drawings.add(Drawing('hline', g.timeOfIdx(g.idxOf(pos.dx)), g.pOf(pos.dy)));
        redo.clear();
        tool = 'cursor';
      });
      _saveDrawings();
    } else if (cross != null) {
      setState(() => cross = null);
    }
  }

  void _undo() {
    if (drawings.isEmpty) return;
    setState(() => redo.add(drawings.removeLast()));
    _saveDrawings();
  }

  void _redo() {
    if (redo.isEmpty) return;
    setState(() => drawings.add(redo.removeLast()));
    _saveDrawings();
  }

  void _clearAll() {
    setState(() {
      drawings.clear();
      redo.clear();
    });
    _saveDrawings();
  }

  void _rotate() {
    landscape = !landscape;
    SystemChrome.setPreferredOrientations(landscape
        ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
        : [DeviceOrientation.portraitUp]);
    setState(() {});
  }

  // ---------- ui pieces ----------

  Widget _tfChip(String t) => GestureDetector(
        onTap: () {
          setState(() {
            tf = t;
            offset = 0;
            visible = 70;
            candles = [];
            cross = null;
          });
          _fetch(full: true);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
              color: t == tf ? const Color(0xFF2F8BFF) : Colors.transparent,
              borderRadius: BorderRadius.circular(8)),
          child: Text(t,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: t == tf ? Colors.white : const Color(0xFFB8C0D4))),
        ),
      );

  Widget _tradeBtn(String label, bool long, Color c) => Padding(
        padding: const EdgeInsets.only(left: 6),
        child: FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: c,
                minimumSize: const Size(64, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12)),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => PerpTradePage(sym, startLong: long))),
            child: Text(label)),
      );

  Widget _topBar(double price, double chg) => Container(
        height: 46,
        color: const Color(0xFF12151C),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context)),
            PopupMenuButton<String>(
              onSelected: _setSym,
              itemBuilder: (c) => [
                for (final s in coins) PopupMenuItem(value: s, child: Text(s)),
              ],
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(children: [
                    Text(quoteLabel(sym),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const Icon(Icons.arrow_drop_down),
                  ])),
            ),
            Text(priceText(price),
                style: TextStyle(
                    color: tone(chg),
                    fontWeight: FontWeight.bold,
                    fontSize: 15)),
            Text(' ${chg >= 0 ? '+' : ''}${chg.toStringAsFixed(2)}%',
                style: TextStyle(color: tone(chg), fontSize: 12)),
            const SizedBox(width: 10),
            for (final t in frames) _tfChip(t),
            PopupMenuButton<String>(
              icon: const Icon(Icons.bar_chart),
              onSelected: (v) => setState(() => type = v),
              itemBuilder: (c) => [
                for (final e in _types.entries)
                  PopupMenuItem(value: e.key, child: Text(e.value)),
              ],
            ),
            IconButton(
                icon: const Icon(Icons.functions), onPressed: _indicatorSheet),
            IconButton(
                icon: const Icon(Icons.screen_rotation), onPressed: _rotate),
            const SizedBox(width: 6),
            _tradeBtn('SELL', false, red),
            _tradeBtn('BUY', true, green),
            const SizedBox(width: 10),
          ]),
        ),
      );

  Widget _toolBtn(IconData icon, bool on, VoidCallback f) => InkWell(
      onTap: f,
      child: Container(
          width: 38,
          height: 36,
          alignment: Alignment.center,
          child: Icon(icon,
              size: 21,
              color: on ? const Color(0xFF2F8BFF) : const Color(0xFFD5DAE8))));

  Widget _tools() => Container(
        width: 38,
        decoration: BoxDecoration(
            color: const Color(0xE6151A24),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0x33FFFFFF))),
        child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              _toolBtn(Icons.touch_app_outlined, tool == 'cursor',
                  () => setState(() {
                        tool = 'cursor';
                        draft = null;
                      })),
              _toolBtn(Icons.show_chart, tool == 'trend',
                  () => setState(() => tool = 'trend')),
              _toolBtn(Icons.horizontal_rule, tool == 'hline',
                  () => setState(() => tool = 'hline')),
              _toolBtn(Icons.crop_square, tool == 'rect',
                  () => setState(() => tool = 'rect')),
              _toolBtn(Icons.format_line_spacing, tool == 'fib',
                  () => setState(() => tool = 'fib')),
              _toolBtn(Icons.undo, false, _undo),
              _toolBtn(Icons.redo, false, _redo),
              _toolBtn(Icons.delete_outline, false, _clearAll),
            ]),
      );

  Widget _posChip(Pos p) {
    final g = store.pnl(sym);
    return Container(
      padding: const EdgeInsets.only(left: 10, right: 4),
      decoration: BoxDecoration(
          color: const Color(0xE6151A24),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0x33FFFFFF))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('${p.qty > 0 ? 'LONG' : 'SHORT'} ${p.lev}x',
            style: TextStyle(
                color: p.qty > 0 ? green : red,
                fontWeight: FontWeight.bold,
                fontSize: 12)),
        const SizedBox(width: 8),
        Text(money(g),
            style: TextStyle(
                color: tone(g), fontWeight: FontWeight.bold, fontSize: 12)),
        TextButton(
            onPressed: () => _snack(store.closePosition(sym)),
            child: const Text('Close', style: TextStyle(fontSize: 12))),
      ]),
    );
  }

  void _indicatorSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151A24),
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(builder: (c, setS) {
        Widget sw(String t, bool v, ValueChanged<bool> f) => SwitchListTile(
            dense: true,
            title: Text(t),
            value: v,
            onChanged: (x) {
              setState(() => f(x));
              setS(() {});
            });
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(c).size.height * 0.85),
            child: ListView(shrinkWrap: true, children: [
              sw('Volume', vol, (x) => vol = x),
              sw('MA (20)', ma, (x) => ma = x),
              sw('EMA (50)', ema, (x) => ema = x),
              sw('Bollinger Bands (20, 2)', bb, (x) => bb = x),
              sw('RSI (14)', rsi, (x) => rsi = x),
              sw('MACD (12, 26, 9)', macd, (x) => macd = x),
            ]),
          ),
        );
      }),
    );
  }

  Future<void> _tradeDialog(bool long) async {
    final qty = TextEditingController();
    final sl = TextEditingController();
    final tp = TextEditingController();
    var lev = 10;
    await showDialog<void>(
      context: context,
      builder: (dc) => StatefulBuilder(
        builder: (dc, setD) => AlertDialog(
          title: Text('${long ? 'BUY / LONG' : 'SELL / SHORT'}  ${name(sym)}'),
          content: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'Bhav ${priceText(store.price[sym] ?? 0)}   Cash ${money(store.cash)}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, children: [
                    for (final l in levs)
                      ChoiceChip(
                          label: Text('${l}x'),
                          selected: l == lev,
                          onSelected: (_) => setD(() => lev = l)),
                  ]),
                  TextField(
                      controller: qty,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Quantity (coin)')),
                  Row(children: [
                    Expanded(
                        child: TextField(
                            controller: sl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Stop-loss'))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: TextField(
                            controller: tp,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Target'))),
                  ]),
                ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dc),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: long ? green : red),
              onPressed: () {
                final q = double.tryParse(qty.text.trim()) ?? 0;
                final msg = store.open(sym, long, q, lev,
                    double.tryParse(sl.text.trim()),
                    double.tryParse(tp.text.trim()));
                Navigator.pop(dc);
                _snack(msg);
              },
              child: Text(long ? 'BUY' : 'SELL'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF050507),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final live = store.price[sym] ??
                  (candles.isNotEmpty ? candles.last.c : 0.0);
              final chg = store.change[sym] ?? 0.0;
              final pos = store.pos[sym];
              return Column(children: [
                _topBar(live, chg),
                Expanded(
                  child: Stack(children: [
                    Positioned.fill(
                      child: LayoutBuilder(builder: (context, cons) {
                        _size = Size(cons.maxWidth, cons.maxHeight);
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onScaleStart: _onScaleStart,
                          onScaleUpdate: _onScaleUpdate,
                          onScaleEnd: _onScaleEnd,
                          onTapUp: _onTapUp,
                          onLongPressStart: (d) =>
                              setState(() => cross = d.localPosition),
                          onLongPressMoveUpdate: (d) =>
                              setState(() => cross = d.localPosition),
                          child: CustomPaint(
                            size: _size,
                            painter: FChartPainter(
                              data: _shown,
                              type: type,
                              symbol: name(sym),
                              visible: visible,
                              offset: offset,
                              last: live,
                              vol: vol,
                              ma: ma,
                              ema: ema,
                              bb: bb,
                              rsi: rsi,
                              macd: macd,
                              drawings: drawings,
                              draft: draft,
                              cross: cross,
                              position: pos,
                              vz: vz,
                              vc: vc,
                              orders: [
                                for (final o in store.orders)
                                  if (o.sym == sym) o
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                    Positioned(
                      left: 4,
                      top: 36,
                      child: ConstrainedBox(
                          constraints: BoxConstraints(
                              maxHeight: max(120.0, _size.height - 44)),
                          child: _tools()),
                    ),
                    if (pos != null)
                      Positioned(left: 52, top: 36, child: _posChip(pos)),
                    if (_hints[tool] != null)
                      Positioned(
                        bottom: 34,
                        left: 0,
                        right: 62,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                                color: const Color(0xE62F8BFF),
                                borderRadius: BorderRadius.circular(10)),
                            child: Text(_hints[tool]!,
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ),
                  ]),
                ),
              ]);
            },
          ),
        ),
      );
}
