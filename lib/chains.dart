import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'common.dart';
import 'market_data.dart';
import 'watch.dart';
import 'trade_perp.dart';

const _rupee = '\u20b9';
const _gold = Color(0xFFF5C84C);
const _hs =
    TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w700);
const _mon = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec'
];

// ================= FUTURE CHAIN =================

class _Cx {
  final String sym;
  final double price, chg, vol;
  const _Cx(this.sym, this.price, this.chg, this.vol);
}

class FutureChain extends StatefulWidget {
  const FutureChain({super.key});
  @override
  State<FutureChain> createState() => _FutureChainState();
}

class _FutureChainState extends State<FutureChain> {
  String mk = 'in';
  String q = '';
  String sort = 'vol';
  String note = '';
  bool loading = false;
  List<_Cx> cx = [];
  Timer? timer;
  final ctl = TextEditingController();

  static const _skip = {
    'USDC',
    'FDUSD',
    'TUSD',
    'USDP',
    'BUSD',
    'DAI',
    'EUR',
    'AEUR',
    'USDE',
    'PYUSD',
    'XUSD',
    'USD1',
    'UST'
  };

  @override
  void initState() {
    super.initState();
    market.start();
    market.focus(_indiaSyms());
    timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mk == 'crypto') _loadCrypto();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    ctl.dispose();
    super.dispose();
  }

  List<String> _indiaSyms() => [
        for (final i in catalog)
          if (i.cat == 'in' && i.group != 'ETF') i.sym
      ];

  void _select(String id) {
    setState(() {
      mk = id;
      q = '';
      ctl.clear();
    });
    if (id == 'crypto') {
      _loadCrypto();
    } else {
      market.focus(_indiaSyms());
    }
  }

  List<_Cx> _parse(List d) {
    final out = <_Cx>[];
    for (final t in d) {
      final s = (t['symbol'] ?? '') as String;
      if (!s.endsWith('USDT')) continue;
      final base = s.substring(0, s.length - 4);
      if (base.isEmpty || _skip.contains(base)) continue;
      final p = double.tryParse('${t['lastPrice']}') ?? 0.0;
      final o = double.tryParse('${t['openPrice']}') ?? 0.0;
      final v = double.tryParse('${t['quoteVolume']}') ?? 0.0;
      if (p <= 0) continue;
      final c = o > 0 ? (p - o) / o * 100 : 0.0;
      store.price[s] = p;
      store.change[s] = c;
      out.add(_Cx(s, p, c, v));
    }
    out.sort((a, b) => b.vol.compareTo(a.vol));
    return out.take(200).toList();
  }

  Future<void> _loadCrypto() async {
    if (loading) return;
    if (mounted) setState(() => loading = true);
    var rows = <_Cx>[];
    try {
      final r = await http
          .get(Uri.https(host, '/api/v3/ticker/24hr', {'type': 'MINI'}))
          .timeout(const Duration(seconds: 15));
      if (r.statusCode == 200) rows = _parse(jsonDecode(r.body) as List);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      loading = false;
      if (rows.isNotEmpty) {
        cx = rows;
        note = '';
      } else if (cx.isEmpty) {
        note = 'List nahi aayi. Internet check karo, thodi der me dobara koshish hogi.';
      }
    });
  }

  String _vol(double v) {
    if (v >= 1e9) return '${(v / 1e9).toStringAsFixed(2)}B';
    if (v >= 1e6) return '${(v / 1e6).toStringAsFixed(1)}M';
    return '${(v / 1e3).toStringAsFixed(0)}K';
  }

  List<Object> _items() {
    final ql = q.trim().toLowerCase();
    if (mk == 'in') {
      final base = [
        for (final i in catalog)
          if (i.cat == 'in' &&
              i.group != 'ETF' &&
              i.sym != '^INDIAVIX' &&
              (ql.isEmpty ||
                  i.title.toLowerCase().contains(ql) ||
                  i.sub.toLowerCase().contains(ql) ||
                  i.sym.toLowerCase().contains(ql)))
            i
      ];
      if (sort == 'gain') {
        base.sort((a, b) => (store.change[b.sym] ?? 0.0)
            .compareTo(store.change[a.sym] ?? 0.0));
      } else if (sort == 'loss') {
        base.sort((a, b) => (store.change[a.sym] ?? 0.0)
            .compareTo(store.change[b.sym] ?? 0.0));
      }
      if (sort != 'vol') return base;
      final out = <Object>[];
      String? g;
      for (final i in base) {
        if (i.group != g) {
          g = i.group;
          out.add(g);
        }
        out.add(i);
      }
      return out;
    }
    final base = [
      for (final c in cx)
        if (ql.isEmpty ||
            name(c.sym).toLowerCase().contains(ql) ||
            c.sym.toLowerCase().contains(ql))
          c
    ];
    if (sort == 'gain') {
      base.sort((a, b) => b.chg.compareTo(a.chg));
    } else if (sort == 'loss') {
      base.sort((a, b) => a.chg.compareTo(b.chg));
    }
    return base;
  }

  Widget _segBtn(String t, String id) {
    final on = mk == id;
    return Expanded(
      child: GestureDetector(
        onTap: () => _select(id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            gradient: on
                ? const LinearGradient(
                    colors: [Color(0xFF5B93FF), Color(0xFF2B4FB8)])
                : null,
          ),
          child: Text(t,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: on ? Colors.white : Colors.grey)),
        ),
      ),
    );
  }

  Widget _seg() => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: const Color(0xFF111626),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x33FFFFFF))),
        child: Row(children: [
          _segBtn('Indian market', 'in'),
          _segBtn('Crypto', 'crypto'),
        ]),
      );

  Widget _search() => Container(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: const Color(0xFF111626),
            border: Border.all(color: const Color(0x552F8BFF))),
        child: Row(children: [
          const Padding(
              padding: EdgeInsets.only(left: 12),
              child: Icon(Icons.search, color: Colors.white70, size: 20)),
          Expanded(
            child: TextField(
              controller: ctl,
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                hintText: mk == 'in'
                    ? 'Nifty, Reliance, bank...'
                    : '100+ crypto search karo (btc, sol...)',
                hintStyle: const TextStyle(color: Colors.grey, fontSize: 13.5),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
              ),
            ),
          ),
          if (q.isNotEmpty)
            IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  ctl.clear();
                  setState(() => q = '');
                }),
        ]),
      );

  Widget _sortRow() => SizedBox(
        height: 42,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final e in {
            'vol': mk == 'in' ? 'Default' : 'Volume',
            'gain': 'Gainers',
            'loss': 'Losers',
          }.entries)
            Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                    label: Text(e.value),
                    selected: sort == e.key,
                    onSelected: (_) => setState(() => sort = e.key))),
          if (mk == 'crypto')
            Center(
                child: Text(loading ? 'Load ho raha...' : '${cx.length} coins',
                    style: const TextStyle(color: Colors.grey, fontSize: 12))),
        ]),
      );

  Widget _iRow(Inst i) {
    final has = store.price.containsKey(i.sym);
    final p = store.price[i.sym] ?? 0.0;
    final c = store.change[i.sym] ?? 0.0;
    final fut = p * exp(0.065 * 30 / 365);
    return box(
      pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => PerpTradePage(i.sym))),
      child: Row(children: [
        instLogo(i, 18),
        const SizedBox(width: 10),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(i.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15.5, fontWeight: FontWeight.w700)),
              Text(i.sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(has ? fmtPrice(i.sym, p) : '--',
              style:
                  const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
          if (has) ...[
            Text('${c >= 0 ? '+' : ''}${c.toStringAsFixed(2)}%',
                style: TextStyle(
                    color: tone(c),
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold)),
            Text('FUT ${fmtPrice(i.sym, fut)}',
                style: const TextStyle(color: Colors.grey, fontSize: 11)),
          ],
        ]),
      ]),
    );
  }

  Widget _cRow(_Cx c) {
    final live = store.price[c.sym] ?? c.price;
    final ch = store.change[c.sym] ?? c.chg;
    return box(
      pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => PerpTradePage(c.sym))),
      child: Row(children: [
        symLogo(c.sym, 18),
        const SizedBox(width: 10),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text('${name(c.sym)}/USDT',
                  style: const TextStyle(
                      fontSize: 15.5, fontWeight: FontWeight.w700)),
              Text('Vol ${_vol(c.vol)}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('\$${priceText(live)}',
              style:
                  const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600)),
          Text('${ch >= 0 ? '+' : ''}${ch.toStringAsFixed(2)}%',
              style: TextStyle(
                  color: tone(ch), fontSize: 12.5, fontWeight: FontWeight.bold)),
        ]),
      ]),
    );
  }

  Widget _item(Object o) {
    if (o is String) {
      return Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 0, 8),
          child: Text(o,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB8C0D4))));
    }
    if (o is _Cx) return _cRow(o);
    return _iRow(o as Inst);
  }

  Widget _foot() => Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 16),
      child: Text(
          mk == 'in'
              ? 'FUT = spot + carry (model). Asli futures contract ka alag bhav free me nahi milta, isliye paper trade spot bhav par hota hai.'
              : 'Binance USDT coins (volume ke hisaab se top 200). Trade live bhav par leverage ke saath hota hai.',
          style: const TextStyle(color: Colors.grey, fontSize: 11.5)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, market]),
        builder: (context, _) {
          final items = _items();
          return Column(children: [
            _seg(),
            const SizedBox(height: 10),
            _search(),
            const SizedBox(height: 6),
            _sortRow(),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                              note.isNotEmpty
                                  ? note
                                  : (loading
                                      ? 'Load ho raha hai...'
                                      : 'Kuch nahi mila'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.grey))))
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 6),
                      itemCount: items.length + 1,
                      itemBuilder: (c, k) =>
                          k == items.length ? _foot() : _item(items[k]),
                    ),
            ),
          ]);
        },
      );
}

