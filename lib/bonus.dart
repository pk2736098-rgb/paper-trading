import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';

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

  Future<void> load() async {
    loaded = true;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('bonus_v1');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        total = (d['t'] as num).toDouble();
        used
          ..clear()
          ..addAll(List<String>.from(d['u'] as List));
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('bonus_v1', jsonEncode({'t': total, 'u': used}));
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
    grant(1000);
    return null;
  }

  void clear() {
    total = 0;
    used.clear();
    _save();
    notifyListeners();
  }
}

final bonus = Bonus();
