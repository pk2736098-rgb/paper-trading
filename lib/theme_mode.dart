import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth.dart';

const double kSwitchW = 80;
const double kSwitchH = 36;

final ValueNotifier<bool> darkMode = ValueNotifier<bool>(true);
// 0 = dark, 1 = light (toggle ke dauran beech ki value)
final ValueNotifier<double> themeT = ValueNotifier<double>(0.0);
final LayerLink themeLink = LayerLink();
bool _themeJump = false;

Future<void> loadTheme() async {
  final p = await SharedPreferences.getInstance();
  final d = p.getBool('theme_dark_v2') ?? true;
  if (d != darkMode.value) {
    _themeJump = true;
    darkMode.value = d;
  }
}

Future<void> toggleTheme() async {
  darkMode.value = !darkMode.value;
  final p = await SharedPreferences.getInstance();
  await p.setBool('theme_dark_v2', darkMode.value);
}

// ---------- helpers ----------

double _u(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0).toDouble();

Color _a(Color c, double o) =>
    c.withAlpha((255 * o).clamp(0, 255).round());

Color _kc(List<Color> cs, List<double> ts, double t) {
  if (t <= ts.first) return cs.first;
  for (var i = 1; i < ts.length; i++) {
    if (t <= ts[i]) {
      final u = (t - ts[i - 1]) / (ts[i] - ts[i - 1]);
      return Color.lerp(cs[i - 1], cs[i], u)!;
    }
  }
  return cs.last;
}

// ---------- rang ke matrix ----------

const List<double> _ident = <double>[
  1, 0, 0, 0, 0, //
  0, 1, 0, 0, 0, //
  0, 0, 1, 0, 0, //
  0, 0, 0, 1, 0,
];

// Dark: neela-kaala -> neutral kaala (video jaisa)
const List<double> _darkGrade = <double>[
  1, 0, 0, 0, 9, //
  0, 1, 0, 0, 5, //
  0, 0, 0.97, 0, 0, //
  0, 0, 0, 1, 0,
];

// Light: rang ulte (hue wahi rehta hai)
const List<double> _lightFlip = <double>[
  0.574, -1.430, -0.144, 0, 255, //
  -0.426, -0.430, -0.144, 0, 255, //
  -0.426, -1.430, 0.856, 0, 255, //
  0, 0, 0, 1, 0,
];

List<double> _lerpMat(List<double> a, List<double> b, double t) =>
    [for (var i = 0; i < 20; i++) a[i] + (b[i] - a[i]) * t];

List<double> appMatrix(double t) => _lerpMat(_darkGrade, _lightFlip, t);
List<double> restoreMatrix(double t) => _lerpMat(_ident, _lightFlip, t);

// ---------- poore app ka theme layer ----------

class AppTheme extends StatefulWidget {
  final Widget child;
  const AppTheme({super.key, required this.child});
  @override
  State<AppTheme> createState() => _AppThemeState();
}

class _AppThemeState extends State<AppTheme>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
      value: darkMode.value ? 0.0 : 1.0);

  @override
  void initState() {
    super.initState();
    themeT.value = c.value;
    c.addListener(() => themeT.value = c.value);
    darkMode.addListener(_sync);
  }

  void _sync() {
    final to = darkMode.value ? 0.0 : 1.0;
    if (_themeJump) {
      _themeJump = false;
      c.value = to;
      return;
    }
    c.animateTo(to, curve: Curves.easeInOutCubic);
  }

  @override
  void dispose() {
    darkMode.removeListener(_sync);
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
        valueListenable: themeT,
        child: widget.child,
        builder: (context, t, child) => Stack(
          textDirection: TextDirection.ltr,
          fit: StackFit.expand,
          children: [
            Positioned.fill(child: CustomPaint(painter: _BackdropPainter(t))),
            ColorFiltered(
                colorFilter: ColorFilter.matrix(appMatrix(t)), child: child),
            // Switch filter se bahar draw hota hai, isliye uske rang asli rehte hain
            Positioned(
              left: 0,
              top: 0,
              child: ListenableBuilder(
                listenable: auth,
                builder: (context, _) => auth.locked
                    ? const SizedBox.shrink()
                    : CompositedTransformFollower(
                        link: themeLink,
                        showWhenUnlinked: false,
                        child: const IgnorePointer(child: DotSwitch()),
                      ),
              ),
            ),
          ],
        ),
      );
}