// ================= OPTION CHAIN =================

class _U {
  final String label, sym, alt, ccy;
  final double step, iv, r;
  final List<int> days;
  const _U(this.label, this.sym, this.alt, this.ccy, this.step, this.iv,
      this.r, this.days);
}

const _us = <_U>[
  _U('NIFTY', '^NSEI', '', _rupee, 50, 0.14, 0.065, [2, 9, 16, 30]),
  _U('SENSEX', '^BSESN', '', _rupee, 100, 0.14, 0.065, [2, 9, 16, 30]),
  _U('BANKNIFTY', '^NSEBANK', '', _rupee, 100, 0.16, 0.065, [2, 9, 16, 30]),
  _U('BTC', 'BTCUSDT', '', '\$', 0, 0.55, 0.04, [1, 7, 14, 30]),
  _U('ETH', 'ETHUSDT', '', '\$', 0, 0.70, 0.04, [1, 7, 14, 30]),
  _U('XAUT', 'XAUTUSDT', 'PAXGUSDT', '\$', 0, 0.18, 0.04, [7, 14, 30, 60]),
];

class _Q {
  final double px, delta;
  const _Q(this.px, this.delta);
}

double _cdf(double x) {
  const a1 = 0.254829592,
      a2 = -0.284496736,
      a3 = 1.421413741,
      a4 = -1.453152027,
      a5 = 1.061405429,
      p = 0.3275911;
  final sign = x < 0 ? -1.0 : 1.0;
  final ax = x.abs() / sqrt2;
  final t = 1.0 / (1.0 + p * ax);
  final y = 1.0 -
      (((((a5 * t + a4) * t) + a3) * t + a2) * t + a1) * t * exp(-ax * ax);
  return 0.5 * (1.0 + sign * y);
}

