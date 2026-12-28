import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';
import 'keep_colors.dart';
import 'auth.dart';
import 'watch.dart' show box;

const _lime = Color(0xFFA6FC2A);

String _cap(double v) {
  if (v >= 1e9) return '\$${(v / 1e9).toStringAsFixed(1)}B';
  if (v >= 1e6) return '\$${(v / 1e6).toStringAsFixed(1)}M';
  if (v >= 1e3) return '\$${(v / 1e3).toStringAsFixed(1)}K';
  return '\$${v.toStringAsFixed(2)}';
}

class _R {
  final String n;
  final double c;
  final bool me;
  const _R(this.n, this.c, this.me);
}

const _demoTop = <_R>[
  _R('Aarav Sharma', 48250, false),
  _R('Riya Verma', 41720, false),
  _R('Kabir Singh', 36480, false),
  _R('Meera Nair', 31900, false),
  _R('Dev Patel', 27650, false),
  _R('Ishaan Gupta', 24300, false),
  _R('Ananya Rao', 21850, false),
  _R('Rohan Mehta', 19400, false),
  _R('Sana Khan', 16720, false),
  _R('Vikram Joshi', 14150, false),
  _R('Pooja Iyer', 12300, false),
  _R('Arjun Das', 10900, false),
];

class RankBoard extends StatelessWidget {
  const RankBoard({super.key});

  Widget _pod(_R r, int rank, double h) {
    final col = rank == 1
        ? const Color(0xFFF5C84C)
        : (rank == 2 ? const Color(0xFFC0C7D6) : const Color(0xFFCD7F32));
    final rad = rank == 1 ? 30.0 : 24.0;
    return Expanded(
      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        KeepColors(child: Icon(Icons.emoji_events, color: col, size: rank == 1 ? 34 : 26)),
        const SizedBox(height: 4),
        KeepColors(child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [col, col.withAlpha(120)])),
          child: CircleAvatar(
              radius: rad,
              backgroundColor:
                  r.me ? const Color(0xFF2B4FB8) : const Color(0xFF1A2032),
              child: Text(r.n.substring(0, 1).toUpperCase(),
                  style: TextStyle(
                      fontSize: rad * 0.8,
                      fontWeight: FontWeight.bold,
                      color: Colors.white))),
        )),
        const SizedBox(height: 6),
        Text(r.me ? 'Aap (${r.n})' : r.n,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: r.me ? const Color(0xFFF5C84C) : Colors.white)),
        Text(_cap(r.c),
            style: const TextStyle(
                color: _lime,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4)),
        const SizedBox(height: 6),
        KeepColors(child: Container(
          height: h,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [col, col.withAlpha(60)])),
          child: Text('#$rank',
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF101216))),
        )),
      ]),
    );
  }

  Widget _row(_R r, int rank) => box(
        pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        margin: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          SizedBox(
              width: 34,
              child: Text('#$rank',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.grey))),
          CircleAvatar(
              radius: 16,
              backgroundColor:
                  r.me ? const Color(0xFF2B4FB8) : const Color(0xFF1A2032),
              child: Text(r.n.substring(0, 1).toUpperCase())),
          const SizedBox(width: 10),
          Expanded(
              child: Text(r.me ? 'Aap (${r.n})' : r.n,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: r.me ? const Color(0xFFF5C84C) : Colors.white))),
          Text(_cap(r.c),
              style: const TextStyle(
                  color: _lime,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  letterSpacing: 0.4)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        appBar: AppBar(title: const Text('Rank')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final rows = [
              ..._demoTop,
              _R(auth.loggedIn ? auth.name : 'You', store.total, true),
            ];
            rows.sort((a, b) => b.c.compareTo(a.c));
            final myIx = rows.indexWhere((r) => r.me);
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(children: [
                SizedBox(
                  height: 250,
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _pod(rows[1], 2, 70),
                        _pod(rows[0], 1, 100),
                        _pod(rows[2], 3, 50),
                      ]),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(children: [
                    for (var i = 3; i < min(10, rows.length); i++)
                      _row(rows[i], i + 1),
                    if (myIx >= 10) ...[
                      const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                          child: Text('Aapka rank',
                              style: TextStyle(color: Colors.grey))),
                      _row(rows[myIx], myIx + 1),
                    ],
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                          'Rank capital (total value) se banta hai. Baaki traders DEMO hain, asli users server judne par aayenge.',
                          style: TextStyle(color: Colors.grey, fontSize: 11.5)),
                    ),
                  ]),
                ),
              ]),
            );
          },
        ),
      );
}
