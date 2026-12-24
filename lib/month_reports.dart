import 'package:flutter/material.dart';
import 'common.dart';
import 'month_stats.dart';
import 'report_card.dart';

const _gold = Color(0xFFF5C84C);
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
const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

// Journal page me ye do box dikhte hain: Daily Reports aur Monthly Reports
class MonthlyReports extends StatelessWidget {
  const MonthlyReports({super.key});

  Widget _box(BuildContext context, String title, String sub, IconData icon,
          Widget page, bool left) =>
      Expanded(
        child: GestureDetector(
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => page)),
          child: Container(
            margin: EdgeInsets.only(right: left ? 10 : 0),
            padding: const EdgeInsets.only(bottom: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: const Color(0xFF04060B),
              boxShadow: const [
                BoxShadow(color: Color(0x33F5C84C), blurRadius: 14),
                BoxShadow(
                    color: Color(0x99000000),
                    blurRadius: 8,
                    offset: Offset(0, 5)),
              ],
            ),
            child: Container(
              height: 84,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF3A2C08), Color(0xFF1A1406)]),
                border: Border.all(color: const Color(0x88F5C84C)),
              ),
              child: Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                          colors: [Color(0xFFFFE9A8), Color(0xFFE0B14A)])),
                  child: Icon(icon, size: 19, color: const Color(0xFF4A3200)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(title,
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: _gold))),
                        const SizedBox(height: 2),
                        FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(sub,
                                style: const TextStyle(
                                    fontSize: 10.5,
                                    color: Color(0xFFD9C79A)))),
                      ]),
                ),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          _box(context, 'Daily Reports', 'Har din ka hisaab',
              Icons.today_rounded, const DailyReportsPage(), true),
          _box(context, 'Monthly Reports', 'Har mahine ka report',
              Icons.calendar_month_rounded, const MonthlyReportsPage(), false),
        ]),
      );
}

class DailyReportsPage extends StatelessWidget {
  const DailyReportsPage({super.key});

  String _label(String k) {
    final d = DateTime.parse(k);
    return '${d.day} ${_mon[d.month - 1]} \u00b7 ${_wd[d.weekday - 1]}';
  }

  Widget _card(String k, bool live) {
    final s = monthStats.dayOf(k);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ReportCard(
        title: 'Daily Report',
        chip: _label(k),
        tag: live ? 'LIVE' : null,
        n: s.n,
        wins: s.wins,
        profit: s.profit,
        loss: s.loss,
        fees: s.fees,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        appBar: AppBar(title: const Text('Daily Reports')),
        body: ListenableBuilder(
          listenable: monthStats,
          builder: (context, _) {
            final today = todayKey();
            final past = monthStats.days.keys.where((k) => k != today).toList()
              ..sort((a, b) => b.compareTo(a));
            return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                        'Har din subah 3 baje se shuru hota hai aur agle din ke 3 baje tak chalta hai.',
                        style: TextStyle(color: Colors.grey, fontSize: 12.5)),
                  ),
                  _card(today, true),
                  for (final k in past) _card(k, false),
                ]);
          },
        ),
      );
}

class MonthlyReportsPage extends StatelessWidget {
  const MonthlyReportsPage({super.key});

  String _label(String k) =>
      '${_mon[int.parse(k.substring(5, 7)) - 1]} ${k.substring(0, 4)}';

  Widget _card(String k, MonthSum s, bool live) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: ReportCard(
          title: 'Monthly Report',
          chip: _label(k),
          tag: live ? 'LIVE' : 'SAVED',
          n: s.n,
          wins: s.wins,
          profit: s.profit,
          loss: s.loss,
          fees: s.fees,
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        appBar: AppBar(title: const Text('Monthly Reports')),
        body: ListenableBuilder(
          listenable: monthStats,
          builder: (context, _) {
            final cur = nowKey();
            final keys = monthStats.archive.keys.where((k) => k != cur).toList()
              ..sort((a, b) => b.compareTo(a));
            return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                        'Har mahine ki 1 tarikh subah 3 baje us mahine ka report yaha apne aap save ho jata hai.',
                        style: TextStyle(color: Colors.grey, fontSize: 12.5)),
                  ),
                  _card(cur, monthStats.sum(), true),
                  for (final k in keys)
                    _card(k, sumOfArr(monthStats.archive[k]!), false),
                ]);
          },
        ),
      );
}