class _BackdropPainter extends CustomPainter {
  final double t;
  _BackdropPainter(this.t);

  static const _ts = [0.0, 0.3, 0.5, 0.7, 1.0];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final edge = _kc(const [
      Color(0xFF131215),
      Color(0xFF312A3A),
      Color(0xFF807C8A),
      Color(0xFFCECCD6),
      Color(0xFFF0EFF5),
    ], _ts, t);
    final mid = _kc(const [
      Color(0xFF1E1C21),
      Color(0xFF473E52),
      Color(0xFF9692A0),
      Color(0xFFE2E1E8),
      Color(0xFFFFFFFF),
    ], _ts, t);
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
                  colors: [edge, mid, edge], stops: const [0.0, 0.5, 1.0])
              .createShader(rect));
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0x00000000),
                _a(const Color(0xFF000000), 0.22 * (1 - t)),
              ]).createShader(rect));
    final dot =
        Color.lerp(const Color(0x0AFFFFFF), const Color(0x0A000000), t)!;
    final pts = <Offset>[];
    for (var y = 8.0; y < size.height; y += 12) {
      for (var x = 8.0; x < size.width; x += 12) {
        pts.add(Offset(x, y));
      }
    }
    canvas.drawPoints(
        ui.PointMode.points,
        pts,
        Paint()
          ..color = dot
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.t != t;
}

// ---------- dot-matrix pill switch ----------

List<List<double>> _buildMoon() {
  final out = <List<double>>[];
  for (var r = 0; r < 11; r++) {
    for (var c = 0; c < 11; c++) {
      final inOuter = pow(c - 4.2, 2) + pow(r - 5.2, 2) <= 4.6 * 4.6;
      final inInner = pow(c - 6.4, 2) + pow(r - 4.2, 2) <= 3.7 * 3.7;
      if (inOuter && !inInner) out.add([c.toDouble(), r.toDouble(), 1.0]);
    }
  }
  for (final p in const [
    [8, 1],
    [7, 2],
    [8, 2],
    [9, 2],
    [8, 3]
  ]) {
    out.add([p[0].toDouble(), p[1].toDouble(), 1.0]);
  }
  return out;
}

List<List<double>> _buildDome() {
  final out = <List<double>>[];
  void add(int c, int r, [double a = 1.0]) =>
      out.add([c.toDouble(), r.toDouble(), a]);
  for (final p in const [
    [5, 1],
    [3, 2],
    [7, 2],
    [1, 3],
    [9, 3]
  ]) {
    add(p[0], p[1]);
  }
  for (var c = 4; c <= 6; c++) {
    add(c, 4);
  }
  for (var c = 3; c <= 7; c++) {
    add(c, 5);
  }
  for (var c = 2; c <= 8; c++) {
    add(c, 6);
  }
  for (var c = 1; c <= 9; c++) {
    add(c, 7);
  }
  for (var c = 0; c <= 10; c++) {
    add(c, 8);
  }
  for (var c = 3; c <= 7; c++) {
    add(c, 9, 0.55);
  }
  for (var c = 4; c <= 6; c++) {
    add(c, 10, 0.3);
  }
  return out;
}

List<List<double>> _buildSun() {
  final out = <List<double>>[];
  for (var dx = -1; dx <= 1; dx++) {
    for (var dy = -1; dy <= 1; dy++) {
      out.add([5.0 + dx, 5.0 + dy, 1.0]);
    }
  }
  for (final d in const [
    [0, -1],
    [0, 1],
    [-1, 0],
    [1, 0]
  ]) {
    out.add([5.0 + d[0] * 3, 5.0 + d[1] * 3, 1.0]);
    out.add([5.0 + d[0] * 4.5, 5.0 + d[1] * 4.5, 1.0]);
  }
  for (final d in const [
    [1, 1],
    [1, -1],
    [-1, 1],
    [-1, -1]
  ]) {
    out.add([5.0 + d[0] * 3, 5.0 + d[1] * 3, 1.0]);
  }
  return out;
}

List<List<double>> _scatter(int seed, int n) {
  final rnd = Random(seed);
  return List<List<double>>.generate(n, (i) {
    final a = rnd.nextDouble() * 2 * pi;
    final r = sqrt(rnd.nextDouble()) * 5.0;
    return <double>[cos(a) * r, sin(a) * r];
  });
}

