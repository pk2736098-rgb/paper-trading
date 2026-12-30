import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';
import 'trade_log.dart';
import 'bonus.dart';
import 'month_stats.dart';

// Har Gmail ka trading data alag save hota hai.
// Gmail badalne par purane ka data rakh liya jata hai, naye ka wapas aata hai.
const _keys = ['account_v3', 'trade_log_v1', 'bonus_v1', 'month_stats_v1'];
const _freshBonus = '{"t":0.0,"u":[],"c":0,"cu":""}';

String _snapKey(String email) => 'snap_${email.trim().toLowerCase()}';

class AcctData {
  Future<void> switchTo(String prev, String now) async {
    now = now.trim().toLowerCase();
    prev = prev.trim().toLowerCase();
    if (now.isEmpty || prev == now) return;
    final p = await SharedPreferences.getInstance();
    if (prev.isNotEmpty) {
      final snap = <String, String>{};
      for (final k in _keys) {
        final v = p.getString(k);
        if (v != null) snap[k] = v;
      }
      await p.setString(_snapKey(prev), jsonEncode(snap));
    }
    // memory saaf (ye prefs me khali likh sakta hai, snapshot ban chuka hai)
    store.reset();
    tradeLog.clearAll();
    bonus.clear();
    await Future.delayed(const Duration(milliseconds: 150));
    for (final k in _keys) {
      await p.remove(k);
    }
    final raw = p.getString(_snapKey(now));
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        for (final k in _keys) {
          final v = m[k];
          if (v is String) await p.setString(k, v);
        }
      } catch (_) {}
    }
    if (p.getString('bonus_v1') == null) {
      await p.setString('bonus_v1', _freshBonus);
    }
    await store.load();
    await tradeLog.load();
    await bonus.load();
    await monthStats.reloadData();
  }

  Future<void> forget(String email) async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_snapKey(email));
  }
}

final acctData = AcctData();