_Q _bs(bool call, double s, double k, double t, double r, double v) {
  if (t <= 0 || v <= 0) {
    final iv = call ? max(s - k, 0.0) : max(k - s, 0.0);
    return _Q(iv, call ? (s > k ? 1.0 : 0.0) : (s < k ? -1.0 : 0.0));
  }
  final sd = v * sqrt(t);
  final d1 = (log(s / k) + (r + v * v / 2) * t) / sd;
  final d2 = d1 - sd;
  if (call) {
    return _Q(s * _cdf(d1) - k * exp(-r * t) * _cdf(d2), _cdf(d1));
  }
  return _Q(k * exp(-r * t) * _cdf(-d2) - s * _cdf(-d1), _cdf(d1) - 1);
}

double _niceStep(double s) {
  final raw = s * 0.01;
  final mag = pow(10, (log(raw) / ln10).floor()).toDouble();
  final n = raw / mag;
  final m = n < 1.5 ? 1 : (n < 3.5 ? 2 : (n < 7.5 ? 5 : 10));
  return m * mag;
}

String _pf(double v) =>
    v >= 1000 ? v.toStringAsFixed(0) : (v >= 100 ? v.toStringAsFixed(1) : v.toStringAsFixed(2));

class OptionChain extends StatefulWidget {
  const OptionChain({super.key});
  @override
  State<OptionChain> createState() => _OptionChainState();
}

