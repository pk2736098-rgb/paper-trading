import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'auth.dart';
import 'keep_colors.dart';
import 'lock_paint.dart';

const _ink = Color(0xFF14161F);
const _sub = Color(0xFF6A7084);
const _blue = Color(0xFF3556E0);
const _surf = Color(0xFFF5F7FD);
const _greenD = Color(0xFF0E7A52);
const _greenL = Color(0xFF2DCB84);

List<BoxShadow> _raised([double k = 1]) => [
      BoxShadow(
          color: Colors.white,
          offset: Offset(-5 * k, -5 * k),
          blurRadius: 12 * k),
      BoxShadow(
          color: const Color(0x4D8E9AC4),
          offset: Offset(6 * k, 8 * k),
          blurRadius: 16 * k),
    ];

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});
  @override
  State<PinLockScreen> createState() => _PinLockState();
}

class _PinLockState extends State<PinLockScreen> with TickerProviderStateMixin {
  String pin = '';
  String err = '';
  int phase = 0; // 0 = MPIN dalo, 1 = checking, 2 = unlocked
  late final AnimationController idle;
  late final AnimationController spin;
  late final AnimationController open;
  late final AnimationController shake;

  @override
  void initState() {
    super.initState();
    idle = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3600))
      ..repeat();
    spin = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    open = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    shake = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
  }

  @override
  void dispose() {
    idle.dispose();
    spin.dispose();
    open.dispose();
    shake.dispose();
    super.dispose();
  }

  String get _who {
    final n = auth.name.trim();
    if (n.isNotEmpty) return n.split(' ').first;
    final e = auth.email;
    return e.isEmpty ? '' : e.split('@').first;
  }

  void _tap(String d) {
    if (phase != 0 || pin.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      pin += d;
      err = '';
    });
    if (pin.length == 4) _verify();
  }

  void _del() {
    if (phase != 0 || pin.isEmpty) return;
    setState(() => pin = pin.substring(0, pin.length - 1));
  }

  Future<void> _verify() async {
    setState(() => phase = 1);
    spin.repeat();
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    spin.stop();
    if (auth.checkPin(pin)) {
      HapticFeedback.mediumImpact();
      setState(() => phase = 2);
      open.forward(from: 0);
      await Future.delayed(const Duration(milliseconds: 1600));
      if (mounted) auth.unlock();
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        phase = 0;
        pin = '';
        err = 'Galat MPIN, dobara try karo';
      });
      shake.forward(from: 0);
    }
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

  // ---------- upar ka 3D taala wala panel ----------
  Widget _status() {
    final txt = phase == 0 ? 'Locked' : (phase == 1 ? 'Checking' : 'Unlocked');
    final col = phase == 0 ? _sub : (phase == 1 ? _blue : _greenD);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: col)),
      const SizedBox(width: 6),
      Text(txt,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w600, color: col)),
    ]);
  }

  Widget _lockPanel() => Container(
        height: 188,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE4E8F5), Color(0xFFF7F8FD)]),
          border: Border.all(color: Colors.white.withOpacity(0.85), width: 1.2),
        ),
        child: Stack(children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: Listenable.merge([idle, spin, open]),
              builder: (c, _) => CustomPaint(
                  painter: LockPainter(
                      idle.value, spin.value, open.value, phase == 1)),
            ),
          ),
          const Positioned(
            left: 22,
            bottom: 12,
            child: Text('Secure access',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: _sub)),
          ),
          Positioned(right: 22, bottom: 12, child: _status()),
        ]),
      );

  // ---------- 4 box ----------
  Widget _box(int i) {
    final filled = i < pin.length;
    final active = phase == 0 && i == pin.length && pin.length < 4;
    Widget? inner;
    if (filled) {
      final show = phase == 0 && i == pin.length - 1;
      inner = Text(show ? pin[i] : '•',
          style: const TextStyle(
              fontSize: 28, fontWeight: FontWeight.w700, color: _ink));
    } else if (active) {
      inner = AnimatedBuilder(
        animation: idle,
        builder: (c, _) => Opacity(
          opacity: ((idle.value * 8) % 1.0) < 0.5 ? 1.0 : 0.0,
          child: Container(width: 2, height: 26, color: _blue),
        ),
      );
    }
    Border? border;
    if (active) {
      border = Border.all(color: _blue, width: 1.8);
    } else if (phase == 1) {
      border = Border.all(color: _blue.withOpacity(0.55), width: 1.3);
    } else if (filled) {
      border = Border.all(color: const Color(0xFFDDE2F1), width: 1.2);
    }
    return Container(
      width: 54,
      height: 56,
      margin: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _surf,
        borderRadius: BorderRadius.circular(17),
        border: border,
        boxShadow: filled ? _raised(0.45) : _raised(0.75),
      ),
      child: inner,
    );
  }

  Widget _boxes() => AnimatedBuilder(
        animation: shake,
        builder: (c, child) => Transform.translate(
            offset: Offset(
                sin(shake.value * pi * 5) * 10 * (1 - shake.value), 0),
            child: child),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (var i = 0; i < 4; i++) _box(i)]),
      );

  Widget _tick() => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 700),
        curve: Curves.elasticOut,
        builder: (c, v, _) => Transform.scale(
          scale: v,
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF47DB95), Color(0xFF0E9A5F)]),
              border:
                  Border.all(color: Colors.white.withOpacity(0.55), width: 1.2),
              boxShadow: [
                BoxShadow(
                    color: _greenL.withOpacity(0.5),
                    blurRadius: 24,
                    offset: const Offset(0, 8)),
              ],
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 46),
          ),
        ),
      );

  Widget _titleBlock() {
    final ok = phase == 2;
    final who = _who;
    final title = ok
        ? (who.isEmpty ? "You're in" : "You're in, $who")
        : (who.isEmpty ? 'Welcome back' : 'Welcome back, $who');
    final sub = ok
        ? 'Identity confirmed. Your account is open.'
        : (err.isNotEmpty ? err : 'Enter your 4-digit MPIN');
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Column(
        key: ValueKey('$ok$err'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: ok ? _greenD : _ink)),
          const SizedBox(height: 6),
          Text(sub,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: err.isNotEmpty && !ok
                      ? const Color(0xFFE5484D)
                      : _sub)),
        ],
      ),
    );
  }

  Widget _bottomLine() {
    if (phase == 1) {
      return const Text('Verifying your code',
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w700, color: _blue));
    }
    if (phase == 2) return const SizedBox(height: 16);
    return GestureDetector(
      onTap: _forgot,
      behavior: HitTestBehavior.opaque,
      child: const Row(mainAxisSize: MainAxisSize.min, children: [
        Text('MPIN bhool gaye?  ',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w500, color: _sub)),
        Text('Reset karo',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: _blue)),
      ]),
    );
  }

  Widget _card() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _surf,
          borderRadius: BorderRadius.circular(38),
          boxShadow: _raised(1.2),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _lockPanel(),
          const SizedBox(height: 16),
          _titleBlock(),
          const SizedBox(height: 16),
          SizedBox(
            height: 72,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: phase == 2
                  ? Center(key: const ValueKey('tick'), child: _tick())
                  : Center(key: const ValueKey('boxes'), child: _boxes()),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(height: 22, child: Center(child: _bottomLine())),
        ]),
      );

  // ---------- neeche user wali pill ----------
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
              color: _blue.withOpacity(0.25),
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
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: _surf,
        borderRadius: BorderRadius.circular(36),
        boxShadow: _raised(0.9),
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
                        color: _ink)),
                const Text('Paper Trading Pro Max',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w500, color: _sub)),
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
                  fontSize: 12.5, fontWeight: FontWeight.w700, color: _blue)),
        ),
      ]),
    );
  }

  // ---------- keypad ----------
  Widget _pad() => Column(mainAxisSize: MainAxisSize.min, children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9']
        ])
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final d in row) _Key(text: d, onTap: () => _tap(d)),
          ]),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const _Key(),
          _Key(text: '0', onTap: () => _tap('0')),
          _Key(icon: Icons.backspace_outlined, onTap: _del),
        ]),
      ]);

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: KeepColors(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFF9FAFE),
                      Color(0xFFEEF1FA),
                      Color(0xFFDDE4F7)
                    ]),
              ),
              child: SafeArea(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 360,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        _card(),
                        const SizedBox(height: 14),
                        _userPill(),
                        const SizedBox(height: 14),
                        _pad(),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Key extends StatefulWidget {
  final String? text;
  final IconData? icon;
  final VoidCallback? onTap;
  const _Key({this.text, this.icon, this.onTap});
  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return const SizedBox(width: 72, height: 70);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => down = true),
      onTapUp: (_) => setState(() => down = false),
      onTapCancel: () => setState(() => down = false),
      onTap: widget.onTap,
      child: SizedBox(
        width: 72,
        height: 70,
        child: Center(
          child: AnimatedScale(
            scale: down ? 0.93 : 1.0,
            duration: const Duration(milliseconds: 90),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _surf,
                boxShadow: down ? _raised(0.3) : _raised(0.7),
              ),
              child: widget.icon != null
                  ? Icon(widget.icon, size: 23, color: _ink)
                  : Text(widget.text ?? '',
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: _ink)),
            ),
          ),
        ),
      ),
    );
  }
}
