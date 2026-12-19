import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'common.dart';
import 'auth.dart';
import 'theme_mode.dart';
import 'trade_log.dart';
import 'watch.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late bool signup;
  String err = '';
  final nameCtl = TextEditingController();
  final emailCtl = TextEditingController();
  final pwCtl = TextEditingController();
  final pw2Ctl = TextEditingController();

  @override
  void initState() {
    super.initState();
    signup = !auth.hasAccount;
  }

  @override
  void dispose() {
    nameCtl.dispose();
    emailCtl.dispose();
    pwCtl.dispose();
    pw2Ctl.dispose();
    super.dispose();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  // ---------- sign up / login ----------

  void _submit() {
    FocusScope.of(context).unfocus();
    String? e;
    if (signup) {
      if (pwCtl.text != pw2Ctl.text) {
        setState(() => err = 'Dono password same nahi hain');
        return;
      }
      e = auth.signUp(emailCtl.text, pwCtl.text, nameCtl.text);
    } else {
      e = auth.login(emailCtl.text, pwCtl.text);
    }
    setState(() => err = e ?? '');
    if (e == null) {
      pwCtl.clear();
      pw2Ctl.clear();
    }
  }

  Widget _seg(String t, bool on, VoidCallback f) => Expanded(
        child: GestureDetector(
          onTap: f,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: on ? const Color(0xFF2B4FB8) : const Color(0xFF1A2032),
                borderRadius: BorderRadius.circular(10)),
            child: Text(t,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ),
      );

  Widget _form() => box(
        r: 18,
        pad: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _seg('Sign up', signup, () => setState(() {
                  signup = true;
                  err = '';
                })),
            const SizedBox(width: 8),
            _seg('Login', !signup, () => setState(() {
                  signup = false;
                  err = '';
                })),
          ]),
          const SizedBox(height: 14),
          if (signup)
            TextField(
                controller: nameCtl,
                decoration: const InputDecoration(
                    labelText: 'Naam (optional)',
                    prefixIcon: Icon(Icons.person_outline))),
          TextField(
              controller: emailCtl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  labelText: 'Gmail',
                  hintText: 'example@gmail.com',
                  prefixIcon: Icon(Icons.mail_outline))),
          TextField(
              controller: pwCtl,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline))),
          if (signup)
            TextField(
                controller: pw2Ctl,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Password dobara',
                    prefixIcon: Icon(Icons.lock_outline))),
          if (err.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(err,
                    style: const TextStyle(color: Color(0xFFEF4444)))),
          const SizedBox(height: 14),
          SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                  onPressed: _submit,
                  child: Text(signup ? 'Account banao' : 'Login'))),
          const SizedBox(height: 10),
          const Text(
              'Ye account sirf is phone me save hota hai (Google server par nahi). Login zaruri nahi hai.',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
        ]),
      );

  // ---------- dialogs ----------

  Future<bool> _confirm(String title, String body) async {
    final r = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(title),
              content: Text(body),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Nahi')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Haan')),
              ],
            ));
    return r == true;
  }

  Future<String?> _askText(String title, String initial) async {
    final ctl = TextEditingController(text: initial);
    return showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(title),
              content: TextField(controller: ctl, autofocus: true),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, ctl.text),
                    child: const Text('Save')),
              ],
            ));
  }

  Future<String?> _askPin(String title) async {
    final ctl = TextEditingController();
    return showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(title),
              content: TextField(
                controller: ctl,
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, letterSpacing: 8),
                decoration: const InputDecoration(counterText: ''),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, ctl.text),
                    child: const Text('OK')),
              ],
            ));
  }

  Future<void> _setPin() async {
    if (auth.pinSet) {
      final old = await _askPin('Purana MPIN');
      if (!mounted || old == null) return;
      if (!auth.checkPin(old)) {
        _snack('Purana MPIN galat hai');
        return;
      }
    }
    final a = await _askPin('Naya MPIN (4 ank)');
    if (!mounted || a == null) return;
    final b = await _askPin('MPIN dobara dalo');
    if (!mounted || b == null) return;
    if (a != b) {
      _snack('Dono MPIN alag hain');
      return;
    }
    final e = auth.setPin(a);
    _snack(e ?? 'MPIN chalu ho gaya');
  }

  Future<void> _offPin() async {
    final old = await _askPin('MPIN dalo');
    if (!mounted || old == null) return;
    if (!auth.checkPin(old)) {
      _snack('MPIN galat hai');
      return;
    }
    auth.clearPin();
    _snack('MPIN band kar diya');
  }

  Future<void> _rename() async {
    final n = await _askText('Naam badlo', auth.name);
    if (n != null) auth.setName(n);
  }

  Future<void> _pickPhoto() async {
    auth.suppressLock = true;
    try {
      final x = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 400,
          maxHeight: 400,
          imageQuality: 75);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      auth.setPhoto(base64Encode(bytes));
    } catch (_) {
      _snack('Photo nahi mili');
    } finally {
      auth.suppressLock = false;
    }
  }

  Future<void> _clearHistory() async {
    if (await _confirm('History saaf karo?', 'Saare purane trades hat jayenge.')) {
      tradeLog.clearHistory();
      _snack('History saaf ho gayi');
    }
  }

  Future<void> _resetAccount() async {
    if (await _confirm('Practice account reset?',
        'Balance wapas \$10,000 ho jayega aur saari positions aur history hat jayegi.')) {
      store.reset();
      tradeLog.clearAll();
      _snack('Account reset ho gaya');
    }
  }

  Future<void> _deleteAccount() async {
    if (await _confirm('Account delete karo?',
        'Gmail, password, MPIN aur photo is phone se hat jayenge.')) {
      await auth.removeAccount();
      if (!mounted) return;
      setState(() => signup = true);
    }
  }

  // ---------- profile ----------

  Widget _tile(IconData icon, String title,
          {String? sub, Widget? trailing, VoidCallback? onTap, Color? color}) =>
      box(
        pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        margin: const EdgeInsets.only(bottom: 10),
        onTap: onTap,
        child: Row(children: [
          Icon(icon, color: color ?? const Color(0xFF9DB4FF), size: 22),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: color)),
                if (sub != null)
                  Text(sub,
                      style:
                          const TextStyle(color: Colors.grey, fontSize: 12.5)),
              ])),
          if (trailing != null) trailing,
        ]),
      );

  Widget _head() => box(
        r: 18,
        pad: const EdgeInsets.all(18),
        margin: const EdgeInsets.only(bottom: 14),
        child: Column(children: [
          CircleAvatar(
            radius: 46,
            backgroundColor: const Color(0xFF2B4FB8),
            backgroundImage: auth.photo.isEmpty
                ? null
                : MemoryImage(base64Decode(auth.photo)),
            child: auth.photo.isEmpty
                ? Text(auth.initial,
                    style: const TextStyle(
                        fontSize: 36, fontWeight: FontWeight.bold))
                : null,
          ),
          const SizedBox(height: 12),
          Text(auth.name,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text(auth.email, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          Wrap(spacing: 10, children: [
            OutlinedButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Photo badlo')),
            if (auth.photo.isNotEmpty)
              TextButton(
                  onPressed: auth.removePhoto,
                  child: const Text('Photo hatao')),
          ]),
        ]),
      );

  Widget _profile() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _head(),
        _tile(Icons.edit_outlined, 'Naam badlo',
            sub: auth.name, onTap: _rename),
        _tile(Icons.pin_outlined, 'MPIN lock',
            sub: auth.pinSet
                ? 'Chalu (app kholte hi poochega)'
                : 'Band',
            trailing: Switch(
                value: auth.pinSet,
                onChanged: (v) => v ? _setPin() : _offPin()),
            onTap: () => auth.pinSet ? _offPin() : _setPin()),
        if (auth.pinSet)
          _tile(Icons.password_outlined, 'MPIN badlo', onTap: _setPin),
        _tile(Icons.dark_mode_outlined, 'Dark mode',
            trailing: ValueListenableBuilder<bool>(
                valueListenable: darkMode,
                builder: (c, d, _) =>
                    Switch(value: d, onChanged: (_) => toggleTheme())),
            onTap: toggleTheme),
        _tile(Icons.history, 'Trade history saaf karo',
            sub: 'Sirf pichhle 5 din ki history rakhi jaati hai',
            onTap: _clearHistory),
        _tile(Icons.restart_alt, 'Practice account reset',
            sub: 'Balance wapas \$10,000', onTap: _resetAccount),
        _tile(Icons.logout, 'Logout', onTap: auth.logout),
        _tile(Icons.delete_outline, 'Account delete karo',
            color: const Color(0xFFEF4444), onTap: _deleteAccount),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Center(
              child: Text(
                  'Paper Trading Pro Max v1.0\nNakli paisa, asli bhav',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 12))),
        ),
      ]);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: auth,
        builder: (context, _) => auth.loggedIn ? _profile() : _form(),
      );
}
