import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';
import 'market_data.dart';

const _gold = Color(0xFFF5C84C);
const _rupee = '\u20b9';
const _hs =
    TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w700);
const _ua = {
  'User-Agent': 'Mozilla/5.0 (Linux; Android 14) PaperTradingApp',
  'Accept': 'application/json',
};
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

class _U {
  final String label, sym, alt, ccy, upKey, delta;
  final double step, iv, r;
  final List<int> days;
  const _U(this.label, this.sym, this.alt, this.ccy, this.upKey, this.delta,
      this.step, this.iv, this.r, this.days);
}

const _us = <_U>[
  _U('NIFTY', '^NSEI', '', _rupee, 'NSE_INDEX|Nifty 50', '', 50, 0.14, 0.065,
      [2, 9, 16, 30]),
  _U('SENSEX', '^BSESN', '', _rupee, 'BSE_INDEX|SENSEX', '', 100, 0.14, 0.065,
      [2, 9, 16, 30]),
  _U('BANKNIFTY', '^NSEBANK', '', _rupee, 'NSE_INDEX|Nifty Bank', '', 100,
      0.16, 0.065, [2, 9, 16, 30]),
  _U('BTC', 'BTCUSDT', '', '\$', '', 'BTC', 0, 0.55, 0.04, [1, 7, 14, 30]),
  _U('ETH', 'ETHUSDT', '', '\$', '', 'ETH', 0, 0.70, 0.04, [1, 7, 14, 30]),
  _U('XAUT', 'XAUTUSDT', 'PAXGUSDT', '\$', '', '', 0, 0.18, 0.04,
      [7, 14, 30, 60]),
];

class _L {
  final double k;
  final double? cp, cd, co, pp, pd, po;
  const _L(this.k, this.cp, this.cd, this.co, this.pp, this.pd, this.po);
}

class _Dt {
  final String iso;
  final double k;
  final bool call;
  final double? px, delta, oi;
  const _Dt(this.iso, this.k, this.call, this.px, this.delta, this.oi);
}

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

String _pf(double v) => v >= 1000
    ? v.toStringAsFixed(0)
    : (v >= 100 ? v.toStringAsFixed(1) : v.toStringAsFixed(2));

String _oi(double v) {
  if (v >= 1e7) return '${(v / 1e7).toStringAsFixed(2)}Cr';
  if (v >= 1e5) return '${(v / 1e5).toStringAsFixed(1)}L';
  if (v >= 1e3) return '${(v / 1e3).toStringAsFixed(1)}K';
  return v.toStringAsFixed(0);
}

double? _n(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse('$v');
}

