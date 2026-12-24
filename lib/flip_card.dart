import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';
import 'glass.dart';
import 'month_stats.dart';

const _mons = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec'
];
const _gold = Color(0xFFF5C84C);

class FlipStatsCard extends StatefulWidget {
  const FlipStatsCard({super.key});
  @override
  State<FlipStatsCard> createState() => _FlipStatsCardState();
}

class _FlipStatsCardState extends State<FlipStatsCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420));
  bool back = false;
  double drag = 0;
  double dir = 1;
  bool dirSet = false;
  double w = 360;

  @override
  void initState() {
    super.initState();
    monthStats.load();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _settle() {
    c.animateTo(back ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic);
  }

  void _toggle() {
    dir = 1;
    setState(() => back = !back);
    _settle();
  }

  void _start(DragStartDetails d) {
    drag = 0;
    dirSet = false;
  }

  void _update(DragUpdateDetails d) {
    drag += d.delta.dx;
    if (!dirSet && drag.abs() > 2) {
      dir = drag < 0 ? 1.0 : -1.0;
      dirSet = true;
    }
    final v = cl(drag.abs() / (w * 0.7), 0.0, 1.0);
    c.value = back ? 1.0 - v : v;
  }

  void _end(DragEndDetails d) {
    final v = cl(drag.abs() / (w * 0.7), 0.0, 1.0);
    final fast = (d.primaryVelocity ?? 0).abs() > 500;
    setState(() {
      if (v > 0.3 || fast) back = !back;
    });
    drag = 0;
    _settle();
  }

  Widget _dot(bool on) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: on ? 18 : 6,
        height: 6,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            color: on ? _gold : const Color(0x55FFFFFF)),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, cs) {
        w = cs.maxWidth;
        return Column(children: [
          GestureDetector(
            onHorizontalDragStart: _start,
            onHorizontalDragUpdate: _update,
            onHorizontalDragEnd: _end,
            child: AnimatedBuilder(
              animation: c,
              builder: (context, _) {
                final a = c.value * pi * dir;
                final showBack = c.value > 0.5;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateY(a),
                  child: Stack(children: [
                    Visibility(
                        visible: !showBack,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: const PortfolioCard()),
                    Positioned.fill(
                      child: Visibility(
                        visible: showBack,
                        child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()..rotateY(pi),
                            child: const _Back()),
                      ),
                    ),
                  ]),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _toggle,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _dot(!back),
                _dot(back),
              ]),
            ),
          ),
        ]);
      });
}

class _Back extends StatelessWidget {
  const _Back();

  Widget _tile(String k, String v, Color col) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
              color: const Color(0xFF1A2230),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x22FFFFFF))),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(k,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Color(0xFFAAB2C8), fontSize: 11.5)),
                const SizedBox(height: 4),
                FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(v,
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: col))),
              ]),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: monthStats,
        builder: (context, _) {
          final s = monthStats.sum();
          final n = DateTime.now();
          final net = s.net;
          return Container(
            padding: const EdgeInsets.only(bottom: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              color: const Color(0xFF04060B),
              boxShadow: const [
                BoxShadow(
                    color: Color(0xCC000000),
                    blurRadius: 18,
                    offset: Offset(0, 14)),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF222B42), Color(0xFF0D1220)]),
                border: Border.all(color: const Color(0x55FFFFFF)),
              ),
              child: Column(children: [
                Row(children: [
                  const Text('Is mahine ka hisaab',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Text('${_mons[n.month - 1]} ${n.year}',
                      style: const TextStyle(
                          color: Color(0xFFAAB2C8), fontSize: 12)),
                ]),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(children: [
                    _tile('Total Trades', '${s.n}', Colors.white),
                    const SizedBox(width: 8),
                    _tile(
                        'Win Rate',
                        s.n == 0 ? '-' : '${(s.wins / s.n * 100).round()}%',
                        green),
                    const SizedBox(width: 8),
                    _tile('Net P&L', money(net), net >= 0 ? green : red),
                  ]),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(children: [
                    _tile('Total Profit', money(s.profit), green),
                    const SizedBox(width: 8),
                    _tile('Total Loss', money(s.loss), red),
                    const SizedBox(width: 8),
                    _tile('Charges', money(s.fees), const Color(0xFFFFB366)),
                  ]),
                ),
              ]),
            ),
          );
        },
      );
}
