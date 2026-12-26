import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'keep_colors.dart';
import 'lock_paint.dart';

const pkInk = Color(0xFF14161F);
const pkSub = Color(0xFF6A7084);
const pkBlue = Color(0xFF3556E0);
const pkSurf = Color(0xFFF5F7FD);
const pkGreenD = Color(0xFF0E7A52);
const pkGreenL = Color(0xFF2DCB84);
const pkRed = Color(0xFFE5484D);

List<BoxShadow> pkRaised([double k = 1]) => [
      BoxShadow(
          color: Colors.white,
          offset: Offset(-5 * k, -5 * k),
          blurRadius: 12 * k),
      BoxShadow(
          color: const Color(0x4D8E9AC4),
          offset: Offset(6 * k, 8 * k),
          blurRadius: 16 * k),
    ];

// Safed premium background + status bar. Dark/light dono me same rehta hai.
class PinBackdrop extends StatelessWidget {
  final Widget child;
  final Widget? top;
  const PinBackdrop({super.key, required this.child, this.top});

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
                child: Stack(children: [
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(width: 360, child: child),
                    ),
                  ),
                  if (top != null) Positioned(top: 8, left: 14, child: top!),
                ]),
              ),
            ),
          ),
        ),
      );
}

// Keypad (medium size)
class PinKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onDel;
  const PinKeypad({super.key, required this.onDigit, required this.onDel});

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9']
        ])
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final d in row) _Key(text: d, onTap: () => onDigit(d)),
          ]),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const _Key(),
          _Key(text: '0', onTap: () => onDigit('0')),
          _Key(icon: Icons.backspace_outlined, onTap: onDel),
        ]),
      ]);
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
    if (widget.onTap == null) return const SizedBox(width: 66, height: 58);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => down = true),
      onTapUp: (_) => setState(() => down = false),
      onTapCancel: () => setState(() => down = false),
      onTap: widget.onTap,
      child: SizedBox(
        width: 66,
        height: 58,
        child: Center(
          child: AnimatedScale(
            scale: down ? 0.93 : 1.0,
            duration: const Duration(milliseconds: 90),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: pkSurf,
                boxShadow: down ? pkRaised(0.25) : pkRaised(0.55),
              ),
              child: widget.icon != null
                  ? Icon(widget.icon, size: 20, color: pkInk)
                  : Text(widget.text ?? '',
                      style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          color: pkInk)),
            ),
          ),
        ),
      ),
    );
  }
}

// Lock + title + 4 box + keypad. MPIN lock aur MPIN setup dono yahi use karte hain.
class PinCore extends StatefulWidget {
  final String title, subtitle;
  final String? okTitle, okSub;
  final String idleLabel, okLabel, cornerLabel;
  final bool verify, celebrate;
  final Future<String?> Function(String pin) onComplete;
  final ValueChanged<String> onDone;
  final Widget? bottom, footer;
  const PinCore({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onComplete,
    required this.onDone,
    this.okTitle,
    this.okSub,
    this.idleLabel = 'Locked',
    this.okLabel = 'Unlocked',
    this.cornerLabel = 'Secure access',
    this.verify = true,
    this.celebrate = true,
    this.bottom,
    this.footer,
  });
  @override
  State<PinCore> createState() => _PinCoreState();
}

