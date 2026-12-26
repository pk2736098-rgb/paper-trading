import 'dart:convert';
import 'package:flutter/material.dart';
import 'auth.dart';
import 'pin_ui.dart';

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});
  @override
  State<PinLockScreen> createState() => _PinLockState();
}

class _PinLockState extends State<PinLockScreen> {
  String get _who {
    final n = auth.name.trim();
    if (n.isNotEmpty) return n.split(' ').first;
    final e = auth.email;
    return e.isEmpty ? '' : e.split('@').first;
  }

  Future<void> _forgot() async {
    final ctl = TextEditingController();
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: const Text('Forgot MPIN?'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text(
                    'Enter your account password. Your MPIN will be removed.'),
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
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Wrong password')));
    }
  }

  Widget _avatar() {
    final photo = auth.photo;
    return Container(
      width: 44,
      height: 44,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFDDE3F5),
        boxShadow: [
          BoxShadow(
              color: pkBlue.withOpacity(0.25),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: photo.isEmpty
          ? Container(
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF5B7BFF), Color(0xFF2A44C8)]),
              ),
              child: Text(auth.initial,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            )
          : CircleAvatar(backgroundImage: MemoryImage(base64Decode(photo))),
    );
  }

  Widget _userPill() {
    final e = auth.email;
    final handle = e.isEmpty ? 'Pro Max' : '@${e.split('@').first}';
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: pkSurf,
        borderRadius: BorderRadius.circular(34),
        boxShadow: pkRaised(0.9),
      ),
      child: Row(children: [
        _avatar(),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_who.isEmpty ? 'Paper Trading' : _who,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: pkInk)),
                const Text('Paper Trading Pro Max',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: pkSub)),
              ]),
        ),
        const SizedBox(width: 8),
        Container(
          constraints: const BoxConstraints(maxWidth: 130),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE7EBF7), Color(0xFFF8F9FE)]),
            border: Border.all(color: Colors.white, width: 1),
          ),
          child: Text(handle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w700, color: pkBlue)),
        ),
      ]),
    );
  }

  Widget _forgotLink() => GestureDetector(
        onTap: _forgot,
        behavior: HitTestBehavior.opaque,
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Text('Forgot MPIN?  ',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w500, color: pkSub)),
          Text('Reset',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: pkBlue)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final who = _who;
    return PinBackdrop(
      child: PinCore(
        title: who.isEmpty ? 'Welcome back' : 'Welcome back, $who',
        subtitle: 'Enter your 4-digit MPIN',
        okTitle: who.isEmpty ? "You're in" : "You're in, $who",
        okSub: 'Identity confirmed. Your account is open.',
        onComplete: (p) async =>
            auth.checkPin(p) ? null : 'Wrong MPIN. Please try again.',
        onDone: (_) => auth.unlock(),
        bottom: _forgotLink(),
        footer: _userPill(),
      ),
    );
  }
}
