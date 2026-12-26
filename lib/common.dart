import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'trade_log.dart';
const coins = ['BTCUSDT', 'ETHUSDT', 'SOLUSDT', 'BNBUSDT', 'DOGEUSDT', 'XRPUSDT', 'ADAUSDT', 'PAXGUSDT', 'LTCUSDT', 'AVAXUSDT', 'LINKUSDT', 'DOTUSDT', 'TRXUSDT'];
//const coins = ['BTCUSDT', 'ETHUSDT', 'SOLUSDT', 'BNBUSDT', 'DOGEUSDT', 'XRPUSDT', 'ADAUSDT', 'PAXGUSDT'];
const host = 'data-api.binance.vision';
const start = 10000.0;
const fee = 0.0003;
const green = Color(0xFF22C55E), red = Color(0xFFEF4444);
const bg = Color(0xFF0A0D16), card = Color(0xFF131722);
const blue = Color(0xFF4F8CFF), gold = Color(0xFFF0B64B);
const frames = ['1m', '5m', '15m', '1h', '4h', '1d'];
const levs = [1, 2, 5, 10, 20, 50];

String money(double v) =>
    '${v < 0 ? '-' : ''}\$${v.abs().toStringAsFixed(v.abs() < 1 && v != 0 ? 5 : 2)}';
String priceText(double v) =>
    v.toStringAsFixed(v >= 100 ? 2 : (v >= 1 ? 3 : 5));
Color tone(double v) => v < 0 ? red : green;
String name(String s) => s.replaceAll('USDT', '');
double cl(double v, double a, double b) => v < a ? a : (v > b ? b : v);

class Pos {
  double qty, entry, margin;
  int lev;
  double? sl, tp;
  Pos(this.qty, this.entry, this.margin, this.lev, this.sl, this.tp);
  Map<String, dynamic> toJson() => {
        'qty': qty,
        'entry': entry,
        'margin': margin,
        'lev': lev,
        'sl': sl,
        'tp': tp
      };
  factory Pos.fromJson(Map<String, dynamic> j) => Pos(
      (j['qty'] as num).toDouble(),
      (j['entry'] as num).toDouble(),
      (j['margin'] as num).toDouble(),
      (j['lev'] as num).toInt(),
      (j['sl'] as num?)?.toDouble(),
      (j['tp'] as num?)?.toDouble());
}

class Store extends ChangeNotifier {
  double cash = start;
  Map<String, Pos> pos = {};
  Map<String, double> price = {}, change = {};
  Map<String, List<double>> spark = {};
  List<String> history = [];
  List<double> curve = [];
  bool online = false;

  double pnl(String s) {
    final p = pos[s]!;
    return ((price[s] ?? p.entry) - p.entry) * p.qty;
  }

  double liq(String s) {
    final p = pos[s]!;
    final d = p.qty > 0 ? 1.0 : -1.0;
    return p.entry - d * 0.9 * p.margin / p.qty.abs();
  }

