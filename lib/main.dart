import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'common.dart';
import 'premium_ui.dart';
import 'cloud.dart';
import 'login_gate.dart';
import 'watch.dart';
import 'glass.dart';
import 'market_page.dart';
import 'theme_mode.dart';
import 'home_cards.dart';
import 'trade_log.dart';
import 'auth.dart';
import 'bonus.dart';
import 'acct_data.dart';
import 'pin_lock.dart';
import 'portfolio_page.dart';
import 'profile_page.dart';
import 'profile_hero.dart';
import 'chart_hub.dart';
import 'journal.dart';
import 'flip_card.dart';
import 'daily_bonus.dart';

void main() {
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: bg),
    builder: (context, child) => AppTheme(child: child!),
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
    bonus.load().then((_) async {
      await cloud.load();
      acctData.start();
      await bonus.syncRefs();
    });
    store.addListener(_pushScore);
    premium.load();
  }

  void _pushScore() => cloud.pushScore(rankEquity(), pnlPct());

  @override
  void dispose() {
    store.removeListener(_pushScore);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
        // MPIN sirf app poori band hokar khulne par poochha jata hai
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([auth, cloud]),
        builder: (context, _) {
          if (!auth.loaded || !cloud.loaded) {
            return const Scaffold(
                backgroundColor: bg,
                body: Center(child: CircularProgressIndicator()));
          }
          if (!auth.loggedIn || !cloud.on) return const LoginGate();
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
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) welcomeFlow(context);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Widget _themeBtn() => const ThemeSlot();

  Widget header(String t, {Widget? extra}) => Row(children: [
        Text(t,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        if (extra != null) ...[const SizedBox(width: 12), extra],
        const Spacer(),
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

  // "PT Pro Max" scroll ke andar, sabse aakhir me
  Widget _footer() => SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 18),
          child: Center(
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (r) => const LinearGradient(colors: [
                Color(0xFFF7E1A1),
                Color(0xFFE0B14A),
              ]).createShader(r),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.workspace_premium, size: 18, color: Colors.white),
                SizedBox(width: 6),
                Text('PT Pro Max',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.2,
                        color: Colors.white)),
              ]),
            ),
          ),
        ),
      );

  // Upar ka hissa fixed. Neeche ka hissa scroll hota hai:
  // sections, phir ads ki khali jagah, phir PT Pro Max.
  // Aakhir tak scroll karne par PT Pro Max Total value box ke neeche aa jata hai.
  Widget _homeTab() => Stack(fit: StackFit.expand, children: [
        Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(children: [
          brandHeader(),
          const SizedBox(height: 6),
          const FlipStatsCard(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, cs) => SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const HomeSections(),
                    // Yaha baad me ads lagenge (khali jagah)
                    SizedBox(height: cs.maxHeight > 140 ? cs.maxHeight - 68 : 72.0),
                    _footer(),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
        Positioned(
          right: 16,
          top: 232,
          child: ListenableBuilder(
            listenable: premium,
            builder: (c, _) =>
                premium.isPremium ? const SizedBox.shrink() : const RemoveAdsButton(),
          ),
        ),
      ]);

  List<Widget> watchlist() => [
        header('Watchlist'),
        const SizedBox(height: 8),
        ...watchSections(context),
      ];

  Widget _body() {
    switch (tab) {
      case 0:
        return _homeTab();
      case 1:
        return ListView(
            padding: const EdgeInsets.all(16), children: watchlist());
      case 2:
        return ChartHub(header: header('Chart'));
      case 3:
        return const MarketPage();
      case 4:
        return PortfolioPage(
            header: header('Portfolio', extra: const JournalButton()));
      default:
        return ProfilePage(header: header('Profile', extra: const AddMoneyButton()));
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
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: Colors.transparent,
            body: SafeArea(child: _body()),
            bottomNavigationBar:
                GlassNav(index: tab, onTap: (i) => setState(() => tab = i)),
          ),
        ),
      );
}
