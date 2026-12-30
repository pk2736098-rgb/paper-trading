import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'cloud.dart';
import 'common.dart';
import 'trade_log.dart';
import 'bonus.dart';
import 'month_stats.dart';

// Har Gmail ka trading data alag save hota hai (phone me) aur server par
// backup bhi hota hai. Naya phone / reinstall par login karte hi data wapas.
const _keys = ['account_v3', 'trade_log_v1', 'bonus_v1', 'month_stats_v1'];
const _freshBonus = '{"t":0.0,"u":[],"c":0,"cu":""}';

String _snapKey(String email) => 'snap_${email.trim().toLowerCase()}';

class AcctData {
  bool busy = false;
  Timer? _timer;
  String _last = '';
  int _lastAt = 0;

  // App chalu hone par ek baar. Har 40 second me change ho to backup.
  Future<void> start() async {
    final p = await SharedPreferences.getInstance();
    final em = cloud.email.trim().toLowerCase();
    if (em.isNotEmpty && p.getString('data_owner') == null) {
      await p.setString('data_owner', em);
    }
    _timer ??= Timer.periodic(const Duration(seconds: 40), (_) => backup());
  }

  Future<Map<String, String>> _collect(SharedPreferences p) async {
    final m = <String, String>{};
    for (final k in _keys) {
      final v = p.getString(k);
      if (v != null) m[k] = v;
    }
    return m;
  }

  Future<void> backup({bool force = false}) async {
    if (busy || !cloud.on) return;
    final em = cloud.email.trim().toLowerCase();
    if (em.isEmpty) return;
    final p = await SharedPreferences.getInstance();
    // sirf usi Gmail ka data upload ho jiska ye data hai
    if (p.getString('data_owner') != em) return;
    final snap = await _collect(p);
    if (snap.isEmpty) return;
    final j = jsonEncode(snap);
    if (!force && j == _last) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && now - _lastAt < 20000) return;
    _lastAt = now;
    final ts = await cloud.pushBackup(snap);
    if (ts != null) {
      _last = j;
      await p.setInt('bk_ts_$em', ts);
    }
  }

  Future<void> _apply(SharedPreferences p, Map<String, String>? data) async {
    store.reset();
    tradeLog.clearAll();
    bonus.clear();
    await Future.delayed(const Duration(milliseconds: 150));
    for (final k in _keys) {
      await p.remove(k);
    }
    if (data != null) {
      for (final k in _keys) {
        final v = data[k];
        if (v != null) await p.setString(k, v);
      }
    }
    if (p.getString('bonus_v1') == null) {
      await p.setString('bonus_v1', _freshBonus);
    }
    await store.load();
    await tradeLog.load();
    await bonus.load();
    await monthStats.reloadData();
  }

  // Login ke baad: Gmail badla ho to phone ka uska data laao
  Future<void> switchTo(String prev, String now) async {
    now = now.trim().toLowerCase();
    prev = prev.trim().toLowerCase();
    if (now.isEmpty) return;
    busy = true;
    try {
      final p = await SharedPreferences.getInstance();
      if (prev != now) {
        if (prev.isNotEmpty) {
          await p.setString(_snapKey(prev), jsonEncode(await _collect(p)));
        }
        Map<String, String>? snap;
        final raw = p.getString(_snapKey(now));
        if (raw != null) {
          try {
            snap = Map<String, String>.from(jsonDecode(raw) as Map);
          } catch (_) {}
        }
        await _apply(p, snap);
        _last = '';
      }
      await p.setString('data_owner', now);
    } finally {
      busy = false;
    }
  }

  // Server par backup ho to (naya phone / reinstall) wahi wapas laao
  Future<void> restoreFromCloud() async {
    if (!cloud.on) return;
    final em = cloud.email.trim().toLowerCase();
    if (em.isEmpty) return;
    bool push = false;
    busy = true;
    try {
      final row = await cloud.pullBackup();
      if (row == null) return;
      final p = await SharedPreferences.getInstance();
      if (row.isEmpty) {
        push = true;
        return;
      }
      final localTs = p.getInt('bk_ts_$em') ?? 0;
      var srvTs = 0;
      try {
        srvTs = DateTime.parse('${row['updated_at']}').millisecondsSinceEpoch;
      } catch (_) {}
      final d = row['data'];
      if (srvTs > localTs && d is Map) {
        final m = <String, String>{};
        d.forEach((k, v) {
          if (v is String) m['$k'] = v;
        });
        await _apply(p, m);
        await p.setString('data_owner', em);
        await p.setInt('bk_ts_$em', srvTs);
        _last = '';
      } else {
        push = true;
      }
    } finally {
      busy = false;
      if (push) await backup(force: true);
    }
  }

  Future<void> forget(String email) async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_snapKey(email));
    await p.remove('bk_ts_${email.trim().toLowerCase()}');
  }
}

final acctData = AcctData();