final List<List<double>> _pMoon = _buildMoon();
final List<List<double>> _pDome = _buildDome();
final List<List<double>> _pSun = _buildSun();
final List<List<double>> _sc1 = _scatter(7, _pDome.length);
final List<List<double>> _sc2 = _scatter(23, _pDome.length);

class DotSwitch extends StatelessWidget {
  final double width, height;
  const DotSwitch({super.key, this.width = kSwitchW, this.height = kSwitchH});

  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _SwitchPainter(themeT)));
}

// Header me jagah rokta hai aur tap sunta hai. Switch khud upar se draw hota hai.
class ThemeSlot extends StatelessWidget {
  const ThemeSlot({super.key});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: toggleTheme,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: kSwitchW,
          height: kSwitchH,
          child: CompositedTransformTarget(
              link: themeLink, child: const SizedBox.expand()),
        ),
      );
}

class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key});
  @override
  Widget build(BuildContext context) => const ThemeSlot();
}

// Pehle ye light mode ka filter lagata tha, ab sab kuch AppTheme karta hai
class ThemeShell extends StatelessWidget {
  final Widget child;
  const ThemeShell({super.key, required this.child});
  @override
  Widget build(BuildContext context) => child;
}

class _SwitchPainter extends CustomPainter {
  final ValueNotifier<double> tn;
  _SwitchPainter(this.tn) : super(repaint: tn);

  @override
  bool shouldRepaint(_SwitchPainter old) => old.tn != tn;

  @override
  void paint(Canvas canvas, Size s) {
    final t = tn.value;
    final w = s.width, h = s.height;
    final full = Offset.zero & s;
    final track = RRect.fromRectAndRadius(full, Radius.circular(h / 2));
    const ts = [0.0, 0.35, 0.7, 1.0];

    // chhaya
    canvas.drawRRect(
        track.shift(Offset(0, h * 0.07)),
        Paint()
          ..color = Color.lerp(
              const Color(0xAA000000), const Color(0x38000000), t)!
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5));

