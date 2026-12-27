import 'package:flutter/material.dart';
import 'common.dart';
import 'market_data.dart';
import 'perp_widgets.dart';

// Market / Limit chunne wala bar + limit price ka box
Widget orderTypeBar({
  required bool isLimit,
  required TextEditingController ctl,
  required double px,
  required ValueChanged<bool> onChange,
  required VoidCallback onText,
}) {
  Widget seg(String t, bool lim) {
    final on = isLimit == lim;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChange(lim),
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: on ? const Color(0xFF2A2E39) : Colors.transparent,
              borderRadius: BorderRadius.circular(6)),
          child: Text(t,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: on ? Colors.white : pSoft)),
        ),
      ),
    );
  }

  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
          color: const Color(0xFF14171D),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: pLine)),
      child: Row(children: [seg('Market', false), seg('Limit', true)]),
    ),
    if (isLimit) ...[
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.fromLTRB(12, 0, 6, 0),
        decoration: BoxDecoration(
            color: pPanel,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: pLine)),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: ctl,
              onChanged: (_) => onText(),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 17),
              decoration: const InputDecoration(
                  hintText: 'Limit price',
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 13)),
            ),
          ),
          TextButton(
            onPressed: () {
              if (px > 0) {
                ctl.text = priceText(px);
                onText();
              }
            },
            child: const Text('Last',
                style: TextStyle(color: pOrange, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    ],
  ]);
}

// Open Orders tab ki list
Widget ordersList(String sym, ValueChanged<int> onCancel) {
  final list = [
    for (final o in store.orders)
      if (o.sym == sym) o
  ];
  if (list.isEmpty) return pEmpty('No open orders');
  return Padding(
    padding: const EdgeInsets.all(12),
    child: Column(children: [for (final o in list) _orderCard(o, onCancel)]),
  );
}

Widget _orderCard(LimitOrder o, ValueChanged<int> onCancel) {
  final now = store.price[o.sym] ?? 0.0;
  final c = o.long ? green : red;
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
        color: pPanel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: pLine)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(quoteLabel(o.sym),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        Text('LIMIT ${o.long ? 'LONG' : 'SHORT'} ${o.lev}x',
            style: TextStyle(
                color: c, fontWeight: FontWeight.bold, fontSize: 13)),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 22, runSpacing: 10, children: [
        pKv('Size', o.qty.toStringAsFixed(4)),
        pKv('Limit price', fmtPrice(o.sym, o.price), pOrange),
        pKv('Now', now > 0 ? fmtPrice(o.sym, now) : '--'),
        pKv('Margin held', money(o.reserved)),
        pKv('SL', o.sl == null ? '-' : priceText(o.sl!), red),
        pKv('TP', o.tp == null ? '-' : priceText(o.tp!), green),
      ]),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton(
            onPressed: () => onCancel(o.id), child: const Text('Cancel order')),
      ),
    ]),
  );
}

// Future Chain / Option Chain ke liye
class ComingSoon extends StatelessWidget {
  final String title;
  const ComingSoon(this.title, {super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF5B93FF), Color(0xFF2B4FB8)]),
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFF3B6BFF).withOpacity(0.45),
                    blurRadius: 26,
                    offset: const Offset(0, 8)),
              ],
            ),
            child: const Icon(Icons.hourglass_top_rounded,
                color: Colors.white, size: 40),
          ),
          const SizedBox(height: 20),
          const Text('Coming Soon',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('$title jald aayega',
              style: const TextStyle(fontSize: 15, color: Colors.grey)),
        ]),
      );
}
