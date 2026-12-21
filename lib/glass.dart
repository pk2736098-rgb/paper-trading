import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';
import 'bonus.dart';

class TrendPainter extends CustomPainter {
  final bool up;
  final double t, steep;
  TrendPainter(this.up, this.t, this.steep);

  @override
  void paint(Canvas canvas, Size size) {
    final col = up ? green : red;
    final w = size.width, h = size.height;

    const n = 5;
    final slot = w / n;
    final bw = slot * 0.55;
    for (var i = 0; i < n; i++) {
      final f = (i + 1) / n;
      final frac = up ? 0.25 + 0.6 * f : 0.85 - 0.6 * f;
      final bh = h * 0.62 * frac * t;
      final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(i * slot + slot * 0.2, h - bh, bw, bh),
          const Radius.circular(3));
      final shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [col.withAlpha(120), col.withAlpha(10)])
          .createShader(rect.outerRect);
      canvas.drawRRect(rect, Paint()..shader = shader);
    }

    final ys = up
        ? const [0.82, 0.58, 0.66, 0.36, 0.12]
        : const [0.14, 0.38, 0.30, 0.62, 0.88];
    const xs = [0.04, 0.27, 0.5, 0.74, 0.94];
    final path = Path();
    for (var i = 0; i < 5; i++) {
      final x = w * xs[i];
      final y = h * (0.5 + (ys[i] - 0.5) * steep);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final m = metrics.first;
    final len = m.length * t;
    final part = m.extractPath(0, len);

    canvas.drawPath(
        part,
        Paint()
          ..color = col.withAlpha(90)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawPath(
        part,
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);

    final tan = m.getTangentForOffset(len);
    if (tan != null && t > 0.02) {
      final ang = atan2(tan.vector.dy, tan.vector.dx);
      canvas.save();
      canvas.translate(tan.position.dx, tan.position.dy);
      canvas.rotate(ang);
      final head = Path()
        ..moveTo(11, 0)
        ..lineTo(-5, -9)
        ..lineTo(-5, 9)
        ..close();
      canvas.drawPath(head, Paint()..color = col);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(TrendPainter old) =>
      old.up != up || old.t != t || old.steep != steep;
}

Widget _statBox(String label, String value, Color c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Color(0xFFAAB2C8), fontSize: 12)),
          const SizedBox(height: 3),
          Text(value,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: c)),
        ]);

Widget _vline(Color c) => Container(
    width: 1,
    height: 38,
    margin: const EdgeInsets.symmetric(horizontal: 10),
    color: c.withAlpha(120));

