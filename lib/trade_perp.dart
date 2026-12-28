import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'common.dart';
import 'market_data.dart';
import 'tvchart.dart';
import 'watch.dart';
import 'perp_widgets.dart';
import 'limit_ui.dart';

class PerpTradePage extends StatefulWidget {
  final String symbol;
  final bool startLong;
  final bool sheet;
  const PerpTradePage(this.symbol,
      {super.key, this.startLong = true, this.sheet = false});
  @override
  State<PerpTradePage> createState() => _PerpState();
}

class _PerpState extends State<PerpTradePage> {
  late String sym;
  bool long = true;
  int lev = 10;
  bool tpsl = false;
  bool isLimit = false;
  final limCtl = TextEditingController();
  bool info = false;
  int tabIx = 0;
  final qtyCtl = TextEditingController();
  final slCtl = TextEditingController();
  final tpCtl = TextEditingController();
  List<List<double>> asks = [];
  List<List<double>> bids = [];
  Timer? timer;
  int _t = 0;

  Inst? get inst => instOf(sym);
  String get cat => inst?.cat ?? 'crypto';
  double get px => store.price[sym] ?? 0.0;

  @override
  void initState() {
    super.initState();
    sym = widget.symbol;
    long = widget.startLong;
    market.start();
    market.quoteNow(sym);
    Future.microtask(_depth);
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _t++;
      if (_t % 2 == 0) _depth();
      if (_t % 6 == 0) market.quoteNow(sym);
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    qtyCtl.dispose();
    slCtl.dispose();
    tpCtl.dispose();
    limCtl.dispose();
    super.dispose();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  // ---------- data ----------

  Future<void> _depth() async {
    final s = sym;
    if (isYahoo(s)) {
      _fakeDepth();
      return;
    }
    try {
      final r = await http
          .get(Uri.https(host, '/api/v3/depth', {'symbol': s, 'limit': '10'}))
          .timeout(const Duration(seconds: 6));
      if (r.statusCode != 200 || !mounted || s != sym) return;
      final d = jsonDecode(r.body);
      setState(() {
        asks = [
          for (final a in (d['asks'] as List).take(6))
            [double.parse(a[0]), double.parse(a[1])]
        ];
        bids = [
          for (final b in (d['bids'] as List).take(6))
            [double.parse(b[0]), double.parse(b[1])]
        ];
      });
    } catch (_) {}
  }

  void _fakeDepth() {
    final p = px;
    if (p <= 0 || !mounted) return;
    final tick = p * 0.0001;
    setState(() {
      asks = [
        for (var i = 0; i < 6; i++)
          [p + tick * (i + 1), (120 + ((i * 37 + p.floor()) % 90)).toDouble()]
      ];
      bids = [
        for (var i = 0; i < 6; i++)
          [p - tick * (i + 1), (110 + ((i * 53 + p.floor()) % 95)).toDouble()]
      ];
    });
  }

  void _setSym(String s) {
    setState(() {
      sym = s;
      limCtl.clear();
      asks = [];
      bids = [];
    });
    market.quoteNow(s);
    _depth();
  }

  // ---------- helpers ----------

  int _dec() {
    final p = px;
    if (cat == 'crypto') {
      return p >= 1000 ? 4 : (p >= 10 ? 3 : (p >= 1 ? 2 : 0));
    }
    if (cat == 'in' && inst?.group == 'Indices') return 2;
    return 0;
  }

  String _unit() => cat == 'crypto'
      ? name(sym)
      : (cat == 'fx' ? 'units' : (inst?.group == 'Indices' ? 'pts' : 'qty'));

  String _sz(double v) =>
      cat == 'crypto' ? v.toStringAsFixed(3) : v.toStringAsFixed(0);

  void _fill(double f) {
    final p = (isLimit ? double.tryParse(limCtl.text.trim()) : null) ?? px;
    if (p <= 0) return;
    final maxNotional = store.cash / (1 / lev + fee);
    final dec = _dec();
    final m = pow(10, dec).toDouble();
    final q = (maxNotional / p * f * m).floor() / m;
    setState(() => qtyCtl.text = q <= 0 ? '' : q.toStringAsFixed(dec));
  }

  String _countdown() {
    final n = DateTime.now().toUtc();
    final next = DateTime.utc(n.year, n.month, n.day, (n.hour ~/ 8 + 1) * 8);
    final d = next.difference(n);
    String t(int v) => v.toString().padLeft(2, '0');
    return '${t(d.inHours)}:${t(d.inMinutes % 60)}:${t(d.inSeconds % 60)}';
  }

  void _openChart() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => TvChartPage(sym)));

  void _pickSym() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: pPanel,
      builder: (c) => SymPicker(cat, (s) {
        Navigator.pop(c);
        _setSym(s);
      }),
    );
  }

  void _infoSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: pPanel,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(quoteLabel(sym),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text('Category: ${inst?.group ?? 'Crypto'}'),
                Text(
                    'Bhav: ${isYahoo(sym) ? 'Yahoo Finance (late ho sakta hai)' : 'Binance (live)'}'),
                const SizedBox(height: 8),
                const Text(
                    'Ye paper trading hai: nakli paisa, asli bhav. Fee 0.03%, funding nahi lagta.',
                    style: TextStyle(color: pSoft)),
              ]),
        ),
      ),
    );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    final q = double.tryParse(qtyCtl.text.trim()) ?? 0.0;
    if (px <= 0) {
      _snack('Bhav abhi aaya nahi, thoda ruko');
      return;
    }
    final sl = tpsl ? double.tryParse(slCtl.text.trim()) : null;
    final tp = tpsl ? double.tryParse(tpCtl.text.trim()) : null;
    if (isLimit) {
      final lp = double.tryParse(limCtl.text.trim()) ?? 0.0;
      final nb = store.orders.length;
      _snack(store.placeLimit(sym, long, q, lev, lp, sl, tp));
      setState(() => tabIx = 1);
      if (widget.sheet && store.orders.length != nb && mounted) {
        Navigator.pop(context);
      }
      return;
    }
    final before = store.pos[sym]?.qty ?? 0.0;
    final msg = store.open(sym, long, q, lev, sl, tp);
    _snack(msg);
    setState(() => tabIx = 0);
    if (widget.sheet && (store.pos[sym]?.qty ?? 0.0) != before && mounted) {
      Navigator.pop(context);
    }
  }

  // ---------- top ----------

  List<String> _chips() {
    final base = List<String>.from(pQuick[cat] ?? const <String>[]);
    if (!base.contains(sym)) base.insert(0, sym);
    return base;
  }

  Widget _chip(String s) {
    final on = s == sym;
    final c = store.change[s] ?? 0.0;
    final i = instOf(s);
    final label = (i == null || i.cat == 'crypto') ? name(s) : i.title;
    return GestureDetector(
      onTap: () => _setSym(s),
      child: Container(
        margin: const EdgeInsets.only(right: 5, top: 7, bottom: 7),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: on ? const Color(0xFF2A2E39) : const Color(0xFF181B22),
            borderRadius: BorderRadius.circular(5)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label,
              style: TextStyle(
                  color: on ? Colors.white : pSoft,
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
          const SizedBox(width: 6),
          Text('${c.toStringAsFixed(2)}%',
              style: TextStyle(color: tone(c), fontSize: 12.5)),
        ]),
      ),
    );
  }

  Widget _strip() => SizedBox(
        height: 48,
        child: Row(children: [
          IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context)),
          Expanded(
              child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [for (final s in _chips()) _chip(s)])),
        ]),
      );

  Widget _header() {
    final c = store.change[sym] ?? 0.0;
    final starOn = wstore.has(sym);
    final sub = cat == 'crypto'
        ? '${inst?.sub ?? 'Crypto'} Perpetual'
        : (inst?.sub ?? '');
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 14, 8),
      child: Row(children: [
        IconButton(
          icon: Icon(starOn ? Icons.star : Icons.star_border,
              color: pOrange, size: 30),
          onPressed: () {
            wstore.toggle(sym);
            setState(() {});
            _snack(starOn
                ? 'Watchlist se hata diya'
                : 'Watchlist me jod diya');
          },
        ),
        Expanded(
          child: GestureDetector(
            onTap: _pickSym,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                    child: Text(quoteLabel(sym),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800))),
                const Icon(Icons.arrow_drop_down, color: pOrange, size: 28),
              ]),
              Text(sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: pSoft, fontSize: 14)),
            ]),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text(px > 0 ? fmtPrice(sym, px) : '--',
                style: TextStyle(
                    color: tone(c), fontSize: 22, fontWeight: FontWeight.w700)),
            Icon(c >= 0 ? Icons.arrow_upward : Icons.arrow_downward,
                color: tone(c), size: 18),
          ]),
          Text('${c >= 0 ? '+' : ''}${c.toStringAsFixed(2)}%',
              style: TextStyle(color: tone(c), fontSize: 15)),
        ]),
      ]),
    );
  }

  Widget _stats() {
    final c = store.change[sym] ?? 0.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 4, 6),
      child: Row(children: [
        pKv('24h Chg', '${c >= 0 ? '+' : ''}${c.toStringAsFixed(2)}%', tone(c)),
        const SizedBox(width: 24),
        pKv('Avbl.', money(store.cash)),
        const Spacer(),
        IconButton(
            icon: const Icon(Icons.info_outline, color: pSoft),
            onPressed: _infoSheet),
        IconButton(
            icon: const Icon(Icons.show_chart, color: pSoft),
            onPressed: _openChart),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: pSoft),
          color: pPanel,
          onSelected: (v) {
            if (v == 'wl') {
              wstore.toggle(sym);
              setState(() {});
            } else {
              _openChart();
            }
          },
          itemBuilder: (c) => [
            PopupMenuItem(
                value: 'wl',
                child: Text(wstore.has(sym)
                    ? 'Watchlist se hatao'
                    : 'Watchlist me jodo')),
            const PopupMenuItem(value: 'ch', child: Text('Chart kholo')),
          ],
        ),
      ]),
    );
  }

  Widget _funding() => Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Funding (8h) / Countdown',
            style: TextStyle(
                color: pSoft,
                fontSize: 13,
                decoration: TextDecoration.underline,
                decorationStyle: TextDecorationStyle.dashed)),
        const SizedBox(height: 2),
        Text('0.0000% / ${_countdown()}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ]));

  // ---------- leverage ----------

  Widget _levBox(int v) {
    final on = lev == v;
    return GestureDetector(
      onTap: () => setState(() => lev = on ? 50 : v),
      child: Container(
        width: 54,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: on ? pOrange : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: on ? pOrange : const Color(0xFF3A3F4B))),
        child: Text('${v}x',
            style: TextStyle(
                color: on ? Colors.black : Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14)),
      ),
    );
  }

  Widget _levCard() {
    final high = lev > 50;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
      decoration: BoxDecoration(
          color: pPanel,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: pLine)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('Leverage', style: TextStyle(color: pSoft, fontSize: 14)),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
                color: pOrange.withAlpha(40),
                borderRadius: BorderRadius.circular(6)),
            child: Text('${lev}x',
                style: const TextStyle(
                    color: pOrange, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
          const Spacer(),
          if (lev >= 100)
            const Text('Bahut risky!',
                style: TextStyle(color: Color(0xFFEF4444), fontSize: 12)),
        ]),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 9),
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 18),
                  activeTrackColor:
                      high ? const Color(0xFF3A3F4B) : pOrange,
                  inactiveTrackColor: const Color(0xFF2E3340),
                  thumbColor: high ? const Color(0xFF6B7385) : pOrange,
                ),
                child: Slider(
                  min: 1,
                  max: 50,
                  divisions: 49,
                  value: high ? 50.0 : lev.toDouble(),
                  label: '${lev}x',
                  onChanged: (v) => setState(() => lev = v.round()),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Row(children: [
                  Text('1x', style: TextStyle(color: pSoft, fontSize: 12)),
                  Spacer(),
                  Text('50x', style: TextStyle(color: pSoft, fontSize: 12)),
                ]),
              ),
            ]),
          ),
          const SizedBox(width: 6),
          Padding(padding: const EdgeInsets.only(top: 7), child: _levBox(200)),
          const SizedBox(width: 6),
                    Padding(padding: const EdgeInsets.only(top: 7), child: _levBox(500)),
          const SizedBox(width: 6),
          Padding(padding: const EdgeInsets.only(top: 7), child: _levBox(1000)),
        ]),
      ]),
    );
  }

  // ---------- order book ----------

  Widget _book() {
    final p = px;
    final c = store.change[sym] ?? 0.0;
    final a = asks.take(6).toList().reversed.toList();
    final b = bids.take(6).toList();
    var mx = 1e-9;
    for (final x in [...a, ...b]) {
      if (x[1] > mx) mx = x[1];
    }
    final bestBid = bids.isNotEmpty ? bids.first[0] : p;
    final bestAsk = asks.isNotEmpty ? asks.first[0] : p;
    final ccy = cat == 'crypto' ? '(USD)' : (cat == 'in' ? '(INR)' : '');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Price$ccy', style: const TextStyle(color: pSoft, fontSize: 12.5)),
        const Spacer(),
        Text('Size(${_unit()})',
            style: const TextStyle(color: pSoft, fontSize: 12.5)),
      ]),
      const SizedBox(height: 4),
      for (final x in a)
        pBookRow(priceText(x[0]), _sz(x[1]), red, cl(x[1] / mx, 0.06, 1.0)),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(p > 0 ? priceText(p) : '--',
            style: TextStyle(
                color: tone(c), fontSize: 22, fontWeight: FontWeight.w700)),
      ),
      Wrap(spacing: 10, children: [
        Text('B ${priceText(bestBid)}',
            style: const TextStyle(color: pSoft, fontSize: 12)),
        Text('A ${priceText(bestAsk)}',
            style: const TextStyle(color: pSoft, fontSize: 12)),
      ]),
      const SizedBox(height: 6),
      for (final x in b)
        pBookRow(priceText(x[0]), _sz(x[1]), green, cl(x[1] / mx, 0.06, 1.0)),
      if (isYahoo(sym))
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('Indicative depth (paper)',
              style: TextStyle(color: pSoft, fontSize: 11)),
        ),
    ]);
  }

  // ---------- order panel ----------

  Widget _lsBtn(String t, bool isLong) {
    final on = long == isLong;
    final c = isLong ? green : red;
    return GestureDetector(
      onTap: () => setState(() => long = isLong),
      child: Container(
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: on ? c.withAlpha(45) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
                color: on ? c : Colors.transparent, width: 1.6)),
        child: Text(t,
            style: TextStyle(
                color: on ? c : pSoft,
                fontSize: 16,
                fontWeight: FontWeight.w600)),
      ),
    );
  }

  BoxDecoration _box() => widget.sheet
      ? BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A1D25), Color(0xFF111318)]),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF2A2F3B)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x99000000), blurRadius: 8, offset: Offset(0, 4)),
            BoxShadow(
                color: Color(0x0FFFFFFF), blurRadius: 0, offset: Offset(0, -1)),
          ])
      : BoxDecoration(
          color: pPanel,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: pLine));

  Widget _qtyBox() => Container(
        decoration: _box(),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 0),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: qtyCtl,
                  onChanged: (_) => setState(() {}),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(fontSize: 17),
                  decoration: const InputDecoration(
                      hintText: 'Qty',
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 13)),
                ),
              ),
              Text(_unit(),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ]),
          ),
          const Divider(height: 1, color: pLine),
          Row(children: [
            for (final f in [0.25, 0.5, 0.75, 1.0])
              Expanded(
                child: InkWell(
                  onTap: () => _fill(f),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Center(
                        child: Text('${(f * 100).round()}%',
                            style: const TextStyle(color: pSoft, fontSize: 14))),
                  ),
                ),
              ),
          ]),
        ]),
      );

  Widget _tpslBox() => Container(
        decoration: _box(),
        child: Column(children: [
          InkWell(
            onTap: () => setState(() => tpsl = !tpsl),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tpsl ? pOrange : Colors.transparent,
                      border: Border.all(
                          color: tpsl ? pOrange : pSoft, width: 2)),
                  child: tpsl
                      ? const Icon(Icons.check, size: 14, color: Colors.black)
                      : null,
                ),
                const SizedBox(width: 10),
                const Text('TP/SL', style: TextStyle(fontSize: 17)),
           ]),
            ),
          ),
          if (tpsl)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(children: [
                TextField(
                  controller: tpCtl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Take profit (TP)', isDense: true),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: slCtl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Stop loss (SL)', isDense: true),
                ),
              ]),
            ),
        ]),
      );

  Widget _panelCol() {
    final p = (isLimit ? double.tryParse(limCtl.text.trim()) : null) ?? px;
    final q = double.tryParse(qtyCtl.text.trim()) ?? 0.0;
    final notional = q * p;
    final margin = notional / lev;
    final feeAmt = notional * fee;
    final req = margin + feeAmt;
    final liqEst = long ? p * (1 - 0.9 / lev) : p * (1 + 0.9 / lev);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: const Color(0xFF14171D),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: pLine)),
        child: Row(children: [
          Expanded(child: _lsBtn('Long', true)),
          Expanded(child: _lsBtn('Short', false)),
        ]),
      ),
      const SizedBox(height: 10),
      orderTypeBar(
          isLimit: isLimit,
          ctl: limCtl,
          px: px,
          onChange: (v) => setState(() {
                isLimit = v;
                if (v && limCtl.text.isEmpty && px > 0) {
                  limCtl.text = priceText(px);
                }
              }),
          onText: () => setState(() {})),
      if (false)
        GestureDetector(
        onTap: () => _snack('Limit order jald aayega, abhi sirf Market'),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: _box(),
          child: const Row(children: [
            Text('Market', style: TextStyle(fontSize: 17)),
            Spacer(),
            Icon(Icons.arrow_drop_down, color: pSoft),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      _qtyBox(),
      const SizedBox(height: 10),
      _tpslBox(),
      const SizedBox(height: 12),
      Row(children: [
        const Text('Req. | Avbl.',
            style: TextStyle(color: pSoft, fontSize: 13)),
        const Spacer(),
        Flexible(
          child: Text(
              '${req.toStringAsFixed(2)} | ${store.cash.toStringAsFixed(2)} USD',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13)),
        ),
      ]),
      const SizedBox(height: 8),
      Container(
        width: double.infinity,
        height: 52,
        decoration: widget.sheet
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: long
                        ? const [Color(0xFF3DDC84), Color(0xFF16A34A)]
                        : const [Color(0xFFFF6B6B), Color(0xFFDC2626)]),
                boxShadow: [
                  BoxShadow(
                      color: (long ? green : red).withAlpha(110),
                      blurRadius: 16,
                      offset: const Offset(0, 6)),
                  const BoxShadow(
                      color: Color(0x66FFFFFF),
                      blurRadius: 0,
                      offset: Offset(0, -1)),
                ])
            : null,
        child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: widget.sheet ? Colors.transparent : (long ? green : red),
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(widget.sheet ? 14 : 6))),
          onPressed: _submit,
          child: Text(long ? 'Long' : 'Short',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
      ),
      if (!widget.sheet) GestureDetector(
        onTap: () => setState(() => info = !info),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            const Text('Order Info',
                style: TextStyle(color: pSoft, fontSize: 14)),
            Icon(info ? Icons.arrow_drop_down : Icons.arrow_right,
                color: pSoft),
          ]),
        ),
      ),
      if (info && !widget.sheet) ...[
        pInfoRow(isLimit ? 'Entry (limit)' : 'Entry (market)',
            p > 0 ? fmtPrice(sym, p) : '--'),
        pInfoRow('Notional', money(notional)),
        pInfoRow('Margin', money(margin)),
        pInfoRow('Fee', money(feeAmt)),
        pInfoRow('Liq (approx)', p > 0 ? priceText(liqEst) : '--'),
      ],
    ]);
  }

  // ---------- bottom tabs ----------

  Widget _tab(String t, int i) => GestureDetector(
        onTap: () => setState(() => tabIx = i),
        child: Container(
          margin: const EdgeInsets.only(right: 22),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
              border: Border(
                  bottom: BorderSide(
                      color: tabIx == i ? pOrange : Colors.transparent,
                      width: 2.4))),
          child: Text(t,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: tabIx == i ? Colors.white : const Color(0xFF9AA3B5))),
        ),
      );

  Widget _posCard(Pos p) {
    final g = store.pnl(sym);
    final pct = p.margin == 0 ? 0.0 : g / p.margin * 100;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: pPanel,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: pLine)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(quoteLabel(sym),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Text('${p.qty > 0 ? 'LONG' : 'SHORT'} ${p.lev}x',
                style: TextStyle(
                    color: p.qty > 0 ? green : red,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
            const Spacer(),
            Text('${money(g)} (${pct.toStringAsFixed(2)}%)',
                style: TextStyle(
                    color: tone(g), fontWeight: FontWeight.bold, fontSize: 15)),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 22, runSpacing: 10, children: [
            pKv('Size', p.qty.abs().toStringAsFixed(4)),
            pKv('Entry', priceText(p.entry)),
            pKv('Mark', px > 0 ? priceText(px) : '--'),
            pKv('Margin', money(p.margin)),
            pKv('Liq', priceText(store.liq(sym)), Colors.orange),
            pKv('SL', p.sl == null ? '-' : priceText(p.sl!), red),
            pKv('TP', p.tp == null ? '-' : priceText(p.tp!), green),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
                onPressed: () => _snack(store.closePosition(sym)),
                child: const Text('Close position')),
          ),
        ]),
      ),
    );
  }

  Widget _tabBody() {
    if (tabIx == 0) {
      final p = store.pos[sym];
      return p == null ? pEmpty('No open position') : _posCard(p);
    }
    if (tabIx == 1) {
      return ordersList(sym, (id) => _snack(store.cancelOrder(id)));
    }
    final hs = [
      for (final h in store.history)
        if (h.contains(name(sym))) h
    ];
    if (hs.isEmpty) return pEmpty('Abhi koi trade nahi');
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final h in hs.take(20))
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Text(h, style: const TextStyle(fontSize: 14))),
      ]),
    );
  }

  Widget _sheetBody() {
    final mq = MediaQuery.of(context);
    final land = mq.size.width > mq.size.height;
    return Container(
      constraints:
          BoxConstraints(maxHeight: mq.size.height * (land ? 0.96 : 0.5)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1B1E26), Color(0xFF0B0C10)]),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: const Border(
            top: BorderSide(color: Color(0x40FFFFFF), width: 1.2)),
        boxShadow: const [
          BoxShadow(color: Color(0xCC000000), blurRadius: 30, offset: Offset(0, -8)),
        ],
      ),
      child: Stack(children: [
        ListenableBuilder(
          listenable: Listenable.merge([store, market, wstore]),
          builder: (context, _) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(0, 0, 0, 14 + mq.padding.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(height: 46),
              _levCard(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _panelCol(),
              ),
            ]),
          ),
        ),
        Positioned(
          top: 8,
          right: 12,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF2B2F3A), Color(0xFF181B22)]),
                  border: Border.all(color: const Color(0x40FFFFFF)),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x99000000),
                        blurRadius: 6,
                        offset: Offset(0, 3))
                  ]),
              child: const Icon(Icons.close_rounded,
                  size: 20, color: Colors.white),
            ),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => widget.sheet
      ? Material(color: Colors.transparent, child: _sheetBody())
      : _pageBuild(context);

  Widget _pageBuild(BuildContext context) => Scaffold(
        backgroundColor: pBg,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([store, market, wstore]),
            builder: (context, _) => Column(children: [
              _strip(),
              Expanded(
                child: ListView(padding: EdgeInsets.zero, children: [
                  _header(),
                  _stats(),
                  if (cat == 'crypto') _funding(),
                  _levCard(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 9, child: _book()),
                          const SizedBox(width: 12),
                          Expanded(flex: 14, child: _panelCol()),
                        ]),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 14),
                    child: Row(children: [
                      _tab('Position', 0),
                      _tab('Open Orders (${store.orders.length})', 1),
                      _tab('History', 2),
                    ]),
                  ),
                  const Divider(height: 1, color: pLine),
                  _tabBody(),
                  const SizedBox(height: 30),
                ]),
              ),
            ]),
          ),
        ),
      );
}

Future<void> showTradeSheet(BuildContext context, String sym, bool long) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width >
                  MediaQuery.of(context).size.height
              ? MediaQuery.of(context).size.width * 0.5
              : MediaQuery.of(context).size.width),
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: PerpTradePage(sym, startLong: long, sheet: true),
      ),
    );
