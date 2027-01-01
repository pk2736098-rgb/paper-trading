import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';
import 'cloud.dart';

const _alpha = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

String _chk(String body) {
  var s = 0;
  for (final c in body.codeUnits) {
    s = (s * 31 + c) % 36;
  }
  return _alpha[s];
}

String refCodeFor(String email) {
  final h =
      sha256.convert(utf8.encode('ptpm|${email.toLowerCase()}')).toString();
  final body = h.substring(0, 6).toUpperCase();
  return 'PTPM-$body${_chk(body)}';
}

bool validRef(String code) {
  final c = code.trim().toUpperCase();
  if (!RegExp(r'^PTPM-[0-9A-F]{6}[0-9A-Z]$').hasMatch(c)) return false;
  return c[11] == _chk(c.substring(5, 11));
}

class Bonus extends ChangeNotifier {
  double total = 0;
  final List<String> used = [];
  bool loaded = false;
  int claimedRefs = 0;
  String claimUid = '';
  double carry = 0; // reset se pehle ka P&L: rank score na badle
  String lastDaily = ''; // daily bonus kab liya (YYYY-MM-DD)
  int streak = 0;

  static const dailyRewards = <double>[1000, 1250, 1500, 1750, 2000, 2500, 3000];

  String _ymd(DateTime n) =>
      '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';

  // aaj ka bonus abhi baaki hai? (phone ki date peechhe karne se nahi milega)
  bool get dailyReady => lastDaily.compareTo(_ymd(DateTime.now())) < 0;

  int get nextDay {
    if (lastDaily.isEmpty) return 1;
    final y = _ymd(DateTime.now().subtract(const Duration(days: 1)));
    return lastDaily == y ? streak + 1 : 1;
  }

  double rewardFor(int day) => dailyRewards[(day - 1) % dailyRewards.length];

  double claimDaily() {
    if (!dailyReady) return 0;
    final d = nextDay;
    final amt = rewardFor(d);
    streak = d;
    lastDaily = _ymd(DateTime.now());
    store.cash += amt;
    store.save();
    _save();
    store.refresh();
    notifyListeners();
    return amt;
  }

  Future<void> load() async {
    loaded = true;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('bonus_v1');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        total = (d['t'] as num).toDouble();
        claimedRefs = ((d['c'] ?? 0) as num).toInt();
        claimUid = (d['cu'] ?? '') as String;
        carry = ((d['rc'] ?? 0) as num).toDouble();
        lastDaily = (d['dl'] ?? '') as String;
        streak = ((d['ds'] ?? 0) as num).toInt();
        used
          ..clear()
          ..addAll(List<String>.from(d['u'] as List));
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('bonus_v1', jsonEncode(
        {'t': total, 'u': used, 'c': claimedRefs, 'cu': claimUid, 'rc': carry, 'dl': lastDaily, 'ds': streak}));
  }

  void grant(double amt) {
    total += amt;
    store.cash += amt;
    store.save();
    _save();
    store.refresh();
    notifyListeners();
  }

  String? redeem(String code, String own) {
    final c = code.trim().toUpperCase();
    if (!validRef(c)) return 'Code sahi nahi hai';
    if (c == own) return 'Apna hi code use nahi kar sakte';
    if (used.contains(c)) return 'Ye code pehle use ho chuka hai';
    if (used.length >= 5) return 'Zyada se zyada 5 codes use ho sakte hain';
    used.add(c);
    grant(10000);
    return null;
  }

  Future<String?> redeemOnline(String code) async {
    if (!cloud.on) return 'Pehle online login karo';
    final r = await cloud.redeemReferral(code);
    if (r != 'ok') return r;
    used.add(code.trim().toUpperCase());
    grant(10000);
    return null;
  }

  // Doston ne mera code use kiya to har dost ke $10,000
  Future<void> syncRefs() async {
    if (!cloud.on) return;
    await cloud.loadMe();
    if (claimUid != cloud.uid) {
      claimUid = cloud.uid;
      claimedRefs = 0;
    }
    final n = cloud.refCount;
    if (n > claimedRefs) {
      final add = (n - claimedRefs) * 10000.0;
      claimedRefs = n;
      grant(add);
    } else {
      _save();
    }
  }

  // Balance reset: sirf balance $10,000 + bonus; rank score wahi rahe
  void resetKeep(double pnlSoFar) {
    carry = pnlSoFar;
    store.pos.clear();
    store.orders.clear();
    store.curve.clear();
    store.cash = start + total;
    store.save();
    _save();
    store.refresh();
    notifyListeners();
  }

  void clear() {
    carry = 0;
    lastDaily = '';
    streak = 0;
    total = 0;
    used.clear();
    _save();
    notifyListeners();
  }
}

final bonus = Bonus();

// P&L %, jisme add kiya hua / bonus ka paisa nahi gina jata
double pnlPct() =>
    (store.total - start - bonus.total + bonus.carry) / start * 100;

// Rank balance (equity) se banta hai
double rankEquity() => store.total;
