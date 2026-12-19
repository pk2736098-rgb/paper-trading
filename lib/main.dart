import 'dart:async';
import 'package:flutter/material.dart';
import 'common.dart';
import 'watch.dart';
import 'glass.dart';
import 'chart_tab.dart';
import 'market_page.dart';
import 'theme_mode.dart';
import 'home_cards.dart';
import 'trade_log.dart';
import 'auth.dart';
import 'pin_lock.dart';
import 'portfolio_page.dart';
import 'profile_page.dart';

void main() {
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: bg),
    home: const AppGate(),
  ));
}

class AppGate extends StatefulWidget {
  const AppGate({super.key});
  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    auth.load();
    tradeLog.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused && !auth.suppressLock) auth.lockNow();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          if (!auth.loaded) {
            return const Scaffold(
                backgroundColor: bg,
                body: Center(child: CircularProgressIndicator()));
          }
          return Stack(fit: StackFit.expand, children: [
            const Home(),
            if (auth.locked) const Positioned.fill(child: PinLockScreen()),
          ]);
        },
      );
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

  List<Widget> marketTab() => const <Widget>[];

  List<Widget> portfolio() => [
        header('Portfolio'),
        const SizedBox(height: 14),
        const PortfolioPage(),
      ];

  List<Widget> profile() => [
        header('Profile'),
        const SizedBox(height: 14),
        const ProfilePage(),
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
      marketTab,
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
