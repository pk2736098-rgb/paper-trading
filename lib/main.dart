import 'dart:async';
import 'package:flutter/material.dart';
import 'common.dart';
import 'painters.dart';
import 'watch.dart';
import 'glass.dart';
import 'chart_tab.dart';
import 'market_page.dart';
import 'tvchart.dart';
import 'trade_perp.dart';
import 'theme_mode.dart';
import 'home_cards.dart';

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
    loadTheme();
    timer = Timer.periodic(const Duration(seconds: 3), (_) => store.refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void openTrade(String s) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => PerpTradePage(s)));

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

  Widget _themeBtn() => const SizedBox(
      width: 36, height: 36, child: FittedBox(child: ThemeButton()));

  Widget header(String t) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(t,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            _themeBtn(),
          ]);

  Widget brandHeader() => Row(children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.workspace_premium,
                    color: Color(0xFFE0B14A), size: 24),
                const SizedBox(width: 6),
                ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (r) => const LinearGradient(colors: [
                    Color(0xFFFFFFFF),
                    Color(0xFFF7E1A1),
                    Color(0xFFE0B14A),
                  ]).createShader(r),
                  child: const Text('Paper Trading Pro Max',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: Colors.white)),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _themeBtn(),
      ]);

  List<Widget> home() => [
        brandHeader(),
        const SizedBox(height: 6),
        const PortfolioCard(),
        const HomeSections(),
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

  List<Widget> tradeTab() => const <Widget>[];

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
              'India aur Forex ke bhav Yahoo se aate hain.\n'
              'Account ka data sirf is phone me save rehta hai.'),
        ),
        const SizedBox(height: 24),
        OutlinedButton(
            onLongPress: store.reset,
            onPressed: () {},
            child: const Text('Reset account (der tak dabao)')),
      ];

  Widget _body(List<List<Widget> Function()> pages) {
    if (tab == 3) return const MarketPage();
    if (tab == 0) {
      return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: home()),
      );
    }
    return ListView(
        padding: const EdgeInsets.all(16), children: pages[tab]());
  }

  @override
  Widget build(BuildContext context) {
    final pages = <List<Widget> Function()>[
      home,
      watchlist,
      chartTab,
      tradeTab,
      portfolio,
      profile,
    ];
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => ThemeShell(
        child: Scaffold(
          body: SafeArea(child: _body(pages)),
          bottomNavigationBar:
              GlassNav(index: tab, onTap: (i) => setState(() => tab = i)),
        ),
      ),
    );
  }
}
