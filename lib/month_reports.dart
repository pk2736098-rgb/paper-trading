import 'package:flutter/material.dart';
import 'common.dart';
import 'month_stats.dart';

const _mons = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December'
];
const _gold = Color(0xFFF5C84C);

class MonthlyReports extends StatefulWidget {
  const MonthlyReports({super.key});
  @override
  State<MonthlyReports> createState() => _MonthlyReportsState();
}

class _MonthlyReportsState extends State<MonthlyReports> {
  @override
  void initState() {
    super.initState();
    monthStats.load();
  }

  Widget _mini(String k, String v, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c.withAlpha(46), const Color(0x0AFFFFFF)]),
              border: Border.all(color: c.withAlpha(90))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k,
                style: const TextStyle(color: Color(0xFFAAB2C8), fontSize: 11)),
            const SizedBox(height: 2),
            FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(v,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: c))),
          ]),
        ),
      );

  Widget _card(String key, List<num> a) {
    final n = a[0].toInt();
    final wins = a[1].toInt();
    final profit = a[2].toDouble();
    final loss = a[3].toDouble();
    final fees = a[4].toDouble();
    final net = profit - loss;
    final col = net >= 0 ? green : red;
    final m = int.parse(key.substring(5, 7));
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF222B42), Color(0xFF0D1220)]),
        border: Border.all(color: const Color(0x55F5C84C)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x99000000), blurRadius: 10, offset: Offset(0, 6)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('${_mons[m - 1]} ${key.substring(0, 4)}',
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: _gold)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: const Color(0x2222C55E),
                borderRadius: BorderRadius.circular(8)),
            child: const Text('SAVED',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF22C55E))),
          ),
        ]),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${net >= 0 ? '+' : ''}${money(net)}',
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w900, color: col)),
          const Spacer(),
          Text(
              '$n trades  ·  Win ${n == 0 ? '-' : '${(wins / n * 100).round()}%'}',
              style: const TextStyle(color: Color(0xFFAAB2C8), fontSize: 12)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _mini('Profit', money(profit), green),
          const SizedBox(width: 8),
          _mini('Loss', money(loss), red),
          const SizedBox(width: 8),
          _mini('Charges', money(fees), const Color(0xFFFFB366)),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: monthStats,
        builder: (context, _) {
          final keys = monthStats.archive.keys.toList()
            ..sort((a, b) => b.compareTo(a));
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.calendar_month_rounded, size: 20, color: _gold),
              const SizedBox(width: 8),
              const Text('Monthly Reports',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const Spacer(),
              Text('${keys.length}',
                  style: const TextStyle(color: Colors.grey)),
            ]),
            const SizedBox(height: 10),
            if (keys.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Text(
                    'Har mahine ki 1 tarikh subah 3 baje us mahine ka report yaha apne aap save ho jayega.',
                    style: TextStyle(color: Colors.grey, fontSize: 12.5)),
              )
            else
              for (final k in keys) _card(k, monthStats.archive[k]!),
            const SizedBox(height: 6),
          ]);
        },
      );
}
