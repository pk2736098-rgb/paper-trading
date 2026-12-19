import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const keepDays = 5;

class TradeRec {
  final String sym, reason;
  final bool long;
  final double qty, entry, exit, margin, gross, fees;
  final int lev, opened, closed;
  const TradeRec(this.sym, this.long, this.qty, this.entry, this.exit,
      this.lev, this.margin, this.gross, this.fees, this.opened, this.closed,
      this.reason);

  double get net => gross - fees;

  List<dynamic> toJson() => [
        sym,
        long,
        qty,
        entry,
        exit,
        lev,
        margin,
        gross,
        fees,
        opened,
        closed,
        reason
      ];

  factory TradeRec.fromJson(List<dynamic> j) => TradeRec(
      j[0] as String,
      j[1] as bool,
      (j[2] as num).toDouble(),
      (j[3] as num).toDouble(),
      (j[4] as num).toDouble(),
      (j[5] as num).toInt(),
      (j[6] as num).toDouble(),
      (j[7] as num).toDouble(),
      (j[8] as num).toDouble(),
      (j[9] as num).toInt(),
      (j[10] as num).toInt(),
      j[11] as String);
}

class TradeLog extends ChangeNotifier {
  final List<TradeRec> recs = [];
  final Map<String, int> openTimes = {};
  bool loaded = false;

  Future<void> load() async {
    loaded = true;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('trade_log_v1');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        recs
          ..clear()
          ..addAll([
            for (final e in (d['recs'] as List)) TradeRec.fromJson(e as List)
          ]);
        openTimes
          ..clear()
          ..addAll((d['open'] as Map)
              .map((k, v) => MapEntry(k as String, (v as num).toInt())));
      } catch (_) {}
    }
    _prune();
    notifyListeners();
  }

  void _prune() {
    final cut = DateTime.now().millisecondsSinceEpoch - keepDays * 86400000;
    recs.removeWhere((r) => r.closed < cut);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'trade_log_v1',
        jsonEncode({
          'recs': [for (final r in recs) r.toJson()],
          'open': openTimes
        }));
  }

  void markOpen(String s) {
    openTimes[s] = DateTime.now().millisecondsSinceEpoch;
    _save();
  }

  void close(String s, bool long, double qty, double entry, double exit,
      int lev, double margin, String reason, double fee) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final opened = openTimes.remove(s) ?? now;
    final dir = long ? 1.0 : -1.0;
    final gross = (exit - entry) * qty * dir;
    final openFee = qty * entry * fee;
    final fees0 = openFee + qty * exit * fee;
    final net = max(gross - fees0, -(margin + openFee));
    recs.insert(
        0,
        TradeRec(s, long, qty, entry, exit, lev, margin, gross, gross - net,
            opened, now, reason));
    _prune();
    _save();
    notifyListeners();
  }

  void clearHistory() {
    recs.clear();
    _save();
    notifyListeners();
  }

  void clearAll() {
    recs.clear();
    openTimes.clear();
    _save();
    notifyListeners();
  }
}

final tradeLog = TradeLog();
