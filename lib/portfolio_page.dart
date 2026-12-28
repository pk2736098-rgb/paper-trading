import 'package:flutter/material.dart';
import 'common.dart';
import 'keep_colors.dart';
import 'market_data.dart';
import 'trade_log.dart';
import 'bonus.dart';
import 'watch.dart';

const _mon = [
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

String _when(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  String t(int v) => v.toString().padLeft(2, '0');
  return '${d.day} ${_mon[d.month - 1]}, ${t(d.hour)}:${t(d.minute)}';
}

Widget _kv(String k, String v, [Color? c]) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(k, style: const TextStyle(color: Colors.grey, fontSize: 11.5)),
      const SizedBox(height: 2),
      Text(v,
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700, color: c)),
    ]);

class PortfolioPage extends StatefulWidget {
  final Widget header;
  const PortfolioPage({super.key, required this.header});
  @override
  State<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends State<PortfolioPage> {
  int view = 0;

  void _exit(String s) {
    final m = store.closePosition(s);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Widget _mini(String k, String v, [Color? c]) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k,
            style: const TextStyle(color: Color(0xFFAAB2C8), fontSize: 11.5)),
        const SizedBox(height: 2),
        Text(v,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, color: c)),
      ]));

  Widget _summary() {
    final pl = store.total - start - bonus.total;
    final pct = pl / start * 100;
    final open = store.pos.keys.fold<double>(0, (a, s) => a + store.pnl(s));
    final col = tone(pl);
    return Container(
      padding: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: const Color(0xFF04060B),
        boxShadow: [
          BoxShadow(
              color: col.withAlpha(34),
              blurRadius: 22,
              offset: const Offset(0, 8)),
          const BoxShadow(
              color: Color(0xCC000000), blurRadius: 14, offset: Offset(0, 10)),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2A3350), Color(0xFF0D1220)]),
          border: Border.all(color: const Color(0x66FFFFFF)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 46,
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x2EFFFFFF), Color(0x00FFFFFF)]))),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(children: [
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        const Text('Total value',
                            style: TextStyle(
                                color: Color(0xFFAAB2C8), fontSize: 12)),
                        FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(money(store.total),
                                style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFF5C84C),
                                    shadows: [
                                      Shadow(
                                          color: Color(0xFFB8860B),
                                          offset: Offset(1, 1)),
                                      Shadow(
                                          color: Color(0xFF9A7209),
                                          offset: Offset(2, 2)),
                                      Shadow(
                                          color: Color(0xFF7D5C07),
                                          offset: Offset(3, 3)),
                                      Shadow(
                                          color: Color(0xFF5E4405),
                                          offset: Offset(4, 4)),
                                      Shadow(
                                          color: Color(0x99000000),
                                          offset: Offset(5, 6),
                                          blurRadius: 4),
                                    ]))),
                      ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    const Text('P&L',
                        style:
                            TextStyle(color: Color(0xFFAAB2C8), fontSize: 12)),
                    Text('${pl >= 0 ? '+' : ''}${money(pl)}',
                        style: TextStyle(
                            color: col,
                            fontSize: 16,
                            fontWeight: FontWeight.w800)),
                    Text('${pct.toStringAsFixed(2)}%',
                        style: TextStyle(color: col, fontSize: 11.5)),
                  ]),
                ]),
                const SizedBox(height: 8),
                Container(height: 1, color: const Color(0x22FFFFFF)),
                const SizedBox(height: 8),
                Row(children: [
                  _mini('Cash', money(store.cash)),
                  _mini('Margin used', money(store.invested)),
                  _mini('Open P&L', money(open), tone(open)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _tabBox(String title, IconData icon, int count, int ix) {
    final on = view == ix;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => view = ix),
        child: Container(
          height: 44,
          margin: EdgeInsets.only(right: ix == 0 ? 10 : 0),
          padding: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            color: const Color(0xFF04060B),
            boxShadow: [
              if (on)
                const BoxShadow(
                    color: Color(0x663B6BFF),
                    blurRadius: 14,
                    offset: Offset(0, 5)),
              const BoxShadow(
                  color: Color(0x99000000),
                  blurRadius: 8,
                  offset: Offset(0, 5)),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: on
                      ? const [Color(0xFF5B93FF), Color(0xFF2B4FB8)]
                      : const [Color(0xFF232C45), Color(0xFF111626)]),
              border: Border.all(
                  color:
                      on ? const Color(0x99FFFFFF) : const Color(0x44FFFFFF)),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 16, color: on ? Colors.white : Colors.grey),
              const SizedBox(width: 6),
              Text(title,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(10)),
                child: Text('$count',
                    style: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.bold)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _openCard(String s) {
    final p = store.pos[s]!;
    final g = store.pnl(s);
    final pct = p.margin == 0 ? 0.0 : g / p.margin * 100;
    final long = p.qty > 0;
    final now = store.price[s] ?? p.entry;
    final ot = tradeLog.openTimes[s];
    return box(
      pad: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          symLogo(s, 18),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(quoteLabel(s),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                Text('${long ? 'LONG' : 'SHORT'} ${p.lev}x',
                    style: TextStyle(
                        color: long ? green : red,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ])),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                foregroundColor: red,
                side: const BorderSide(color: red),
                minimumSize: const Size(72, 36)),
            onPressed: () => _exit(s),
            child: const Text('Exit'),
          ),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 22, runSpacing: 10, children: [
          _kv(long ? 'Buy price' : 'Sell price', fmtPrice(s, p.entry)),
          _kv('Current price', fmtPrice(s, now)),
          if (ot != null) _kv(long ? 'Buy time' : 'Sell time', _when(ot)),
          _kv('Qty', p.qty.abs().toStringAsFixed(4)),
          _kv('Margin', money(p.margin)),
          _kv('P&L', '${money(g)} (${pct.toStringAsFixed(1)}%)', tone(g)),
          _kv('Liq price', priceText(store.liq(s)), Colors.orange),
          if (p.sl != null) _kv('SL', priceText(p.sl!), red),
          if (p.tp != null) _kv('TP', priceText(p.tp!), green),
        ]),
      ]),
    );
  }

  Widget _histCard(TradeRec r) {
    final pct = r.margin == 0 ? 0.0 : r.net / r.margin * 100;
    return box(
      pad: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          symLogo(r.sym, 16),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(quoteLabel(r.sym),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                Text('${r.long ? 'LONG' : 'SHORT'} ${r.lev}x  ·  ${r.reason}',
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${r.net >= 0 ? '+' : ''}${money(r.net)}',
                style: TextStyle(
                    color: tone(r.net),
                    fontSize: 15,
                    fontWeight: FontWeight.bold)),
            Text('${pct.toStringAsFixed(1)}%',
                style: TextStyle(color: tone(r.net), fontSize: 12)),
          ]),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 22, runSpacing: 10, children: [
          _kv(r.long ? 'Buy price' : 'Sell price', fmtPrice(r.sym, r.entry)),
          _kv(r.long ? 'Sell price' : 'Buy price', fmtPrice(r.sym, r.exit)),
          _kv(r.long ? 'Buy time' : 'Sell time', _when(r.opened)),
          _kv(r.long ? 'Sell time' : 'Buy time', _when(r.closed)),
          _kv('Qty', r.qty.toStringAsFixed(4)),
          _kv('Margin', money(r.margin)),
          _kv('Gross P&L', money(r.gross), tone(r.gross)),
          _kv('Charges', money(r.fees)),
        ]),
      ]),
    );
  }

  Widget _empty(String t) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
          child: Text(t,
              style: const TextStyle(color: Colors.grey, fontSize: 15))));

  void _closeAll() {
    showDialog<void>(
      context: context,
      builder: (dc) => AlertDialog(
        title: const Text('Sab position band karein?'),
        content: Text('${store.pos.length} open position abhi ke bhav par band ho jayengi.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dc), child: const Text('Nahi')),
          FilledButton(
              onPressed: () {
                Navigator.pop(dc);
                final m = store.closeAll();
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(m)));
              },
              child: const Text('Haan, close all')),
        ],
      ),
    );
  }

  Widget _closeAllBtn(int n) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: KeepColors(
          child: GestureDetector(
            onTap: _closeAll,
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(23),
                gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFF5A5F), Color(0xFFD62839)]),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x66D62839),
                      blurRadius: 12,
                      offset: Offset(0, 4))
                ],
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text('Close All ($n)',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      );

  Widget _list() {
    if (view == 0) {
      final keys = store.pos.keys.toList();
      if (keys.isEmpty) {
        return ListView(children: [_empty('Koi open position nahi')]);
      }
      return ListView(
          padding: const EdgeInsets.only(bottom: 14),
          children: [
            _closeAllBtn(keys.length),
            for (final s in keys) _openCard(s)
          ]);
    }
    final rs = tradeLog.recs;
    if (rs.isEmpty) {
      return ListView(children: [_empty('Pichhle 5 din me koi trade nahi')]);
    }
    final tot = rs.fold<double>(0, (a, r) => a + r.net);
    final wins = rs.where((r) => r.net > 0).length;
    return ListView(padding: const EdgeInsets.only(bottom: 14), children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 12, left: 2),
        child: Text(
            '${rs.length} trades  ·  Win ${(wins / rs.length * 100).round()}%  ·  Net ${tot >= 0 ? '+' : ''}${money(tot)}',
            style: TextStyle(
                color: tone(tot), fontSize: 13, fontWeight: FontWeight.w600)),
      ),
      for (final r in rs) _histCard(r),
      const Padding(
          padding: EdgeInsets.only(top: 4, bottom: 10),
          child: Text('Sirf pichhle 5 din ki history save rehti hai.',
              style: TextStyle(color: Colors.grey, fontSize: 12))),
    ]);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, tradeLog, bonus]),
        builder: (context, _) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(children: [
            widget.header,
            const SizedBox(height: 10),
            _summary(),
            const SizedBox(height: 10),
            Row(children: [
              _tabBox('Open position', Icons.trending_up, store.pos.length, 0),
              _tabBox('History', Icons.history, tradeLog.recs.length, 1),
            ]),
            const SizedBox(height: 12),
            Expanded(child: _list()),
          ]),
        ),
      );
}
