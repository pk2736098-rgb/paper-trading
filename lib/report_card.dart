import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';

const _gold = Color(0xFFF5C84C);

class _RingPainter extends CustomPainter {
  final double v;
  final Color c;
  _RingPainter(this.v, this.c);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(8);
    canvas.drawArc(
        r,
        0,
        2 * pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = const Color(0x22FFFFFF));
    if (v <= 0) return;
    canvas.drawArc(
        r,
        -pi / 2,
        2 * pi * v,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 13
          ..strokeCap = StrokeCap.round
          ..color = c.withAlpha(70)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawArc(
        r,
        -pi / 2,
        2 * pi * v,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..shader = SweepGradient(
            colors: [c.withAlpha(110), c],
            transform: const GradientRotation(-pi / 2),
          ).createShader(rect));
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v || old.c != c;
}

class ReportCard extends StatelessWidget {
  final String title, chip;
  final String? tag;
  final int n, wins;
  final double profit, loss, fees;
  const ReportCard({
    super.key,
    required this.title,
    required this.chip,
    this.tag,
    required this.n,
    required this.wins,
    required this.profit,
    required this.loss,
    required this.fees,
  });

  double get net => profit - loss;

  Widget _mini(String k, String v, Color col) => Expanded(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [col.withAlpha(46), const Color(0x0AFFFFFF)]),
            border: Border.all(color: col.withAlpha(90)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              width: 4,
              margin: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
              decoration: BoxDecoration(
                  color: col,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(color: col.withAlpha(150), blurRadius: 6)
                  ]),
            ),
            Expanded(
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFFAAB2C8), fontSize: 11)),
                    const SizedBox(height: 2),
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(v,
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: col))),
                  ]),
            ),
            const SizedBox(width: 6),
          ]),
        ),
      );

  Widget _hero() {
    final col = net >= 0 ? green : red;
    final dark = Color.lerp(col, Colors.black, 0.55)!;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Net P&L',
                style: TextStyle(color: Color(0xFFC3CADB), fontSize: 13)),
            Text('${net >= 0 ? '+' : ''}${money(net)}',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: col,
                    shadows: [
                      Shadow(color: dark, offset: const Offset(1, 1)),
                      Shadow(color: dark, offset: const Offset(2, 2)),
                      const Shadow(
                          color: Color(0x99000000),
                          offset: Offset(4, 5),
                          blurRadius: 4),
                    ])),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                  color: const Color(0x1FFFFFFF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0x33FFFFFF))),
              child: Text('Total Trades  $n',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ]),
    );
  }

  Widget _ring() {
    final v = n == 0 ? 0.0 : wins / n;
    final c = v >= 0.5 ? green : const Color(0xFFFFB366);
    return FittedBox(
      child: SizedBox(
        width: 80,
        height: 80,
        child: CustomPaint(
          painter: _RingPainter(v, c),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(n == 0 ? '-' : '${(v * 100).round()}%',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900, color: c)),
              const Text('Win rate',
                  style: TextStyle(fontSize: 9.5, color: Color(0xFFAAB2C8))),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final col = net >= 0 ? green : red;
    return SizedBox(
      height: 182,
      child: Container(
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
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF222B42), Color(0xFF0D1220)]),
            border: Border.all(color: const Color(0x55FFFFFF)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(children: [
              const Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 60,
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x26FFFFFF), Color(0x00FFFFFF)]))),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(children: [
                  Row(children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                              colors: [Color(0xFFFFE9A8), Color(0xFFE0B14A)])),
                      child: const Icon(Icons.insights_rounded,
                          size: 14, color: Color(0xFF4A3200)),
                    ),
                    const SizedBox(width: 8),
                    Text(title,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _gold)),
                    if (tag != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                            color: const Color(0x3322C55E),
                            borderRadius: BorderRadius.circular(8)),
                        child: Text(tag!,
                            style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF22C55E))),
                      ),
                    ],
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0x88F5C84C))),
                      child: Text(chip,
                          style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _gold)),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Row(children: [
                      Expanded(
                          child: Align(
                              alignment: Alignment.centerLeft, child: _hero())),
                      const SizedBox(width: 8),
                      _ring(),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 52,
                    child: Row(children: [
                      _mini('Total Profit', money(profit), green),
                      const SizedBox(width: 8),
                      _mini('Total Loss', money(loss), red),
                      const SizedBox(width: 8),
                      _mini('Charges', money(fees), const Color(0xFFFFB366)),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
