import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'trade_log.dart';

class MonthSum {
  int n = 0, wins = 0;
  double profit = 0, loss = 0, fees = 0;
  double get net => profit - loss;
}

class MonthStats extends ChangeNotifier {
  final List<List<num>> rows = [];
  int lastClosed = 0;
  bool _on = false;

  Future<void> load() async {
    if (_on) return;
    _on = true;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('month_stats_v1');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        lastClosed = (d['last'] as num).toInt();
        rows
          ..clear()
          ..addAll([
            for (final r in (d['rows'] as List))
              [for (final x in (r as List)) x as num]
          ]);
      } catch (_) {}
    }
    tradeLog.addListener(_scan);
    _scan();
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'month_stats_v1', jsonEncode({'last': lastClosed, 'rows': rows}));
  }

  void _scan() {
    var newest = lastClosed;
    var added = false;
    for (final r in tradeLog.recs) {
      if (r.closed > lastClosed) {
        rows.add([r.closed, r.net, r.fees]);
        if (r.closed > newest) newest = r.closed;
        added = true;
      }
    }
    if (!added) return;
    lastClosed = newest;
    final cut = DateTime.now().millisecondsSinceEpoch - 70 * 86400000;
    rows.removeWhere((r) => r[0] < cut);
    _save();
    notifyListeners();
  }

  MonthSum sum() {
    final now = DateTime.now();
    final s = MonthSum();
    for (final r in rows) {
      final d = DateTime.fromMillisecondsSinceEpoch(r[0].toInt());
      if (d.year != now.year || d.month != now.month) continue;
      final net = r[1].toDouble();
      s.n++;
      if (net > 0) {
        s.wins++;
        s.profit += net;
      } else if (net < 0) {
        s.loss += -net;
      }
      s.fees += r[2].toDouble();
    }
    return s;
  }

  void clear() {
    rows.clear();
    lastClosed = 0;
    _save();
    notifyListeners();
  }
}

final monthStats = MonthStats();
