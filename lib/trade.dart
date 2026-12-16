import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'common.dart';
import 'painters.dart';

class TradePage extends StatefulWidget {
  final String symbol;
  const TradePage(this.symbol, {super.key});
  @override
  State<TradePage> createState() => _TradeState();
}

class _TradeState extends State<TradePage> {
  List<List<double>> candles = [];
  String tf = '15m';
  double visible = 50, offset = 0, startVisible = 50;
  bool long = true;
  int lev = 10;
  final qtyCtl = TextEditingController();
  final slCtl = TextEditingController();
  final tpCtl = TextEditingController();
  Timer? timer;

  Future<void> fetch() async {
    final t = tf;
    try {
      final r = await http.get(Uri.https(host, '/api/v3/klines',
          {'symbol': widget.symbol, 'interval': t, 'limit': '300'}));
      if (r.statusCode != 200 || !mounted || t != tf) return;
      setState(() => candles = [
            for (final k in jsonDecode(r.body))
              [for (var i = 1; i <= 4; i++) double.parse(k[i])]
          ]);
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    fetch();
    timer = Timer.periodic(const Duration(seconds: 3), (_) => fetch());
  }

  @override
  void dispose() {
    timer?.cancel();
    qtyCtl.dispose();
    slCtl.dispose();
    tpCtl.dispose();
    super.dispose();
  }

  double? val(TextEditingController c) => double.tryParse(c.text.trim());

  void snack(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m)));

  void submit() {
    final q = double.tryParse(qtyCtl.text.trim()) ?? 0;
    snack(store.open(widget.symbol, long, q, lev, val(slCtl), val(tpCtl)));
  }

  void onScale(ScaleUpdateDetails d) {
    final width = MediaQuery.of(context).size.width - 32 - 62;
    setState(() {
      final maxVisible = max(10.0, candles.length.toDouble());
      if (d.scale != 1.0) {
        visible = cl(startVisible / d.scale, 10.0, maxVisible);
      }
      final step = width / visible;
      offset = cl(offset + d.focalPointDelta.dx / step, 0.0,
          max(0.0, candles.length - visible));
    });
  }

  Widget kv(String k, String v, [Color? c]) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 2),
        Text(v, style: TextStyle(fontSize: 14, color: c)),
      ]);

  Widget sideButton(String label, bool isLong, Color c) => Expanded(
      child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: long == isLong ? c : const Color(0xFF222838)),
          onPressed: () => setState(() => long = isLong),
          child: Text(label)));

  Widget positionCard(String s) {
    final p = store.pos[s]!;
    final g = store.pnl(s);
    final pct = p.margin == 0 ? 0.0 : g / p.margin * 100;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration:
          BoxDecoration(color: card, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${p.qty > 0 ? 'LONG' : 'SHORT'} ${p.lev}x',
              style: TextStyle(
                  color: p.qty > 0 ? green : red,
                  fontWeight: FontWeight.bold)),
          Text('${money(g)} (${pct.toStringAsFixed(2)}%)',
              style: TextStyle(color: tone(g), fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          kv('Size', p.qty.abs().toStringAsFixed(4)),
          kv('Entry', priceText(p.entry)),
          kv('Margin', money(p.margin)),
          kv('Liq', priceText(store.liq(s)), gold),
        ]),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          kv('Stop-loss', p.sl == null ? '-' : priceText(p.sl!), red),
          kv('Target', p.tp == null ? '-' : priceText(p.tp!), green),
        ]),
        const SizedBox(height: 10),
        SizedBox(
            width: double.infinity,
            child: OutlinedButton(
                onPressed: () => snack(store.closePosition(s)),
                child: const Text('Close position'))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${name(widget.symbol)} / USDT')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final s = widget.symbol;
            final p = store.price[s] ?? 0;
            final c = store.change[s] ?? 0;
            final position = store.pos[s];
            final q = double.tryParse(qtyCtl.text.trim()) ?? 0;
            final notional = q * p;
            final liqEst = long ? p * (1 - 0.9 / lev) : p * (1 + 0.9 / lev);
            return ListView(padding: const EdgeInsets.all(16), children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(money(p),
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(width: 10),
                Text('${c.toStringAsFixed(2)}% (24h)',
                    style: TextStyle(color: tone(c))),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final t in frames)
                  ChoiceChip(
                    label: Text(t),
                    selected: t == tf,
                    onSelected: (_) {
                      setState(() {
                        tf = t;
                        offset = 0;
                        visible = 50;
                        candles = [];
                      });
                      fetch();
                    },
                  ),
              ]),
              const SizedBox(height: 8),
              GestureDetector(
                onScaleStart: (_) => startVisible = visible,
                onScaleUpdate: onScale,
                child: SizedBox(
                    height: 340,
                    width: double.infinity,
                    child: CustomPaint(
                        painter:
                            ChartPainter(candles, visible, offset, position, p))),
              ),
              const Text('Do ungli se zoom, ungli ghumakar peeche dekho',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 12),
              if (position != null) positionCard(s),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: card, borderRadius: BorderRadius.circular(12)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        sideButton('Long', true, green),
                        const SizedBox(width: 8),
                        sideButton('Short', false, red),
                      ]),
                      const SizedBox(height: 12),
                      const Text('Leverage',
                          style: TextStyle(color: Colors.grey, fontSize: 12)),
                      Wrap(spacing: 8, children: [
                        for (final l in levs)
                          ChoiceChip(
                            label: Text('${l}x'),
                            selected: l == lev,
                            onSelected: (_) => setState(() => lev = l),
                          ),
                      ]),
                      const SizedBox(height: 8),
                      TextField(
                          controller: qtyCtl,
                          onChanged: (_) => setState(() {}),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Quantity (coin)')),
                      Row(children: [
                        Expanded(
                            child: TextField(
                                controller: slCtl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                    labelText: 'Stop-loss (optional)'))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: TextField(
                                controller: tpCtl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                    labelText: 'Target (optional)'))),
                      ]),
                      const SizedBox(height: 10),
                      Text(
                          'Margin ${money(notional / lev)}   Fee ${money(notional * fee)}   Liq ~${priceText(liqEst)}',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12)),
                      Text('Available ${money(store.cash)}',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 12),
                      SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: long ? green : red,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14)),
                              onPressed: submit,
                              child: Text(
                                  long ? 'BUY / LONG' : 'SELL / SHORT'))),
                    ]),
              ),
            ]);
          },
        ),
      );
}