class _PinCoreState extends State<PinCore> with TickerProviderStateMixin {
  String pin = '';
  String err = '';
  bool busy = false;
  bool ok = false;
  late final AnimationController idle;
  late final AnimationController spin;
  late final AnimationController open;
  late final AnimationController shake;
  late final AnimationController bad;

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
        vsync: this, duration: const Duration(milliseconds: 600));
    bad = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200));
  }

  @override
  void dispose() {
    idle.dispose();
    spin.dispose();
    open.dispose();
    shake.dispose();
    bad.dispose();
    super.dispose();
  }

  bool get _checking => busy && widget.verify;

  void _tap(String d) {
    if (busy || ok || pin.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      pin += d;
      err = '';
    });
    if (pin.length == 4) _run();
  }

  void _del() {
    if (busy || ok || pin.isEmpty) return;
    setState(() => pin = pin.substring(0, pin.length - 1));
  }

  Future<void> _run() async {
    final p = pin;
    setState(() => busy = true);
    if (widget.verify) spin.repeat();
    final wait =
        Future.delayed(Duration(milliseconds: widget.verify ? 1100 : 250));
    final res = await widget.onComplete(p);
    await wait;
    if (!mounted) return;
    spin.stop();
    if (res == null) {
      if (widget.celebrate) {
        HapticFeedback.mediumImpact();
        setState(() {
          busy = false;
          ok = true;
        });
        open.forward(from: 0);
        await Future.delayed(const Duration(milliseconds: 1600));
      }
      if (mounted) widget.onDone(p);
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        busy = false;
        pin = '';
        err = res;
      });
      shake.forward(from: 0);
      bad.forward(from: 0);
    }
  }

  // ---------- lock panel ----------
  Widget _status() {
    String txt = widget.idleLabel;
    Color col = pkSub;
    if (ok) {
      txt = widget.okLabel;
      col = pkGreenD;
    } else if (_checking) {
      txt = 'Checking';
      col = pkBlue;
    } else if (err.isNotEmpty) {
      txt = 'Denied';
      col = pkRed;
    }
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
              animation: Listenable.merge([idle, spin, open, shake, bad]),
              builder: (c, _) {
                final b = bad.status == AnimationStatus.dismissed
                    ? 0.0
                    : (bad.value < 0.75 ? 1.0 : (1 - bad.value) / 0.25);
                final dx = sin(shake.value * pi * 7) * 9 * (1 - shake.value);
                return CustomPaint(
                    painter: LockPainter(idle.value, spin.value, open.value,
                        _checking, b, dx));
              },
            ),
          ),
          Positioned(
            left: 22,
            bottom: 12,
            child: Text(widget.cornerLabel,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: pkSub)),
          ),
          Positioned(right: 22, bottom: 12, child: _status()),
        ]),
      );

  // ---------- 4 box ----------
  Widget _box(int i) {
    final filled = i < pin.length;
    final active = !busy && !ok && i == pin.length && pin.length < 4;
    final accent = err.isNotEmpty ? pkRed : pkBlue;
    Widget? inner;
    if (filled) {
      final show = !busy && i == pin.length - 1;
      inner = Text(show ? pin[i] : '•',
          style: const TextStyle(
              fontSize: 28, fontWeight: FontWeight.w700, color: pkInk));
    } else if (active) {
      inner = AnimatedBuilder(
        animation: idle,
        builder: (c, _) => Opacity(
          opacity: ((idle.value * 8) % 1.0) < 0.5 ? 1.0 : 0.0,
          child: Container(width: 2, height: 26, color: accent),
        ),
      );
    }
    Border? border;
    if (active) {
      border = Border.all(color: accent, width: 1.8);
    } else if (_checking) {
      border = Border.all(color: pkBlue.withOpacity(0.55), width: 1.3);
    } else if (filled) {
      border = Border.all(color: const Color(0xFFDDE2F1), width: 1.2);
    }
    return Container(
      width: 54,
      height: 56,
      margin: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pkSurf,
        borderRadius: BorderRadius.circular(17),
        border: border,
        boxShadow: filled ? pkRaised(0.45) : pkRaised(0.75),
      ),
      child: inner,
    );
  }

  Widget _boxes() => AnimatedBuilder(
        animation: shake,
        builder: (c, child) => Transform.translate(
            offset: Offset(
                sin(shake.value * pi * 7) * 9 * (1 - shake.value), 0),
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
                    color: pkGreenL.withOpacity(0.5),
                    blurRadius: 24,
                    offset: const Offset(0, 8)),
              ],
            ),
            child:
                const Icon(Icons.check_rounded, color: Colors.white, size: 46),
          ),
        ),
      );

  Widget _titleBlock() {
    final title = ok ? (widget.okTitle ?? widget.title) : widget.title;
    final sub = ok
        ? (widget.okSub ?? widget.subtitle)
        : (err.isNotEmpty ? err : widget.subtitle);
    final isErr = err.isNotEmpty && !ok;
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
                  color: ok ? pkGreenD : pkInk)),
          const SizedBox(height: 6),
          Text(sub,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isErr ? FontWeight.w700 : FontWeight.w500,
                  color: isErr ? pkRed : pkSub)),
        ],
      ),
    );
  }

  Widget _bottomLine() {
    if (_checking) {
      return const Text('Verifying your code',
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w700, color: pkBlue));
    }
    if (ok || busy) return const SizedBox(height: 16);
    return widget.bottom ?? const SizedBox(height: 16);
  }

  Widget _card() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: pkSurf,
          borderRadius: BorderRadius.circular(38),
          boxShadow: pkRaised(1.2),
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
              child: ok
                  ? Center(key: const ValueKey('tick'), child: _tick())
                  : Center(key: const ValueKey('boxes'), child: _boxes()),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(height: 22, child: Center(child: _bottomLine())),
        ]),
      );

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        _card(),
        if (widget.footer != null) ...[
          const SizedBox(height: 12),
          widget.footer!,
        ],
        const SizedBox(height: 10),
        PinKeypad(onDigit: _tap, onDel: _del),
      ]);
}
