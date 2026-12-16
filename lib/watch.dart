import 'package:flutter/material.dart';
import 'common.dart';
import 'trade.dart';

const descriptions = {
  'BTCUSDT': 'Bitcoin / TetherUS',
  'ETHUSDT': 'Ethereum / TetherUS',
  'SOLUSDT': 'Solana / TetherUS',
  'BNBUSDT': 'BNB / TetherUS',
  'DOGEUSDT': 'Dogecoin / TetherUS',
  'XRPUSDT': 'XRP / TetherUS',
  'ADAUSDT': 'Cardano / TetherUS',
  'PAXGUSDT': 'Gold token (1 PAXG = 1 oz)',
};

const iconColors = {
  'BTCUSDT': 0xFFF7931A,
  'ETHUSDT': 0xFF627EEA,
  'SOLUSDT': 0xFF9945FF,
  'BNBUSDT': 0xFFF3BA2F,
  'DOGEUSDT': 0xFFC2A633,
  'XRPUSDT': 0xFF3B4252,
  'ADAUSDT': 0xFF0033AD,
  'PAXGUSDT': 0xFFD4A017,
};

Widget watchRow(BuildContext context, String s) {
  final p = store.price[s] ?? 0;
  final c = store.change[s] ?? 0;
  final diff = p - p / (1 + c / 100);
  final short = name(s).length > 3 ? name(s).substring(0, 3) : name(s);
  return InkWell(
    onTap: () => Navigator.push(
        context, MaterialPageRoute(builder: (_) => TradePage(s))),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        CircleAvatar(
            radius: 22,
            backgroundColor: Color(iconColors[s] ?? 0xFF4F8CFF),
            child: Text(short,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white))),
        const SizedBox(width: 12),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(s,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600)),
              Text(descriptions[s] ?? '',
                  style: const TextStyle(color: Colors.grey, fontSize: 13)),
            ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(priceText(p), style: const TextStyle(fontSize: 17)),
          Text(
              '${diff >= 0 ? '+' : ''}${priceText(diff)}   ${c >= 0 ? '+' : ''}${c.toStringAsFixed(2)}%',
              style: TextStyle(color: tone(c), fontSize: 13)),
        ]),
      ]),
    ),
  );
}

Widget watchSection(String title, List<Widget> children) => ExpansionTile(
      key: PageStorageKey<String>(title),
      initiallyExpanded: true,
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      children: children,
    );

Widget emptyNote(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Align(
        alignment: Alignment.centerLeft,
        child: Text(t, style: const TextStyle(color: Colors.grey))));

List<Widget> watchSections(BuildContext context) => [
      watchSection('Indices', [emptyNote('Nifty 50, Sensex: jald aayega')]),
      watchSection('Stocks', [emptyNote('Indian stocks: jald aayega')]),
      watchSection('Futures', [
        watchRow(context, 'PAXGUSDT'),
        emptyNote('Silver, Oil: jald aayega'),
      ]),
      watchSection('Forex', [emptyNote('USD/INR, EUR/USD: jald aayega')]),
      watchSection('Crypto', [
        for (final s in coins)
          if (s != 'PAXGUSDT') watchRow(context, s),
      ]),
    ];
