import 'dart:convert';
import 'package:flutter/material.dart';
import 'common.dart';
import 'auth.dart';

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});
  @override
  State<PinLockScreen> createState() => _PinLockState();
}

class _PinLockState extends State<PinLockScreen> {
  String pin = '';
  String err = '';

  void _tap(String d) {
    if (pin.length >= 4) return;
    setState(() {
      pin += d;
      err = '';
    });
    if (pin.length == 4) {
      if (auth.checkPin(pin)) {
        auth.unlock();
      } else {
        setState(() {
          pin = '';
          err = 'MPIN galat hai';
        });
      }
    }
  }

  void _del() {
    if (pin.isEmpty) return;
    setState(() => pin = pin.substring(0, pin.length - 1));
  }

  Future<void> _forgot() async {
    final ctl = TextEditingController();
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: const Text('MPIN bhool gaye?'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Account ka password dalo. MPIN hata diya jayega.'),
                TextField(
                    controller: ctl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password')),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('OK')),
              ],
            ));
    if (!mounted || ok != true) return;
    if (auth.verifyPassword(ctl.text)) {
      auth.clearPin();
      auth.unlock();
    } else {
      setState(() => err = 'Password galat hai');
    }
  }

  Widget _key(String t, {VoidCallback? onTap, IconData? icon}) => Padding(
        padding: const EdgeInsets.all(8),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 70,
            height: 70,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: onTap == null
                    ? Colors.transparent
                    : const Color(0xFF1A2032)),
            child: icon != null
                ? Icon(icon, size: 26)
                : Text(t,
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.w600)),
          ),
        ),
      );

  Widget _pad() => Column(mainAxisSize: MainAxisSize.min, children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9']
        ])
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final d in row) _key(d, onTap: () => _tap(d)),
          ]),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _key('', onTap: null),
          _key('0', onTap: () => _tap('0')),
          _key('', icon: Icons.backspace_outlined, onTap: _del),
        ]),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: const Color(0xFF1A2032),
                  backgroundImage: auth.photo.isEmpty
                      ? null
                      : MemoryImage(base64Decode(auth.photo)),
                  child: auth.photo.isEmpty
                      ? const Icon(Icons.lock_outline, size: 34)
                      : null,
                ),
                const SizedBox(height: 14),
                const Text('Paper Trading Pro Max',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text('MPIN dalo', style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 18),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < 4; i++)
                    Container(
                      width: 16,
                      height: 16,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < pin.length
                              ? const Color(0xFFF5C84C)
                              : Colors.transparent,
                          border: Border.all(
                              color: const Color(0xFFF5C84C), width: 1.6)),
                    ),
                ]),
                SizedBox(
                    height: 30,
                    child: Center(
                        child: Text(err,
                            style: const TextStyle(color: Color(0xFFEF4444))))),
                _pad(),
                TextButton(
                    onPressed: _forgot, child: const Text('MPIN bhool gaye?')),
              ]),
            ),
          ),
        ),
      );
}
