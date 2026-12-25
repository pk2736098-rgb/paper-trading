import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

final ValueNotifier<bool> darkMode = ValueNotifier<bool>(true);
// 0 = dark, 1 = light (toggle ke dauran beech ki value)
final ValueNotifier<double> themeT = ValueNotifier<double>(0.0);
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

// ---------- rang ke matrix ----------

const List<double> _ident = <double>[
  1, 0, 0, 0, 0, //
  0, 1, 0, 0, 0, //
  0, 0, 1, 0, 0, //
  0, 0, 0, 1, 0,
];

// Dark: kaala neela -> violet charcoal
const List<double> _darkGrade = <double>[
  0.955, -0.091, -0.040, 0, 30, //
  -0.032, 0.936, -0.030, 0, 21, //
  -0.037, -0.076, 0.965, 0, 25, //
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
      duration: const Duration(milliseconds: 800),
      value: darkMode.value ? 0.0 : 1.0);

  @override
  void initState() {
    super.initState();
    themeT.value = c.value;
    c.addListener(() => themeT.value = Curves.easeInOutCubic.transform(c.value));
    darkMode.addListener(_sync);
  }

  void _sync() {
    final to = darkMode.value ? 0.0 : 1.0;
    if (_themeJump) {
      _themeJump = false;
      c.value = to;
      return;
    }
    c.animateTo(to);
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
          ],
        ),
      );
}

class _BackdropPainter extends CustomPainter {
  final double t;
  _BackdropPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final edge =
        Color.lerp(const Color(0xFF28222F), const Color(0xFFF0EFF5), t)!;
    final mid =
        Color.lerp(const Color(0xFF3E374B), const Color(0xFFFFFFFF), t)!;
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
                Color.fromRGBO(0, 0, 0, 0.20 * (1 - t)),
              ]).createShader(rect));
    final dot =
        Color.lerp(const Color(0x0CFFFFFF), const Color(0x0C000000), t)!;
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

List<List<double>> _buildA() {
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

List<List<double>> _buildB() {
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

final List<List<double>> _pa = _buildA();
final List<List<double>> _pb = _buildB();
final List<List<double>> _sc = () {
  final rnd = Random(7);
  return List<List<double>>.generate(_pa.length, (i) {
    final a = rnd.nextDouble() * 2 * pi;
    final r = sqrt(rnd.nextDouble()) * 5.0;
    return <double>[cos(a) * r, sin(a) * r];
  });
}();

class DotSwitch extends StatelessWidget {
  final double width, height;
  const DotSwitch({super.key, this.width = 72, this.height = 38});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: toggleTheme,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
            width: width,
            height: height,
            child: CustomPaint(painter: _SwitchPainter(themeT))),
      );
}

class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key});
  @override
  Widget build(BuildContext context) => const DotSwitch();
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

    // chhaya
    canvas.drawRRect(
        track.shift(Offset(0, h * 0.06)),
        Paint()
          ..color = Color.lerp(
              const Color(0x88000000), const Color(0x33000000), t)!
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    // bahar ka ubhra kinara
    canvas.drawRRect(
        track,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(const Color(0xFF6E6680), const Color(0xFFFFFFFF), t)!,
                Color.lerp(const Color(0xFF2E2937), const Color(0xFFE2E1E9), t)!,
              ]).createShader(full));
    // andar ka dhansa hua hissa
    final inset = track.deflate(h * 0.11);
    canvas.drawRRect(
        inset,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(const Color(0xFF0B0A0F), const Color(0xFFE6E6EC), t)!,
                Color.lerp(const Color(0xFF1B1822), const Color(0xFFF6F6F9), t)!,
              ]).createShader(inset.outerRect));
    canvas.save();
    canvas.clipRRect(inset);
    canvas.drawRRect(
        inset.shift(Offset(0, h * 0.10)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * 0.16
          ..color = Color.lerp(
              const Color(0xAA000000), const Color(0x26000000), t)!
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.restore();

    // knob
    final kr = h * 0.355;
    final pad = h * 0.17 + kr;
    final cx = ui.lerpDouble(pad, w - pad, t)!;
    final c = Offset(cx, h / 2);
    final ringRect = Rect.fromCircle(center: c, radius: kr);

    canvas.drawCircle(
        c,
        kr * 1.25,
        Paint()
          ..color = Color.fromRGBO(124, 92, 255, 0.40 * (1 - t))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawCircle(
        c + Offset(kr * 0.28, -kr * 0.28),
        kr * 1.1,
        Paint()
          ..color = Color.fromRGBO(255, 166, 48, 0.60 * t)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    canvas.drawCircle(
        c,
        kr,
        Paint()
          ..shader = RadialGradient(
              center: const Alignment(-0.3, -0.4),
              radius: 1.0,
              colors: [
                Color.lerp(const Color(0xFF4A4458), const Color(0xFFFFFFFF), t)!,
                Color.lerp(const Color(0xFF241F2D), const Color(0xFFEDEDF2), t)!,
              ]).createShader(ringRect));
    if (t < 0.99) {
      final a = 1 - t;
      Color k(int v) => Color(v).withAlpha((255 * a).round());
      canvas.drawCircle(
          c,
          kr - 0.4,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..shader = SweepGradient(
                    colors: [
                      k(0xFFB794FF),
                      k(0xFFFF9EC4),
                      k(0xFFFFB35C),
                      k(0xFFB794FF),
                    ],
                    transform: const GradientRotation(pi / 2))
                .createShader(ringRect));
    }
    if (t > 0.01) {
      canvas.drawCircle(
          c,
          kr - 0.3,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = Color.fromRGBO(0, 0, 0, 0.08 * t));
    }

    // dot-matrix suraj
    final icon = kr * 1.12;
    final pitch = icon * 2 / 11;
    final rad = max(0.7, pitch * 0.36);
    final col =
        Color.lerp(const Color(0xFFFFC98A), const Color(0xFF16151C), t)!;
    if (t < 0.9) {
      canvas.drawCircle(
          c + Offset(0, pitch * 0.5),
          kr * 0.7,
          Paint()
            ..color = Color.fromRGBO(255, 170, 90, 0.16 * (1 - t))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }
    for (var i = 0; i < _pa.length; i++) {
      final a = _pa[i];
      final b = _pb[i % _pb.length];
      final pa = Offset((a[0] - 5) * pitch, (a[1] - 5) * pitch);
      final pb = Offset((b[0] - 5) * pitch, (b[1] - 5) * pitch);
      final ps = Offset(_sc[i][0] * pitch, _sc[i][1] * pitch);
      final tb = i < _pb.length ? 1.0 : 0.0;
      Offset pos;
      double al;
      if (t < 0.5) {
        final u = Curves.easeInOut.transform(t * 2);
        pos = Offset.lerp(pa, ps, u)!;
        al = a[2] + (0.8 - a[2]) * u;
      } else {
        final u = Curves.easeInOut.transform((t - 0.5) * 2);
        pos = Offset.lerp(ps, pb, u)!;
        al = 0.8 + (tb - 0.8) * u;
      }
      if (al <= 0.01) continue;
      canvas.drawCircle(c + pos, rad,
          Paint()..color = col.withAlpha(min(255, max(0, (255 * al).round()))));
    }
  }
}
