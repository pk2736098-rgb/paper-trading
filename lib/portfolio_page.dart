import 'package:flutter/material.dart';
import 'common.dart';
import 'market_data.dart';
import 'trade_log.dart';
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
  const PortfolioPage({super.key});
  @override
  State<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends State<PortfolioPage> {
  int view = 0;

  void _exit(String s) {
    final m = store.closePosition(s);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Widget _stat(String k, String v, [Color? c]) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 3),
        Text(v,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: c)),
      ]));

  Widget _summary() {
    final pl = store.total - start;
    return box(
      r: 18,
      pad: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Summary',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Row(children: [
          _stat('Total value', money(store.total)),
          _stat('Cash', money(store.cash)),
          _stat('P&L', money(pl), tone(pl)),
        ]),
      ]),
    );
  }

  Widget _tabBox(String title, int count, int ix) {
    final on = view == ix;
    return Expanded(
      child: box(
        r: 16,
        pad: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        margin: EdgeInsets.only(bottom: 14, right: ix == 0 ? 12 : 0),
        colors: on ? const [Color(0xFF5B93FF), Color(0xFF2B4FB8)] : null,
        onTap: () => setState(() => view = ix),
        child: Column(children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('$count',
              style: TextStyle(
                  fontSize: 13, color: on ? Colors.white : Colors.grey)),
        ]),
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
          _kv(long ? 'Kharida @' : 'Becha @', fmtPrice(s, p.entry)),
          _kv('Abhi bhav', fmtPrice(s, now)),
          _kv('Qty', p.qty.abs().toStringAsFixed(4)),
          _kv('Margin', money(p.margin)),
          _kv('P&L', '${money(g)} (${pct.toStringAsFixed(1)}%)', tone(g)),
          _kv('Liq', priceText(store.liq(s)), Colors.orange),
          if (p.sl != null) _kv('SL', priceText(p.sl!), red),
          if (p.tp != null) _kv('TP', priceText(p.tp!), green),
          if (ot != null) _kv('Kab', _when(ot)),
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
          _kv(r.long ? 'Kharida @' : 'Becha @', fmtPrice(r.sym, r.entry)),
          _kv(r.long ? 'Becha @' : 'Kharida @', fmtPrice(r.sym, r.exit)),
          _kv('Qty', r.qty.toStringAsFixed(4)),
          _kv('Margin', money(r.margin)),
          _kv('Gross P&L', money(r.gross), tone(r.gross)),
          _kv('Fees', money(r.fees)),
        ]),
        const SizedBox(height: 10),
        Text('${_when(r.opened)}   →   ${_when(r.closed)}',
            style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ]),
    );
  }

  Widget _empty(String t) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
          child: Text(t,
              style: const TextStyle(color: Colors.grey, fontSize: 15))));

  Widget _openList() {
    final keys = store.pos.keys.toList();
    if (keys.isEmpty) return _empty('Koi open position nahi');
    return Column(children: [for (final s in keys) _openCard(s)]);
  }

  Widget _histList() {
    final rs = tradeLog.recs;
    if (rs.isEmpty) return _empty('Pichhle 5 din me koi trade nahi');
    final tot = rs.fold<double>(0, (a, r) => a + r.net);
    final wins = rs.where((r) => r.net > 0).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
        listenable: Listenable.merge([store, tradeLog]),
        builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _summary(),
              Row(children: [
                _tabBox('Open position', store.pos.length, 0),
                _tabBox('History', tradeLog.recs.length, 1),
              ]),
              view == 0 ? _openList() : _histList(),
            ]),
      );
}