  double get invested => pos.values.fold<double>(0, (a, p) => a + p.margin);
  double get total =>
      cash + pos.keys.fold<double>(0, (a, s) => a + pos[s]!.margin + pnl(s));

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('account_v3');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        cash = (d['cash'] as num).toDouble();
        (d['pos'] as Map).forEach((k, v) {
          pos[k as String] = Pos.fromJson(Map<String, dynamic>.from(v as Map));
        });
        history = List<String>.from(d['history'] as List);
      } catch (_) {}
    }
    await refresh();
    await loadSpark();
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'account_v3',
        jsonEncode({
          'cash': cash,
          'pos': {for (final e in pos.entries) e.key: e.value.toJson()},
          'history': history
        }));
  }

  Future<void> loadSpark() async {
    for (final s in coins) {
      try {
        final r = await http
            .get(Uri.https(host, '/api/v3/klines',
                {'symbol': s, 'interval': '1h', 'limit': '24'}))
            .timeout(const Duration(seconds: 8));
        if (r.statusCode != 200) continue;
        spark[s] = [for (final k in jsonDecode(r.body)) double.parse(k[4])];
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> refresh() async {
    try {
      final r = await http
          .get(Uri.https(host, '/api/v3/ticker/24hr',
              {'symbols': jsonEncode(coins)}))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) throw Exception();
      for (final t in jsonDecode(r.body)) {
        final s = t['symbol'] as String;
        price[s] = double.parse(t['lastPrice']);
        change[s] = double.parse(t['priceChangePercent']);
        final sp = spark[s];
        if (sp != null && sp.isNotEmpty) sp[sp.length - 1] = price[s]!;
      }
      online = true;
      checkTriggers();
      if (pos.keys.every(price.containsKey)) {
        curve.add(total);
        if (curve.length > 60) curve.removeAt(0);
      }
    } catch (_) {
      online = false;
    }
    notifyListeners();
  }

  void checkTriggers() {
    for (final s in pos.keys.toList()) {
      final p = pos[s]!;
      final pr = price[s];
      if (pr == null) continue;
      final d = p.qty > 0 ? 1.0 : -1.0;
      String? why;
      if ((pr - p.entry) * p.qty <= -0.9 * p.margin) {
        why = 'Liquidation';
      } else if (p.sl != null && (pr - p.sl!) * d <= 0) {
        why = 'Stop-loss';
      } else if (p.tp != null && (pr - p.tp!) * d >= 0) {
        why = 'Target';
      }
      if (why != null) closeAt(s, why, pr);
    }
  }

  void closeAt(String s, String why, double pr) {
    final p = pos[s]!;
    final profit = (pr - p.entry) * p.qty;
    final f = p.qty.abs() * pr * fee;
    cash += max(0.0, p.margin + profit - f);
    tradeLog.close(s, p.qty > 0, p.qty.abs(), p.entry, pr, p.lev, p.margin, why, fee);
    pos.remove(s);
    history.insert(0, '$why: ${name(s)} ${money(profit)}');
    save();
  }

  String closePosition(String s) {
    final pr = price[s];
    if (!online || pr == null || pos[s] == null) return 'Internet check karo';
    final profit = (pr - pos[s]!.entry) * pos[s]!.qty;
    closeAt(s, 'Closed', pr);
    notifyListeners();
    return 'Position band: ${money(profit)}';
  }

  String open(String s, bool long, double q, int lev, double? sl, double? tp) {
    final p = price[s];
    if (!online || p == null) return 'Internet check karo';
    if (!q.isFinite || q <= 0) return 'Sahi quantity dalo';
    final existing = pos[s];
    if (existing != null && (existing.qty > 0) != long) {
      return 'Pehle ulti position band karo';
    }
    final side = long ? 1.0 : -1.0;
    if (sl != null && (p - sl) * side <= 0) return 'Stop-loss galat side par hai';
    if (tp != null && (tp - p) * side <= 0) return 'Target galat side par hai';
    final notional = q * p;
    final margin = notional / lev;
    final cost = margin + notional * fee;
    if (cost > cash) return 'Margin kam hai';
    cash -= cost;
    if (existing == null) {
      pos[s] = Pos(q * side, p, margin, lev, sl, tp);
              tradeLog.markOpen(s);
    } else {
      final tq = existing.qty.abs() + q;
      existing.entry = (existing.entry * existing.qty.abs() + p * q) / tq;
      existing.qty = side * tq;
      existing.margin += margin;
      existing.lev = lev;
      if (sl != null) existing.sl = sl;
      if (tp != null) existing.tp = tp;
    }
    final msg = '${long ? 'Long' : 'Short'} $q ${name(s)} @ ${money(p)} (${lev}x)';
    history.insert(0, msg);
    save();
    notifyListeners();
    return msg;
  }

  void reset() {
    cash = start;
    pos.clear();
    history.clear();
    curve.clear();
    save();
    notifyListeners();
  }
}

final store = Store();
