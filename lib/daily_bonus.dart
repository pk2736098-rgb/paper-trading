import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'acct_data.dart';
import 'bonus.dart';
import 'cloud.dart';

const _gold = Color(0xFFF5C84C);
const _blue = Color(0xFF3B82F6);

String _k(double v) => '\$' +
    v.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

String _short(double v) => v % 1000 == 0
    ? '${(v / 1000).toInt()}k'
    : v.toStringAsFixed(0);

bool _running = false;

// Home khulne par: pehli baar intro, phir roz ka bonus
Future<void> welcomeFlow(BuildContext context) async {
  if (_running) return;
  _running = true;
  try {
    for (var i = 0; i < 20 && acctData.busy; i++) {
      await Future.delayed(const Duration(milliseconds: 300));
    }
    if (!context.mounted) return;
    final p = await SharedPreferences.getInstance();
    if (p.getBool('onboard_v1') != true) {
      await Navigator.of(context).push(PageRouteBuilder<void>(
        opaque: true,
        pageBuilder: (_, __, ___) => const _Onboarding(),
        transitionsBuilder: (_, a, __, c) =>
            FadeTransition(opacity: a, child: c),
      ));
      await p.setBool('onboard_v1', true);
    }
    if (!context.mounted) return;
    if (bonus.dailyReady) {
      await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => const _DailyDialog());
    }
    if (!context.mounted) return;
    final a = await cloud.fetchAnnouncement();
    if (a != null && context.mounted) {
      final id = ((a['id'] ?? 0) as num).toInt();
      if ((p.getInt('ann_seen') ?? 0) != id) {
        await p.setInt('ann_seen', id);
        await showDialog<void>(
            context: context,
            builder: (_) => _AnnounceDialog('${a['title']}', '${a['body']}'));
      }
    }
  } finally {
    _running = false;
  }
}

class _Onboarding extends StatefulWidget {
  const _Onboarding();
  @override
  State<_Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<_Onboarding> {
  final ctl = PageController();
  int i = 0;

  static const pages = <List<Object>>[
    [
      Icons.account_balance_wallet_rounded,
      'Trade with \$10,000',
      'Practice with virtual money on real live prices. No real money is ever at risk.'
    ],
    [
      Icons.show_chart_rounded,
      'Real markets',
      'Crypto, Forex and Indian stocks with live charts. Go Long or Short and set Stop Loss and Take Profit.'
    ],
    [
      Icons.emoji_events_rounded,
      'Climb the leaderboard',
      'The biggest balance takes the top spot. Invite friends: you both get \$10,000, and you get a daily bonus just for logging in.'
    ],
  ];

  void _next() {
    if (i == pages.length - 1) {
      Navigator.of(context).pop();
    } else {
      ctl.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = i == pages.length - 1;
    return Scaffold(
      backgroundColor: const Color(0xFF070B14),
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(last ? '' : 'Skip',
                    style: const TextStyle(color: Colors.grey, fontSize: 15))),
          ),
          Expanded(
            child: PageView.builder(
              controller: ctl,
              itemCount: pages.length,
              onPageChanged: (v) => setState(() => i = v),
              itemBuilder: (_, n) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 130,
                        height: 130,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                              colors: [Color(0xFF4F8FF9), Color(0xFF6D4AFF)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          boxShadow: [
                            BoxShadow(
                                color: _blue.withOpacity(0.45),
                                blurRadius: 40,
                                spreadRadius: 2)
                          ],
                        ),
                        child: Icon(pages[n][0] as IconData,
                            size: 64, color: Colors.white),
                      ),
                      const SizedBox(height: 40),
                      Text(pages[n][1] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                      const SizedBox(height: 14),
                      Text(pages[n][2] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 16, height: 1.5, color: Colors.grey)),
                    ]),
              ),
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var n = 0; n < pages.length; n++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: n == i ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                    color: n == i ? _blue : const Color(0xFF2A3350),
                    borderRadius: BorderRadius.circular(8)),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 28),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28))),
                onPressed: _next,
                child: Text(last ? 'Get started' : 'Next',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _DailyDialog extends StatelessWidget {
  const _DailyDialog();

  @override
  Widget build(BuildContext context) {
    final day = bonus.nextDay;
    final amt = bonus.rewardFor(day);
    final cur = (day - 1) % Bonus.dailyRewards.length;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
              colors: [Color(0xFF1B2547), Color(0xFF0C1226)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          border: Border.all(color: const Color(0xFF2E3D7A)),
          boxShadow: [
            BoxShadow(
                color: _gold.withOpacity(0.25), blurRadius: 40, spreadRadius: 1)
          ],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    colors: [Color(0xFFFFE08A), Color(0xFFE0A82E)])),
            child: const Icon(Icons.card_giftcard_rounded,
                size: 32, color: Color(0xFF3A2800)),
          ),
          const SizedBox(height: 14),
          const Text('Daily Bonus',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white)),
          const SizedBox(height: 4),
          Text(day == 1 ? 'Login every day to earn more' : 'Day $day streak',
              style: const TextStyle(color: Colors.grey, fontSize: 14)),
          const SizedBox(height: 18),
          Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center,
              children: [
            for (var n = 0; n < Bonus.dailyRewards.length; n++)
              Container(
                width: 40,
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: n == cur
                      ? _gold.withOpacity(0.2)
                      : const Color(0xFF131C38),
                  border: Border.all(
                      color: n == cur ? _gold : const Color(0xFF26315A)),
                ),
                child: Column(children: [
                  Text('D${n + 1}',
                      style: TextStyle(
                          fontSize: 10,
                          color: n == cur ? _gold : Colors.grey)),
                  const SizedBox(height: 2),
                  Text(_short(Bonus.dailyRewards[n]),
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: n == cur ? Colors.white : Colors.grey)),
                ]),
              ),
          ]),
          const SizedBox(height: 20),
          Text('+${_k(amt)}',
              style: const TextStyle(
                  fontSize: 38, fontWeight: FontWeight.w900, color: _gold)),
          const Text('virtual cash',
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: const Color(0xFF3A2800),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26))),
              onPressed: () {
                final m = ScaffoldMessenger.of(context);
                final got = bonus.claimDaily();
                Navigator.of(context).pop();
                if (got > 0) {
                  cloud.pushScore(rankEquity(), pnlPct(), force: true);
                  acctData.backup(force: true);
                  m.showSnackBar(SnackBar(
                      content: Text('${_k(got)} added to your balance')));
                }
              },
              child: const Text('Claim',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _AnnounceDialog extends StatelessWidget {
  final String title, body;
  const _AnnounceDialog(this.title, this.body);

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
                colors: [Color(0xFF1B2547), Color(0xFF0C1226)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            border: Border.all(color: const Color(0xFF2E3D7A)),
            boxShadow: [
              BoxShadow(
                  color: _blue.withOpacity(0.3), blurRadius: 40, spreadRadius: 1)
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      colors: [Color(0xFF4F8FF9), Color(0xFF6D4AFF)])),
              child: const Icon(Icons.campaign_rounded,
                  size: 30, color: Colors.white),
            ),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
            const SizedBox(height: 10),
            Text(body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 15, height: 1.5, color: Color(0xFFC3CBE0))),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25))),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ),
      );
}
