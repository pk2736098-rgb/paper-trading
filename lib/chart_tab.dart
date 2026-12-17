import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'common.dart';
import 'painters.dart';
import 'trade.dart';
import 'fchart.dart';
import 'tvchart.dart';

class ChartTab extends StatefulWidget {
  const ChartTab({super.key});
  @override
  State<ChartTab> createState() => _ChartTabState();
}

class _ChartTabState extends State<ChartTab> {
  String sym = 'BTCUSDT';
  String tf = '15m';
  List<List<double>> candles = [];
  double visible = 60, offset = 0, startVisible = 60;
  Timer? timer;

  Future<void> fetch() async {
    final s = sym, t = tf;
    try {
      final r = await http.get(Uri.https(host, '/api/v3/klines',
          {'symbol': s, 'interval': t, 'limit': '300'}));
      if (r.statusCode != 200 || !mounted || s != sym || t != tf) return;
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
    super.dispose();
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

  void openFull() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => TvChartPage(sym)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final p = store.price[sym] ?? 0;
          final c = store.change[sym] ?? 0;
          final position = store.pos[sym];
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final s in coins)
                        Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(name(s)),
                              selected: s == sym,
                              onSelected: (_) {
                                setState(() {
                                  sym = s;
                                  offset = 0;
                                  visible = 60;
                                  candles = [];
                                });
                                fetch();
                              },
                            )),
                    ])),
                const SizedBox(height: 10),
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
                          visible = 60;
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
                          painter: ChartPainter(
                              candles, visible, offset, position, p))),
                ),
                const SizedBox(height: 12),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                        onPressed: openFull,
                        icon: const Icon(Icons.fullscreen),
                        label: const Text('Full screen chart (tools + trade)'))),
                const SizedBox(height: 8),
                SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => TradePage(sym))),
                        child: Text('${name(sym)} simple trade page'))),
              ]);
        },
      );
}