class _OptionChainState extends State<OptionChain> {
  int u = 0;
  int e = 1;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    market.start();
    market.focus(const [
      '^NSEI',
      '^BSESN',
      '^NSEBANK',
      '^INDIAVIX',
      'BTCUSDT',
      'ETHUSDT',
      'XAUTUSDT',
      'PAXGUSDT'
    ]);
    timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  double _spot(_U x) {
    final p = store.price[x.sym];
    if (p != null && p > 0) return p;
    if (x.alt.isNotEmpty) return store.price[x.alt] ?? 0.0;
    return 0.0;
  }

  double _iv(_U x) {
    if (x.sym.startsWith('^')) {
      final v = store.price['^INDIAVIX'];
      if (v != null && v > 5 && v < 90) {
        return v / 100 * (x.label == 'BANKNIFTY' ? 1.15 : 1.0);
      }
    }
    return x.iv;
  }

  Widget _uChip(int i) {
    final on = u == i;
    return GestureDetector(
      onTap: () => setState(() {
        u = i;
        e = 1;
      }),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
                colors: on
                    ? const [Color(0xFF5B93FF), Color(0xFF2B4FB8)]
                    : const [Color(0xFF1E2538), Color(0xFF111626)]),
            border: Border.all(
                color:
                    on ? const Color(0x99FFFFFF) : const Color(0x33FFFFFF))),
        child: Text(_us[i].label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: on ? Colors.white : Colors.grey)),
      ),
    );
  }

  Widget _eChip(int i, int days) {
    final on = e == i;
    final d = DateTime.now().add(Duration(days: days));
    return GestureDetector(
      onTap: () => setState(() => e = i),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: on ? const Color(0x33F5C84C) : const Color(0xFF111626),
            border: Border.all(
                color: on ? _gold : const Color(0x33FFFFFF))),
        child: Text('${d.day} ${_mon[d.month - 1]}  (${days}d)',
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: on ? _gold : Colors.grey)),
      ),
    );
  }

  Widget _row(double k, double s, double t, double iv, double r, double step) {
    final m = log(k / s);
    final ivk = max(0.05, iv * (1 + 1.5 * m * m - 0.4 * m));
    final c = _bs(true, s, k, t, r, ivk);
    final pu = _bs(false, s, k, t, r, ivk);
    final atm = (k - s).abs() <= step / 2;
    const ltp = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700);
    const dl = TextStyle(fontSize: 11, color: Colors.grey);
    final ks = step >= 1 ? k.toStringAsFixed(0) : k.toStringAsFixed(2);
    return Container(
      height: 42,
      margin: const EdgeInsets.only(bottom: 3),
      child: Row(children: [
        Expanded(
          flex: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
                color: k < s
                    ? const Color(0x2222C55E)
                    : const Color(0xFF111626),
                borderRadius:
                    const BorderRadius.horizontal(left: Radius.circular(10))),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(c.delta.toStringAsFixed(2), style: dl),
                  Text(_pf(c.px), style: ltp),
                ]),
          ),
        ),
        Container(
          width: 84,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: atm ? const Color(0x33F5C84C) : const Color(0xFF1A2032),
              border: atm ? Border.all(color: _gold) : null),
          child: Text(ks,
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: atm ? _gold : Colors.white)),
        ),
        Expanded(
          flex: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
                color: k > s
                    ? const Color(0x22EF4444)
                    : const Color(0xFF111626),
                borderRadius:
                    const BorderRadius.horizontal(right: Radius.circular(10))),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_pf(pu.px), style: ltp),
                  Text(pu.delta.toStringAsFixed(2), style: dl),
                ]),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final x = _us[u];
    final s = _spot(x);
    final ei = min(e, x.days.length - 1);
    final days = x.days[ei];
    final iv = _iv(x);
    final t = days / 365.0;
    final step = x.step > 0 ? x.step : (s > 0 ? _niceStep(s) : 1.0);
    final usingAlt =
        x.alt.isNotEmpty && (store.price[x.sym] ?? 0.0) <= 0 && s > 0;
    final atmK = s > 0 ? (s / step).round() * step : 0.0;
    return ListView(padding: const EdgeInsets.only(bottom: 20), children: [
      SizedBox(
        height: 42,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (var i = 0; i < 3; i++) _uChip(i),
          Container(
              width: 1,
              height: 24,
              margin: const EdgeInsets.only(right: 8, top: 9),
              color: const Color(0x44FFFFFF)),
          for (var i = 3; i < _us.length; i++) _uChip(i),
        ]),
      ),
      const SizedBox(height: 6),
      SizedBox(
        height: 38,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (var i = 0; i < x.days.length; i++) _eChip(i, x.days[i]),
        ]),
      ),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF222B42), Color(0xFF0D1220)]),
            border: Border.all(color: const Color(0x44FFFFFF))),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
            Text('${x.label} spot',
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
            Text(s > 0 ? '${x.ccy}${_pf(s)}' : 'Bhav aa raha hai...',
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800, color: _gold)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('IV ${(iv * 100).toStringAsFixed(1)}%',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('$days din baaki',
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ]),
        ]),
      ),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: const Color(0x22FF8A1F),
            borderRadius: BorderRadius.circular(10)),
        child: Text(
            'Model chain (Black-Scholes): asli exchange ki chain nahi hai. OI aur volume nahi dikhte. Paper practice ke liye.${usingAlt ? '\n${x.label} ka bhav nahi mila, gold token (PAXG) ka bhav use ho raha hai.' : ''}',
            style: const TextStyle(fontSize: 11.5, color: Color(0xFFFFB366))),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Expanded(
              flex: 10,
              child: Text('Delta   CALL LTP',
                  textAlign: TextAlign.center, style: _hs)),
          SizedBox(
              width: 84,
              child: Text('STRIKE', textAlign: TextAlign.center, style: _hs)),
          Expanded(
              flex: 10,
              child: Text('PUT LTP   Delta',
                  textAlign: TextAlign.center, style: _hs)),
        ]),
      ),
      if (s > 0)
        for (var i = -8; i <= 8; i++)
          if (atmK + i * step > 0) _row(atmK + i * step, s, t, iv, x.r, step)
      else
        const Padding(
            padding: EdgeInsets.all(30),
            child: Center(
                child: Text('Bhav ka intezaar...',
                    style: TextStyle(color: Colors.grey)))),
    ]);
  }
}
