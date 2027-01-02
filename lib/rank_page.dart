import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';
import 'keep_colors.dart';
import 'cloud.dart';
import 'bonus.dart';
import 'watch.dart' show box;
import 'skeleton.dart';

const _lime = Color(0xFFA6FC2A);


class _R {
  final String n;
  final double pct;
  final bool me, empty;
  const _R(this.n, this.pct, this.me, [this.empty = false]);
}

class RankBoard extends StatefulWidget {
  const RankBoard({super.key});
  @override
  State<RankBoard> createState() => _RankBoardState();
}

class _RankBoardState extends State<RankBoard> {
  List<_R>? rows;
  bool loading = true, failed = false;
  int shown = 20;
  Timer? t;

  @override
  void initState() {
    super.initState();
    _load(true);
    t = Timer.periodic(const Duration(seconds: 30), (_) => _load(false));
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  Future<void> _load(bool first) async {
    if (!cloud.on) {
      if (mounted) setState(() => loading = false);
      return;
    }
    await cloud.pushScore(rankEquity(), pnlPct(), force: true);
    final r = await cloud.fetchTop();
    if (!mounted) return;
    setState(() {
      loading = false;
      if (r == null) {
        failed = true;
      } else {
        failed = false;
        rows = [
          for (final x in r) _R(x.name, x.equity, x.id == cloud.uid),
        ];
      }
    });
  }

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
        Text(r.empty ? '' : money(r.pct),
            style: TextStyle(
                color: r.pct >= start ? _lime : const Color(0xFFFF5A5F),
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
          Text(money(r.pct),
              style: TextStyle(
                  color: r.pct >= start ? _lime : const Color(0xFFFF5A5F),
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  letterSpacing: 0.4)),
        ]),
      );

  Widget _msg(String t) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(t,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 15))));

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        appBar: AppBar(title: const Text('Rank')),
        body: ListenableBuilder(
          listenable: cloud,
          builder: (context, _) {
            if (!cloud.on) {
              return _msg(
                  'Rank dekhne ke liye online login zaruri hai.\nProfile me Logout karke dobara Login ya Sign up karo.');
            }
            if (loading) {
              return const SkeletonList(count: 8, height: 64);
            }
            final list = rows;
            if (list == null) {
              return _msg('Rank load nahi hua. Internet check karo.');
            }
            _R at(int i) =>
                i < list.length ? list[i] : const _R('-', 0, false, true);
            final myIx = list.indexWhere((r) => r.me);
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(children: [
                SizedBox(
                  height: 250,
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _pod(at(1), 2, 70),
                        _pod(at(0), 1, 100),
                        _pod(at(2), 3, 50),
                      ]),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(children: [
                    for (var i = 3; i < min(shown, list.length); i++)
                      _row(list[i], i + 1),
                    if (myIx >= shown) ...[
                      const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                          child: Text('Aapka rank',
                              style: TextStyle(color: Colors.grey))),
                      _row(list[myIx], myIx + 1),
                    ],
                    if (list.length > shown)
                      Center(
                        child: TextButton(
                            onPressed: () => setState(() => shown += 20),
                            child: const Text('Aur dikhao')),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                          failed
                              ? 'Naya data nahi aaya, internet check karo.'
                              : 'Rank balance se banta hai: jiske account me sabse zyada balance, wo sabse upar. Sab asli users hain.',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 11.5)),
                    ),
                  ]),
                ),
              ]),
            );
          },
        ),
      );
}
