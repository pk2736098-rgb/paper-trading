import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cloud.dart';

String _hash(String salt, String text) {
  var h = '$salt|$text';
  for (var i = 0; i < 300; i++) {
    h = sha256.convert(utf8.encode('$h|$salt')).toString();
  }
  return h;
}

String _newSalt() {
  final r = Random.secure();
  return base64Url.encode([for (var i = 0; i < 12; i++) r.nextInt(256)]);
}

final RegExp _gmail = RegExp(r'^[a-z0-9._%+\-]+@gmail\.com$');
final RegExp _pin4 = RegExp(r'^\d{4}$');

class AuthStore extends ChangeNotifier {
  bool loaded = false;
  bool loggedIn = false;
  bool unlocked = false;
  bool suppressLock = false;
  String email = '', name = '', photo = '';
  String _salt = '', _pw = '', _pin = '';

  bool get hasAccount => email.isNotEmpty && _pw.isNotEmpty;
  bool get pinSet => _pin.isNotEmpty;
  bool get locked => loggedIn && pinSet && !unlocked;

  String get initial {
    final s = name.isNotEmpty ? name : email;
    return s.isEmpty ? '?' : s.substring(0, 1).toUpperCase();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('auth_v1');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        email = (d['email'] ?? '') as String;
        name = (d['name'] ?? '') as String;
        photo = (d['photo'] ?? '') as String;
        _salt = (d['salt'] ?? '') as String;
        _pw = (d['pw'] ?? '') as String;
        _pin = (d['pin'] ?? '') as String;
        loggedIn = (d['in'] ?? false) as bool;
      } catch (_) {}
    }
    loaded = true;
    unlocked = false;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'auth_v1',
        jsonEncode({
          'email': email,
          'name': name,
          'photo': photo,
          'salt': _salt,
          'pw': _pw,
          'pin': _pin,
          'in': loggedIn
        }));
  }

  String? signUp(String e, String pw, String nm) {
    e = e.trim().toLowerCase();
    if (!_gmail.hasMatch(e)) return 'Sahi Gmail likho (example@gmail.com)';
    if (pw.length < 6) return 'Password kam se kam 6 akshar ka rakho';
    if (hasAccount) return 'Is phone par account pehle se hai. Login karo';
    _salt = _newSalt();
    email = e;
    name = nm.trim().isEmpty ? e.split('@').first : nm.trim();
    _pw = _hash(_salt, 'pw:$pw');
    loggedIn = true;
    unlocked = true;
    _save();
    notifyListeners();
    return null;
  }

  void _adopt(String e, String pw, String nm) {
    if (email != e) {
      _pin = '';
      photo = '';
    }
    _salt = _newSalt();
    email = e;
    name = nm;
    _pw = _hash(_salt, 'pw:$pw');
    loggedIn = true;
    unlocked = true;
    _save();
    notifyListeners();
  }

  Future<String?> signUpOnline(String e, String pw, String nm) async {
    e = e.trim().toLowerCase();
    if (!_gmail.hasMatch(e)) return 'Sahi Gmail likho (example@gmail.com)';
    if (pw.length < 6) return 'Password kam se kam 6 akshar ka rakho';
    final err = await cloud.signUp(e, pw, nm.trim());
    if (err != null) return err;
    final n = cloud.name.isNotEmpty
        ? cloud.name
        : (nm.trim().isEmpty ? e.split('@').first : nm.trim());
    _adopt(e, pw, n);
    return null;
  }

  Future<String?> googleFinish(Uri u) async {
    final err = await cloud.sessionFromUri(u);
    if (err != null) return err;
    final e = cloud.email.toLowerCase();
    final n = cloud.name.isNotEmpty ? cloud.name : e.split('@').first;
    _adopt(e, '', n);
    return null;
  }

  Future<String?> googleNative(String idToken, String? access) async {
    final err = await cloud.sessionFromGoogleToken(idToken, access);
    if (err != null) return err;
    final e = cloud.email.toLowerCase();
    final n = cloud.name.isNotEmpty ? cloud.name : e.split('@').first;
    _adopt(e, '', n);
    return null;
  }

  Future<String?> loginOnline(String e, String pw) async {
    e = e.trim().toLowerCase();
    if (!_gmail.hasMatch(e)) return 'Sahi Gmail likho (example@gmail.com)';
    final err = await cloud.login(e, pw);
    if (err != null) return err;
    final n = cloud.name.isNotEmpty ? cloud.name : e.split('@').first;
    _adopt(e, pw, n);
    return null;
  }

  String? login(String e, String pw) {
    if (!hasAccount) return 'Pehle Sign up karo';
    if (e.trim().toLowerCase() != email || _hash(_salt, 'pw:$pw') != _pw) {
      return 'Gmail ya password galat hai';
    }
    loggedIn = true;
    unlocked = true;
    _save();
    notifyListeners();
    return null;
  }

  void logout() {
    cloud.logout();
    loggedIn = false;
    _save();
    notifyListeners();
  }

  bool verifyPassword(String pw) => hasAccount && _hash(_salt, 'pw:$pw') == _pw;

  String? setPin(String pin) {
    if (!_pin4.hasMatch(pin)) return '4 ank ka MPIN chuno';
    _pin = _hash(_salt, 'pin:$pin');
    unlocked = true;
    _save();
    notifyListeners();
    return null;
  }

  bool checkPin(String pin) => pinSet && _hash(_salt, 'pin:$pin') == _pin;

  void unlock() {
    unlocked = true;
    notifyListeners();
  }

  void lockNow() {
    if (loggedIn && pinSet) {
      unlocked = false;
      notifyListeners();
    }
  }

  void clearPin() {
    _pin = '';
    _save();
    notifyListeners();
  }

  void setName(String n) {
    if (n.trim().isEmpty) return;
    name = n.trim();
    cloud.setName(name);
    _save();
    notifyListeners();
  }

  void setPhoto(String b64) {
    photo = b64;
    _save();
    notifyListeners();
  }

  void removePhoto() {
    photo = '';
    _save();
    notifyListeners();
  }

  Future<String?> removeAccount() async {
    final err = await cloud.deleteAccount();
    if (err != null) return err;
    email = '';
    name = '';
    photo = '';
    _salt = '';
    _pw = '';
    _pin = '';
    loggedIn = false;
    unlocked = true;
    final p = await SharedPreferences.getInstance();
    await p.remove('auth_v1');
    notifyListeners();
    return null;
  }
}

final auth = AuthStore();
