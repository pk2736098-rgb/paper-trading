import 'package:flutter/material.dart';
import 'logos.dart';
import 'market_data.dart';

const pBg = Color(0xFF101216);
const pPanel = Color(0xFF1A1D25);
const pLine = Color(0xFF2A2E39);
const pOrange = Color(0xFFFF8A1F);
const pSoft = Color(0xFFB5BBC9);

const pQuick = <String, List<String>>{
  'crypto': ['BTCUSDT', 'ETHUSDT', 'SOLUSDT', 'BNBUSDT', 'XRPUSDT'],
  'in': ['^NSEI', '^NSEBANK', 'RELIANCE.NS', 'TCS.NS', 'HDFCBANK.NS'],
  'fx': ['EURUSD=X', 'GBPUSD=X', 'USDJPY=X', 'USDINR=X', 'AUDUSD=X'],
};

Widget pKv(String k, String v, [Color? c]) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(k, style: const TextStyle(color: pSoft, fontSize: 12.5)),
      const SizedBox(height: 2),
      Text(v,
          style: TextStyle(
              fontSize: 15.5, fontWeight: FontWeight.w600, color: c)),
    ]);

Widget pInfoRow(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Text(k, style: const TextStyle(color: pSoft, fontSize: 13)),
      const Spacer(),
      Text(v,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
    ]));

Widget pBookRow(String price, String size, Color col, double frac) => SizedBox(
      height: 28,
      child: Stack(children: [
        Positioned.fill(
            child: Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                    widthFactor: frac,
                    child: Container(color: col.withAlpha(55))))),
        Positioned.fill(
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Text(price, style: TextStyle(color: col, fontSize: 13.5)),
          const Spacer(),
          Text(size, style: const TextStyle(fontSize: 13.5)),
        ])),
      ]),
    );

Widget pEmpty(String t) => SizedBox(
    height: 190,
    child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.search_off, size: 60, color: Color(0xFF3A3F4B)),
      const SizedBox(height: 10),
      Text(t, style: const TextStyle(fontSize: 17, color: pSoft)),
    ])));

class SymPicker extends StatefulWidget {
  final String cat;
  final ValueChanged<String> onPick;
  const SymPicker(this.cat, this.onPick, {super.key});
  @override
  State<SymPicker> createState() => _SymPickerState();
}

class _SymPickerState extends State<SymPicker> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final list = [
      for (final i in catalog)
        if (i.cat == widget.cat &&
            (q.isEmpty ||
                i.title.toLowerCase().contains(q) ||
                i.sub.toLowerCase().contains(q) ||
                i.sym.toLowerCase().contains(q)))
          i
    ];
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                  hintText: 'Search...', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (c, k) {
                final i = list[k];
                return ListTile(
                  leading: instLogo(i, 18),
                  title: Text(i.title),
                  subtitle:
                      Text(i.sub, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => widget.onPick(i.sym),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
