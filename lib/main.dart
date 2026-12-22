import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'common.dart';
import 'watch.dart';
import 'glass.dart';
import 'chart_tab.dart';
import 'market_page.dart';
import 'theme_mode.dart';
import 'home_cards.dart';
import 'trade_log.dart';
import 'auth.dart';
import 'bonus.dart';
import 'pin_lock.dart';
import 'portfolio_page.dart';
import 'profile_page.dart';
import 'keep_colors.dart';
import 'profile_hero.dart';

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
    bonus.load();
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
        HomeAvatar(onTap: () => setState(() => tab = 5)),
        const SizedBox(width: 10),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ShaderMask(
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

  Widget _body() {
    switch (tab) {
      case 0:
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: home()),
        );
      case 1:
        return ListView(
            padding: const EdgeInsets.all(16), children: watchlist());
      case 2:
        return ListView(
            padding: const EdgeInsets.all(16), children: chartTab());
      case 3:
        return const MarketPage();
      case 4:
        return PortfolioPage(header: header('Portfolio'));
      default:
        return ProfilePage(header: header('Profile'));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) => ValueListenableBuilder<bool>(
          valueListenable: darkMode,
          builder: (context, dark, child) =>
              AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  dark ? Brightness.light : Brightness.dark,
              statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            ),
            child: child!,
          ),
          child: ThemeShell(
            child: ShellMark(
              child: Scaffold(
                body: SafeArea(child: _body()),
                bottomNavigationBar: GlassNav(
                    index: tab, onTap: (i) => setState(() => tab = i)),
              ),
            ),
          ),
        ),
      );
}