class PortfolioCard extends StatelessWidget {
  const PortfolioCard({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final pl = store.total - start - bonus.total;
          final pl = store.total - start;
          final up = pl >= 0;
          final col = up ? green : red;
          final steep = cl(0.45 + pct.abs() * 0.15, 0.45, 1.0);
          return Container(
            padding: const EdgeInsets.only(bottom: 7),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                color: const Color(0xFF04060B),
                boxShadow: [
                  BoxShadow(
                      color: col.withAlpha(34),
                      blurRadius: 30,
                      offset: const Offset(0, 10)),
                  const BoxShadow(
                      color: Color(0xCC000000),
                      blurRadius: 18,
                      offset: Offset(0, 14)),
                ]),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF222B42), Color(0xFF0D1220)]),
                border: Border.all(color: const Color(0x55FFFFFF), width: 1),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(children: [
                  const Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 70,
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                          Color(0x26FFFFFF),
                          Color(0x00FFFFFF)
                        ]))),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      const Text('Total value',
                                          style: TextStyle(
                                              color: Color(0xFFC3CADB),
                                              fontSize: 14)),
                                      const SizedBox(height: 4),
                                      FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(money(store.total),
                                              style: const TextStyle(
                                                  fontSize: 32,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFFF5C84C),
                                                  shadows: [
                                                    Shadow(
                                                        color:
                                                            Color(0xFFB8860B),
                                                        offset: Offset(1, 1)),
                                                    Shadow(
                                                        color:
                                                            Color(0xFF9A7209),
                                                        offset: Offset(2, 2)),
                                                    Shadow(
                                                        color:
                                                            Color(0xFF7D5C07),
                                                        offset: Offset(3, 3)),
                                                    Shadow(
                                                        color:
                                                            Color(0xFF5E4405),
                                                        offset: Offset(4, 4)),
                                                    Shadow(
                                                        color:
                                                            Color(0x99000000),
                                                        offset: Offset(6, 7),
                                                        blurRadius: 5),
                                                  ]))),
                                      const SizedBox(height: 4),
                                      Text(
                                          '${up ? '+' : ''}${money(pl)} (${pct.toStringAsFixed(2)}%) total',
                                          style: TextStyle(
                                              color: col,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14)),
                                    ])),
                                const SizedBox(width: 8),
                                SizedBox(
                                    width: 110,
                                    height: 84,
                                    child: TweenAnimationBuilder<double>(
                                      key: ValueKey(up),
                                      tween: Tween<double>(begin: 0, end: 1),
                                      duration:
                                          const Duration(milliseconds: 1000),
                                      curve: Curves.easeOutCubic,
                                      builder: (c, t, _) => CustomPaint(
                                          painter: TrendPainter(up, t, steep)),
                                    )),
                              ]),
                          const SizedBox(height: 14),
                          Container(
                              height: 2,
                              decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2),
                                  gradient: LinearGradient(colors: [
                                    col.withAlpha(20),
                                    col.withAlpha(200),
                                    col.withAlpha(20)
                                  ]))),
                          const SizedBox(height: 14),
                          Row(children: [
                            Expanded(
                                child: _statBox('Cash', money(store.cash),
                                    Colors.white)),
                            _vline(col),
                            Expanded(
                                child: _statBox('Margin used',
                                    money(store.invested), Colors.white)),
                            _vline(col),
                            Expanded(
                                child:
                                    _statBox('Total P&L', money(pl), col)),
                          ]),
                        ]),
                  ),
                ]),
              ),
            ),
          );
        },
      );
}

const _navIcons = <IconData>[
  Icons.home_outlined,
  Icons.bookmark_border,
  Icons.show_chart,
  Icons.storefront_outlined,
  Icons.work_outline,
  Icons.person_outline,
];
const _navLabels = [
  'Home',
  'Watchlist',
  'Chart',
  'Market',
  'Portfolio',
  'Profile'
];

Widget _navItem(bool on, IconData icon, String label) {
  final c = on ? const Color(0xFF2F8BFF) : const Color(0xFFD5DAE8);
  final glow = on
      ? const [Shadow(color: Color(0xCC2F8BFF), blurRadius: 12)]
      : const <Shadow>[];
  return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Icon(icon, size: 24, color: c, shadows: glow),
    const SizedBox(height: 3),
    Text(label,
        style: TextStyle(
            fontSize: 10,
            color: c,
            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            shadows: glow)),
  ]);
}

class GlassNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const GlassNav({super.key, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          padding: const EdgeInsets.only(bottom: 5),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              color: const Color(0xFF020409),
              boxShadow: const [
                BoxShadow(color: Color(0x2222C55E), blurRadius: 22),
                BoxShadow(
                    color: Color(0xCC000000),
                    blurRadius: 16,
                    offset: Offset(0, 8)),
              ]),
          child: Container(
            height: 66,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1B2236), Color(0xFF0A0E19)]),
              border: Border.all(color: const Color(0x55FFFFFF), width: 1),
            ),
            child: Row(children: [
              for (var i = 0; i < _navLabels.length; i++)
                Expanded(
                    child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(i),
                        child:
                            _navItem(i == index, _navIcons[i], _navLabels[i]))),
            ]),
          ),
        ),
      );
}