String _two(int v) => v.toString().padLeft(2, '0');
String _iso(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

String? _dateStr(dynamic v) {
  if (v == null) return null;
  if (v is num) {
    return _iso(DateTime.fromMillisecondsSinceEpoch(v.toInt()));
  }
  final s = '$v';
  return RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(s) ? s.substring(0, 10) : null;
}

String _lbl(String iso) =>
    '${int.parse(iso.substring(8, 10))} ${_mon[int.parse(iso.substring(5, 7)) - 1]}';

bool _isLive(_U x) => x.upKey.isNotEmpty || x.delta.isNotEmpty;

class LiveOptionChain extends StatefulWidget {
  const LiveOptionChain({super.key});
  @override
  State<LiveOptionChain> createState() => _LiveOptionChainState();
}

class _LiveOptionChainState extends State<LiveOptionChain> {
  int u = 0;
  int e = 0;
  int _sel = 0;
  bool busy = false;
  String token = '';
  String err = '';
  String src = 'MODEL';
  List<String> exps = [];
  List<_L> live = [];
  double liveSpot = 0;
  Timer? timer;
  final tokCtl = TextEditingController();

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
    _loadToken();
    timer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    tokCtl.dispose();
    super.dispose();
  }

  Future<void> _loadToken() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => token = p.getString('upstox_token') ?? '');
    _refresh();
  }

  Future<void> _saveToken() async {
    var t = tokCtl.text.trim();
    if (t.toLowerCase().startsWith('bearer ')) t = t.substring(7).trim();
    if (t.isEmpty) return;
    final p = await SharedPreferences.getInstance();
    await p.setString('upstox_token', t);
    tokCtl.clear();
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      token = t;
      err = '';
      exps = [];
      live = [];
      _sel++;
      busy = false;
    });
    _refresh();
  }

  Future<void> _clearToken() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('upstox_token');
    if (!mounted) return;
    setState(() {
      token = '';
      err = '';
      exps = [];
      live = [];
      src = 'MODEL';
      _sel++;
    });
  }

  void _pick(int i) {
    setState(() {
      u = i;
      e = _isLive(_us[i]) ? 0 : 1;
      exps = [];
      live = [];
      liveSpot = 0;
      src = 'MODEL';
      err = '';
      _sel++;
      busy = false;
    });
    _refresh();
  }

  void _pickExp(int i) {
    setState(() {
      e = i;
      _sel++;
      busy = false;
    });
    _refresh();
  }

  void _fail(int sel, String m) {
    if (!mounted || sel != _sel) return;
    setState(() => err = m);
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final x = _us[u];
    if (x.upKey.isNotEmpty) {
      if (token.isEmpty) {
        setState(() {
          src = 'MODEL';
          live = [];
          exps = [];
        });
        return;
      }
      if (busy) return;
      busy = true;
      try {
        await _upstox(x, _sel);
      } finally {
        busy = false;
      }
    } else if (x.delta.isNotEmpty) {
      if (busy) return;
      busy = true;
      try {
        await _delta(x, _sel);
      } finally {
        busy = false;
      }
    } else {
      setState(() => src = 'MODEL');
    }
  }

  Future<void> _upstox(_U x, int sel) async {
    final h = {'Accept': 'application/json', 'Authorization': 'Bearer $token'};
    try {
      var ex = exps;
      if (ex.isEmpty) {
        final rc = await http
            .get(
                Uri.https('api.upstox.com', '/v2/option/contract',
                    {'instrument_key': x.upKey}),
                headers: h)
            .timeout(const Duration(seconds: 20));
        if (rc.statusCode == 401) {
          _fail(sel, 'Upstox token galat ya expire hai. Naya token daalo.');
          return;
        }
        if (rc.statusCode != 200) {
          _fail(sel, 'Upstox se expiry list nahi aayi (${rc.statusCode}).');
          return;
        }
        final today = _iso(DateTime.now());
        final set = <String>{};
        for (final c in ((jsonDecode(rc.body)['data'] as List?) ?? [])) {
          final d = _dateStr(c['expiry']);
          if (d != null && d.compareTo(today) >= 0) set.add(d);
        }
        final list = set.toList()..sort();
        if (list.isEmpty) {
          _fail(sel, 'Expiry list khali aayi.');
          return;
        }
        ex = list.take(6).toList();
        if (sel != _sel || !mounted) return;
        setState(() {
          exps = ex;
          e = min(e, ex.length - 1);
        });
      }
      final pick = ex[min(e, ex.length - 1)];
      final rch = await http
          .get(
              Uri.https('api.upstox.com', '/v2/option/chain',
                  {'instrument_key': x.upKey, 'expiry_date': pick}),
              headers: h)
          .timeout(const Duration(seconds: 20));
      if (rch.statusCode == 401) {
        _fail(sel, 'Upstox token galat ya expire hai. Naya token daalo.');
        return;
      }
      if (rch.statusCode != 200) {
        _fail(sel, 'Upstox se chain nahi aayi (${rch.statusCode}).');
        return;
      }
      final rows = <_L>[];
      var spot = 0.0;
      for (final d in ((jsonDecode(rch.body)['data'] as List?) ?? [])) {
        final k = _n(d['strike_price']);
        if (k == null) continue;
        spot = _n(d['underlying_spot_price']) ?? spot;
        final c = d['call_options'];
        final p = d['put_options'];
        rows.add(_L(
            k,
            _n(c?['market_data']?['ltp']),
            _n(c?['option_greeks']?['delta']),
            _n(c?['market_data']?['oi']),
            _n(p?['market_data']?['ltp']),
            _n(p?['option_greeks']?['delta']),
            _n(p?['market_data']?['oi'])));
      }
      rows.sort((a, b) => a.k.compareTo(b.k));
      if (sel != _sel || !mounted) return;
      if (rows.isEmpty) {
        _fail(sel, 'Is expiry ki chain khali aayi.');
        return;
      }
      setState(() {
        src = 'Upstox';
        live = rows;
        if (spot > 0) liveSpot = spot;
        err = '';
      });
    } catch (_) {
      _fail(sel, 'Upstox se data nahi aaya. Internet check karo.');
    }
  }

  Future<void> _delta(_U x, int sel) async {
    try {
      final iso = exps.isEmpty ? null : exps[min(e, exps.length - 1)];
      final qp = <String, String>{
        'contract_types': 'call_options,put_options',
        'underlying_asset_symbols': x.delta,
        if (iso != null)
          'expiry_date':
              '${iso.substring(8)}-${iso.substring(5, 7)}-${iso.substring(0, 4)}',
      };
      final r = await http
          .get(Uri.https('api.india.delta.exchange', '/v2/tickers', qp),
              headers: _ua)
          .timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) {
        _fail(sel, 'Delta se data nahi aaya (${r.statusCode}).');
        return;
      }
      final res = (jsonDecode(r.body)['result'] as List?) ?? [];
      final recs = <_Dt>[];
      var spot = 0.0;
      for (final t in res) {
        final parts = '${t['symbol']}'.split('-');
        if (parts.length < 4 || parts[3].length != 6) continue;
        final call = parts[0] == 'C';
        if (!call && parts[0] != 'P') continue;
        final k = double.tryParse(parts[2]);
        if (k == null) continue;
        final c = parts[3];
        spot = _n(t['spot_price']) ?? spot;
        recs.add(_Dt(
            '20${c.substring(4)}-${c.substring(2, 4)}-${c.substring(0, 2)}',
            k,
            call,
            _n(t['mark_price']),
            _n(t['greeks']?['delta']),
            _n(t['oi'])));
      }
      if (sel != _sel || !mounted) return;
      if (recs.isEmpty) {
        _fail(sel, 'Delta par ${x.label} ke options nahi mile.');
        return;
      }
      var ex = exps;
      if (ex.isEmpty) {
        final today = _iso(DateTime.now());
        final s = {for (final c in recs) c.iso}
            .where((d) => d.compareTo(today) >= 0)
            .toList()
          ..sort();
        ex = s.take(6).toList();
        if (ex.isEmpty) {
          _fail(sel, 'Expiry nahi mili.');
          return;
        }
      }
      final pick = ex[min(e, ex.length - 1)];
      final m = <double, List<double?>>{};
      for (final c in recs) {
        if (c.iso != pick) continue;
        final a = m.putIfAbsent(c.k, () => List<double?>.filled(6, null));
        final o = c.call ? 0 : 3;
        a[o] = c.px;
        a[o + 1] = c.delta;
        a[o + 2] = c.oi;
      }
      final rows = [
        for (final en in m.entries)
          _L(en.key, en.value[0], en.value[1], en.value[2], en.value[3],
              en.value[4], en.value[5])
      ]..sort((a, b) => a.k.compareTo(b.k));
      if (rows.isEmpty) {
        _fail(sel, 'Is expiry ki chain khali aayi.');
        return;
      }
      setState(() {
        exps = ex;
        src = 'Delta India';
        live = rows;
        if (spot > 0) liveSpot = spot;
        err = '';
      });
    } catch (_) {
      _fail(sel, 'Delta se data nahi aaya. Internet check karo.');
    }
  }

  double _modelSpot(_U x) {
    final p = store.price[x.sym];
    if (p != null && p > 0) return p;
    if (x.alt.isNotEmpty) return store.price[x.alt] ?? 0.0;
    return 0.0;
  }

  double _modelIv(_U x) {
    if (x.sym.startsWith('^')) {
      final v = store.price['^INDIAVIX'];
      if (v != null && v > 5 && v < 90) {
        return v / 100 * (x.label == 'BANKNIFTY' ? 1.15 : 1.0);
      }
    }
    return x.iv;
  }

  List<_L> _window(List<_L> all, double s, int n) {
    var bi = 0;
    for (var i = 0; i < all.length; i++) {
      if ((all[i].k - s).abs() < (all[bi].k - s).abs()) bi = i;
    }
    return all.sublist(max(0, bi - n), min(all.length, bi + n + 1));
  }

  Widget _uChip(int i) {
    final on = u == i;
    return GestureDetector(
      onTap: () => _pick(i),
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
                color: on ? const Color(0x99FFFFFF) : const Color(0x33FFFFFF))),
        child: Text(_us[i].label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: on ? Colors.white : Colors.grey)),
      ),
    );
  }

  Widget _eChip(int i, String label) {
    final on = e == i;
    return GestureDetector(
      onTap: () => _pickExp(i),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: on ? const Color(0x33F5C84C) : const Color(0xFF111626),
            border: Border.all(color: on ? _gold : const Color(0x33FFFFFF))),
        child: Text(label,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: on ? _gold : Colors.grey)),
      ),
    );
  }

  Widget _cell(double? ltp, double? delta, double? oi, bool callSide, bool itm) {
    final sub = [
      if (delta != null) '\u0394${delta.toStringAsFixed(2)}',
      if (oi != null) 'OI ${_oi(oi)}',
    ].join('  ');
    return Expanded(
      flex: 10,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
            color: itm
                ? (callSide
                    ? const Color(0x2222C55E)
                    : const Color(0x22EF4444))
                : const Color(0xFF111626),
            borderRadius: BorderRadius.horizontal(
                left: callSide ? const Radius.circular(10) : Radius.zero,
                right: callSide ? Radius.zero : const Radius.circular(10))),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment:
                callSide ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(ltp == null ? '-' : _pf(ltp),
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w700)),
              if (sub.isNotEmpty)
                Text(sub,
                    style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ]),
      ),
    );
  }

  Widget _row(_L l, double s, double atmK) {
    final atm = l.k == atmK;
    final ks = l.k >= 100 ? l.k.toStringAsFixed(0) : l.k.toStringAsFixed(2);
    return Container(
      height: 46,
      margin: const EdgeInsets.only(bottom: 3),
      child: Row(children: [
        _cell(l.cp, l.cd, l.co, true, l.k < s),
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
        _cell(l.pp, l.pd, l.po, false, l.k > s),
      ]),
    );
  }

  Widget _tokenCard() => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0x225B93FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x555B93FF))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Asli NSE/BSE chain ke liye Upstox token',
              style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text(
              '1) account.upstox.com/developer/apps kholo, New App banao\n2) App ke Analytics tab me Generate Token dabao\n3) Token yaha paste karo (ye sirf data padhta hai, trade nahi kar sakta)',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: TextField(
                    controller: tokCtl,
                    obscureText: true,
                    decoration: const InputDecoration(
                        hintText: 'Analytics token paste karo',
                        isDense: true))),
            const SizedBox(width: 8),
            FilledButton(onPressed: _saveToken, child: const Text('Save')),
          ]),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final x = _us[u];
    final useLive = src != 'MODEL' && live.isNotEmpty;
    final spot = useLive && liveSpot > 0 ? liveSpot : _modelSpot(x);
    final iv = _modelIv(x);
    final needToken = x.upKey.isNotEmpty && token.isEmpty;

    var rows = <_L>[];
    if (spot > 0) {
      if (useLive) {
        rows = _window(live, spot, 8);
      } else {
        final ei = min(e, x.days.length - 1);
        final t = x.days[ei] / 365.0;
        final step = x.step > 0 ? x.step : _niceStep(spot);
        final atmM = (spot / step).round() * step;
        for (var i = -8; i <= 8; i++) {
          final k = atmM + i * step;
          if (k <= 0) continue;
          final m = log(k / spot);
          final ivk = max(0.05, iv * (1 + 1.5 * m * m - 0.4 * m));
          final c = _bs(true, spot, k, t, x.r, ivk);
          final p = _bs(false, spot, k, t, x.r, ivk);
          rows.add(_L(k, c.px, c.delta, null, p.px, p.delta, null));
        }
      }
    }
    final atmK = rows.isEmpty
        ? 0.0
        : rows
            .reduce((a, b) =>
                (a.k - spot).abs() <= (b.k - spot).abs() ? a : b)
            .k;

    double? pcr;
    if (useLive) {
      var c = 0.0, p = 0.0;
      for (final l in live) {
        c += l.co ?? 0;
        p += l.po ?? 0;
      }
      if (c > 0) pcr = p / c;
    }

    final chips = exps.isNotEmpty
        ? [for (var i = 0; i < exps.length; i++) _eChip(i, _lbl(exps[i]))]
        : [
            for (var i = 0; i < x.days.length; i++)
              _eChip(i, () {
                final d = DateTime.now().add(Duration(days: x.days[i]));
                return '${d.day} ${_mon[d.month - 1]} (${x.days[i]}d)';
              }())
          ];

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
      if (needToken) _tokenCard(),
      SizedBox(
        height: 38,
        child: ListView(scrollDirection: Axis.horizontal, children: chips),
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
            Text(spot > 0 ? '${x.ccy}${_pf(spot)}' : 'Bhav aa raha hai...',
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800, color: _gold)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: useLive
                      ? const Color(0x3322C55E)
                      : const Color(0x33FF8A1F),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(useLive ? 'LIVE \u00b7 $src' : 'MODEL',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: useLive
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFFFB366))),
            ),
            const SizedBox(height: 4),
            Text(
                pcr != null
                    ? 'PCR ${pcr.toStringAsFixed(2)}'
                    : 'IV ${(iv * 100).toStringAsFixed(1)}%',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ]),
      ),
      if (err.isNotEmpty)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(err,
                style: const TextStyle(color: Color(0xFFEF4444), fontSize: 12))),
      if (x.upKey.isNotEmpty && token.isNotEmpty)
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
                onPressed: _clearToken,
                child: const Text('Upstox token hatao',
                    style: TextStyle(fontSize: 12)))),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: useLive ? const Color(0x2222C55E) : const Color(0x22FF8A1F),
            borderRadius: BorderRadius.circular(10)),
        child: Text(
            useLive
                ? 'Asli chain ($src). Bhav, Delta aur OI exchange ke hisaab se. Is chain par trade nahi hota, sirf dekhne ke liye.'
                : (x.label == 'XAUT'
                    ? 'XAUT ki asli chain nahi mili, isliye model dikh raha hai (Black-Scholes).'
                    : 'Model chain (Black-Scholes): asli exchange ki chain nahi hai. OI nahi dikhta.'),
            style: TextStyle(
                fontSize: 11.5,
                color: useLive
                    ? const Color(0xFF86EFAC)
                    : const Color(0xFFFFB366))),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Expanded(
              flex: 10,
              child: Text('CALL', textAlign: TextAlign.center, style: _hs)),
          SizedBox(
              width: 84,
              child: Text('STRIKE', textAlign: TextAlign.center, style: _hs)),
          Expanded(
              flex: 10,
              child: Text('PUT', textAlign: TextAlign.center, style: _hs)),
        ]),
      ),
      if (rows.isEmpty)
        const Padding(
            padding: EdgeInsets.all(30),
            child: Center(
                child: Text('Bhav ka intezaar...',
                    style: TextStyle(color: Colors.grey))))
      else
        for (final l in rows) _row(l, spot, atmK),
    ]);
  }
}