    // bahar ka ubhra kinara
    final rimTop = _kc(const [
      Color(0xFF5A5760),
      Color(0xFF7B7390),
      Color(0xFFE8E7EE),
      Color(0xFFFFFFFF)
    ], ts, t);
    final rimBot = _kc(const [
      Color(0xFF26242B),
      Color(0xFF3A3446),
      Color(0xFFD0CFD8),
      Color(0xFFE2E1E9)
    ], ts, t);
    canvas.drawRRect(
        track,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [rimTop, rimBot]).createShader(full));

    // andar ka dhansa hua hissa
    final inset = track.deflate(h * 0.12);
    final inTop = _kc(const [
      Color(0xFF08080A),
      Color(0xFF0D0B12),
      Color(0xFFD8D8DF),
      Color(0xFFE6E6EC)
    ], ts, t);
    final inBot = _kc(const [
      Color(0xFF141318),
      Color(0xFF1A1722),
      Color(0xFFEDEDF2),
      Color(0xFFF6F6F9)
    ], ts, t);
    canvas.drawRRect(
        inset,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [inTop, inBot]).createShader(inset.outerRect));
    canvas.save();
    canvas.clipRRect(inset);
    canvas.drawRRect(
        inset.shift(Offset(0, h * 0.10)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * 0.16
          ..color = Color.lerp(
              const Color(0xCC000000), const Color(0x26000000), t)!
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.restore();

    // knob
    final kr = h * 0.365;
    final pad = h * 0.14 + kr;
    final mv = Curves.easeInOutCubic.transform(_u(t, 0.12, 0.88));
    final cx = ui.lerpDouble(pad, w - pad, mv)!;
    final c = Offset(cx, h / 2);
    final kRect = Rect.fromCircle(center: c, radius: kr);
    final ringA = _kc(const [
      Color(0xFF6C8CFF),
      Color(0xFFB794FF),
      Color(0xFFFFFFFF)
    ], const [0.0, 0.35, 1.0], t);
    final ringB = _kc(const [
      Color(0xFFEAF0FF),
      Color(0xFFFFA98A),
      Color(0xFFFFFFFF)
    ], const [0.0, 0.35, 1.0], t);
    final lowLight = 1 - _u(t, 0.45, 0.85);
    final sunGlow = _u(t, 0.55, 0.95);

    // glow: dark me nila-safed neeche, light me orange upar-daayein
    canvas.drawCircle(
        c + Offset(0, kr * 0.22),
        kr * 1.2,
        Paint()
          ..color = _a(ringA, 0.38 * lowLight)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawCircle(
        c + Offset(kr * 0.3, -kr * 0.3),
        kr * 1.1,
        Paint()
          ..color = Color.fromRGBO(255, 166, 48, 0.62 * sunGlow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));

    // shishe jaisa knob
    final fc = _kc(const [
      Color(0xFF3E414E),
      Color(0xFF4A4260),
      Color(0xFFB5B2C3),
      Color(0xFFFFFFFF)
    ], ts, t);
    final fe = _kc(const [
      Color(0xFF17181E),
      Color(0xFF1E1A28),
      Color(0xFF9692A5),
      Color(0xFFEDEDF2)
    ], ts, t);
    canvas.drawCircle(
        c,
        kr,
        Paint()
          ..shader = RadialGradient(
              center: const Alignment(-0.3, -0.45),
              radius: 1.0,
              colors: [fc, fe]).createShader(kRect));

    final ringO = 1 - _u(t, 0.6, 0.95);
    if (ringO > 0.01) {
      canvas.drawCircle(
          c,
          kr - 0.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..shader = LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [_a(ringA, ringO), _a(ringB, ringO)])
                .createShader(kRect));
    }
    if (t > 0.6) {
      canvas.drawCircle(
          c,
          kr - 0.3,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color =
                _a(const Color(0xFF000000), 0.08 * _u(t, 0.6, 1.0)));
    }

    // dot-matrix: chaand -> sunrise dome -> suraj
    final icon = kr * 1.05;
    final pitch = icon * 2 / 11;
    final rad = max(0.75, pitch * 0.38);
    const white = Color(0xFFF4F6FF);
    const peach = Color(0xFFFFC98A);
    const black = Color(0xFF16151C);
    Color col;
    if (t < 0.19) {
      col = white;
    } else if (t < 0.33) {
      col = Color.lerp(white, peach, Curves.easeInOut.transform(_u(t, 0.19, 0.33)))!;
    } else if (t < 0.57) {
      col = peach;
    } else {
      col = Color.lerp(peach, black, Curves.easeInOut.transform(_u(t, 0.57, 0.71)))!;
    }

    final domeGlow = 1 - (((t - 0.39).abs()) / 0.2).clamp(0.0, 1.0);
    if (domeGlow > 0.01) {
      canvas.drawCircle(
          c + Offset(0, pitch * 0.5),
          kr * 0.7,
          Paint()
            ..color = Color.fromRGBO(255, 170, 90, 0.20 * domeGlow)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }

    Offset g(List<double> p) =>
        Offset((p[0] - 5) * pitch, (p[1] - 5) * pitch);
    double e(double x) => Curves.easeInOut.transform(x);

    for (var i = 0; i < _pDome.length; i++) {
      final m = _pMoon[i % _pMoon.length];
      final am = i < _pMoon.length ? 1.0 : 0.0;
      final d = _pDome[i];
      final ad = d[2];
      final sn = _pSun[i % _pSun.length];
      final asun = i < _pSun.length ? 1.0 : 0.0;
      final s1 = Offset(_sc1[i][0] * pitch, _sc1[i][1] * pitch);
      final s2 = Offset(_sc2[i][0] * pitch, _sc2[i][1] * pitch);
      Offset pos;
      double al;
      if (t < 0.07) {
        pos = g(m);
        al = am;
      } else if (t < 0.19) {
        final u = e(_u(t, 0.07, 0.19));
        pos = Offset.lerp(g(m), s1, u)!;
        al = am + (0.8 - am) * u;
      } else if (t < 0.33) {
        final u = e(_u(t, 0.19, 0.33));
        pos = Offset.lerp(s1, g(d), u)!;
        al = 0.8 + (ad - 0.8) * u;
      } else if (t < 0.45) {
        pos = g(d);
        al = ad;
      } else if (t < 0.57) {
        final u = e(_u(t, 0.45, 0.57));
        pos = Offset.lerp(g(d), s2, u)!;
        al = ad + (0.8 - ad) * u;
      } else if (t < 0.71) {
        final u = e(_u(t, 0.57, 0.71));
        pos = Offset.lerp(s2, g(sn), u)!;
        al = 0.8 + (asun - 0.8) * u;
      } else {
        pos = g(sn);
        al = asun;
      }
      if (al <= 0.01) continue;
      canvas.drawCircle(c + pos, rad, Paint()..color = _a(col, al));
    }
  }
}
