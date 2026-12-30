import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'trade_log.dart';

class MonthSum {
  int n = 0, wins = 0;
  double profit = 0, loss = 0, fees = 0;
  double get net => profit - loss;
}

String _two(int v) => v.toString().padLeft(2, '0');

// Report ka mahina 1 tarikh subah 3 baje badalta hai
String periodKey(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms)
      .subtract(const Duration(hours: 3));
  return '${d.year}-${_two(d.month)}';
}

String nowKey() => periodKey(DateTime.now().millisecondsSinceEpoch);

// Din subah 3 baje se shuru hota hai
String dayKey(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms)
      .subtract(const Duration(hours: 3));
  return '${d.year}-${_two(d.month)}-${_two(d.day)}';
}

String todayKey() => dayKey(DateTime.now().millisecondsSinceEpoch);

MonthSum sumOfArr(List<num> a) {
  final s = MonthSum();
  if (a.length < 5) return s;
  s.n = a[0].toInt();
  s.wins = a[1].toInt();
  s.profit = a[2].toDouble();
  s.loss = a[3].toDouble();
  s.fees = a[4].toDouble();
  return s;
}

class MonthStats extends ChangeNotifier {
  final List<List<num>> rows = [];
  final Map<String, List<num>> archive = {};
  final Map<String, List<num>> days = {};
  int lastClosed = 0;
  String curKey = '';
  String curDay = '';
  bool _on = false;
  Timer? _timer;

  void _read(SharedPreferences p) {
    final raw = p.getString('month_stats_v1');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        lastClosed = (d['last'] as num).toInt();
        curKey = (d['cur'] ?? '') as String;
        rows
          ..clear()
          ..addAll([
            for (final r in (d['rows'] as List))
              [for (final x in (r as List)) x as num]
          ]);
        final a = d['arch'];
        if (a is Map) {
          archive.clear();
          a.forEach((k, v) {
            archive['$k'] = [for (final x in (v as List)) x as num];
          });
        }
        final dd = d['days'];
        if (dd is Map) {
          days.clear();
          dd.forEach((k, v) {
            days['$k'] = [for (final x in (v as List)) x as num];
          });
        }
      } catch (_) {}
    }
    if (days.isEmpty && rows.isNotEmpty) {
      for (final r in rows) {
        _addDay(r[0].toInt(), r[1].toDouble(), r[2].toDouble());
      }
    }
  }

  Future<void> reloadData() async {
    rows.clear();
    archive.clear();
    days.clear();
    lastClosed = 0;
    curKey = '';
    curDay = '';
    _read(await SharedPreferences.getInstance());
    _scan();
    notifyListeners();
  }

  Future<void> load() async {
    if (_on) return;
    _on = true;
    final p = await SharedPreferences.getInstance();
    _read(p);
    tradeLog.addListener(_scan);
    _scan();
    _roll();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _roll());
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'month_stats_v1',
        jsonEncode({
          'last': lastClosed,
          'cur': curKey,
          'rows': rows,
          'arch': archive,
          'days': days,
        }));
  }

  void _addDay(int ms, double net, double fees) {
    final a = days.putIfAbsent(dayKey(ms), () => <num>[0, 0, 0.0, 0.0, 0.0]);
    a[0] = a[0] + 1;
    if (net > 0) {
      a[1] = a[1] + 1;
      a[2] = a[2] + net;
    } else if (net < 0) {
      a[3] = a[3] + (-net);
    }
    a[4] = a[4] + fees;
  }

  void _scan() {
    var newest = lastClosed;
    var added = false;
    for (final r in tradeLog.recs) {
      if (r.closed > lastClosed) {
        rows.add([r.closed, r.net, r.fees]);
        _addDay(r.closed, r.net, r.fees);
        if (r.closed > newest) newest = r.closed;
        added = true;
      }
    }
    if (added) {
      lastClosed = newest;
      _save();
      notifyListeners();
    }
    _roll();
  }

  MonthSum _sumFor(String key) {
    final s = MonthSum();
    for (final r in rows) {
      if (periodKey(r[0].toInt()) != key) continue;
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

  // Naya mahina ya naya din shuru hote hi purana report archive me jata hai
  void _roll() {
    final now = nowKey();
    var changed = false;
    final old = <String>{};
    for (final r in rows) {
      final k = periodKey(r[0].toInt());
      if (k.compareTo(now) < 0) old.add(k);
    }
    for (final k in old) {
      if (!archive.containsKey(k)) {
        final s = _sumFor(k);
        archive[k] = [s.n, s.wins, s.profit, s.loss, s.fees];
      }
      changed = true;
    }
    if (old.isNotEmpty) {
      rows.removeWhere((r) => periodKey(r[0].toInt()).compareTo(now) < 0);
    }
    if (curKey != now) {
      curKey = now;
      changed = true;
    }
    final td = todayKey();
    if (curDay != td) {
      curDay = td;
      changed = true;
    }
    final cut =
        dayKey(DateTime.now().millisecondsSinceEpoch - 400 * 86400000);
    final before = days.length;
    days.removeWhere((k, v) => k.compareTo(cut) < 0);
    if (days.length != before) changed = true;
    if (changed) {
      _save();
      notifyListeners();
    }
  }

  MonthSum sum() => _sumFor(nowKey());

  MonthSum dayOf(String key) {
    final a = days[key];
    return a == null ? MonthSum() : sumOfArr(a);
  }

  void clear() {
    rows.clear();
    days.clear();
    lastClosed = 0;
    _save();
    notifyListeners();
  }
}

final monthStats = MonthStats();
