import 'dart:async';
import 'package:flutter/material.dart';
import 'common.dart';
import 'painters.dart';
import 'trade.dart';
import 'watch.dart';
import 'glass.dart';
import 'chart_tab.dart';
import 'market_page.dart';
import 'market_data.dart';
import 'fchart.dart';

void main() {
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: bg),
    home: const Home(),
  ));
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    store.load();
    timer = Timer.periodic(const Duration(seconds: 3), (_) => store.refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

    void openTrade(String s) => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => isYahoo(s) ? FullChartPage(s) : TradePage(s)));
      context, MaterialPageRoute(builder: (_) => TradePage(s)));

  Widget stat(String label, String value, [Color? c]) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 15, color: c)),
      ]);

  Widget title(String t) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 6),
      child: Text(t,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)));

  Widget coinRow(String s) {
    final c = store.change[s] ?? 0;
    return InkWell(
      onTap: () => openTrade(s),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFF222838)))),
        child: Row(children: [
          Expanded(
              flex: 3,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name(s), style: const TextStyle(fontSize: 16)),
                    const Text('Crypto',
                        style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ])),
          Expanded(
              flex: 3,
              child: SizedBox(
                  height: 32,
                  child: CustomPaint(
                      painter: LinePainter(store.spark[s] ?? const <double>[])))),
          Expanded(
              flex: 3,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(money(store.price[s] ?? 0),
                        style: const TextStyle(fontSize: 16)),
                    Text('${c.toStringAsFixed(2)}%',
                        style: TextStyle(color: tone(c), fontSize: 13)),
                  ])),
        ]),
      ),
    );
  }

  Widget positionRow(String s) {
    final p = store.pos[s]!;
    final g = store.pnl(s);
    final pct = p.margin == 0 ? 0.0 : g / p.margin * 100;
    return InkWell(
      onTap: () => openTrade(s),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFF222838)))),
        child: Row(children: [
          Expanded(
              flex: 3,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name(s), style: const TextStyle(fontSize: 16)),
                    Text(
                        '${p.qty.abs().toStringAsFixed(4)} ${p.qty > 0 ? 'Long' : 'Short'} ${p.lev}x',
                        style: TextStyle(
                            color: p.qty > 0 ? green : red, fontSize: 12)),
                  ])),
          Expanded(
              flex: 3,
              child: SizedBox(
                  height: 32,
                  child: CustomPaint(
                      painter: LinePainter(store.spark[s] ?? const <double>[])))),
          Expanded(
              flex: 3,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(money(g),
                        style: TextStyle(fontSize: 16, color: tone(g))),
                    Text('${pct.toStringAsFixed(2)}%',
                        style: TextStyle(color: tone(g), fontSize: 13)),
                  ])),
        ]),
      ),
    );
  }

  Widget header(String t) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(t,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF2C3550)),
                  borderRadius: BorderRadius.circular(8)),
              child: const Text('PAPER TRADING',
                  style: TextStyle(
                      color: Color(0xFF9DB4FF),
                      fontSize: 11,
                      letterSpacing: 1.5)),
            ),
          ]);

  List<Widget> home() => [
        header('Portfolio'),
        const SizedBox(height: 14),
        const PortfolioCard(),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final s in ['BTCUSDT', 'ETHUSDT', 'SOLUSDT'])
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name(s),
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
              Text((store.price[s] ?? 0).round().toString(),
                  style: const TextStyle(fontSize: 16)),
              Text('${(store.change[s] ?? 0).toStringAsFixed(2)}%',
                  style: TextStyle(
                      color: tone(store.change[s] ?? 0), fontSize: 12)),
            ]),
        ]),
        title(store.online ? 'Watchlist (live)' : 'Watchlist (connecting...)'),
        for (final s in coins.take(3)) coinRow(s),
        title('Open position'),
        if (store.pos.isEmpty)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Abhi koi position nahi. Trade tab se Long/Short lo.',
                  style: TextStyle(color: Colors.grey))),
        for (final s in store.pos.keys) positionRow(s),
      ];

  List<Widget> watchlist() => [
        header('Watchlist'),
        const SizedBox(height: 8),
        ...watchSections(context),
      ];

  List<Widget> chartTab() => [
        header('Chart'),
        const SizedBox(height: 12),
        const ChartTab(),
      ];

  List<Widget> tradeTab() => [
        header('Trade'),
        title('Coin chuno'),
        for (final s in coins) coinRow(s),
      ];

  List<Widget> portfolio() {
    final pl = store.total - start;
    return [
      header('Portfolio'),
      title('Summary'),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        stat('Total value', money(store.total)),
        stat('Cash', money(store.cash)),
        stat('P&L', money(pl), tone(pl)),
      ]),
      title('Open positions'),
      if (store.pos.isEmpty)
        const Text('Koi position nahi', style: TextStyle(color: Colors.grey)),
      for (final s in store.pos.keys) positionRow(s),
      title('History'),
      if (store.history.isEmpty)
        const Text('Abhi koi trade nahi', style: TextStyle(color: Colors.grey)),
      for (final h in store.history.take(30))
        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(h)),
    ];
  }

  List<Widget> profile() => [
        header('Profile'),
        title('Practice account'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: card, borderRadius: BorderRadius.circular(14)),
          child: const Text(
              'Shuruaati balance \$10,000 (nakli paisa).\n'
              'Crypto ke bhav Binance se live aate hain.\n'
              'Long/Short, leverage, stop-loss aur target sab paper trading hai.\n'
              'Account ka data sirf is phone me save rehta hai.'),
        ),
        const SizedBox(height: 24),
        OutlinedButton(
            onLongPress: store.reset,
            onPressed: () {},
            child: const Text('Reset account (der tak dabao)')),
      ];

  @override
  Widget build(BuildContext context) {
    final pages = [home, watchlist, chartTab, tradeTab, portfolio, profile];
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
                body: SafeArea(
            child: tab == 3
                ? const MarketPage()
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: pages[tab]())),
        bottomNavigationBar:
            GlassNav(index: tab, onTap: (i) => setState(() => tab = i)),
      ),
    );
  }
}
