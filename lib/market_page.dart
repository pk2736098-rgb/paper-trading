import 'dart:async';
import 'package:flutter/material.dart';
import 'common.dart';
import 'keep_colors.dart';
import 'painters.dart';
import 'watch.dart';
import 'market_data.dart';
import 'fchart.dart';
import 'trade_perp.dart';

class _Note {
  final String text;
  const _Note(this.text);
}

const _palette = [
  Color(0xFF3B5BDB),
  Color(0xFF0CA678),
  Color(0xFFE8590C),
  Color(0xFF9C36B5),
  Color(0xFFC2255C),
  Color(0xFF1098AD),
  Color(0xFF5F3DC4),
  Color(0xFF2B8A3E),
];

class MarketPage extends StatefulWidget {
  const MarketPage({super.key});
  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  String cat = 'crypto';
  String q = '';
  String sort = 'def';
  final ctl = TextEditingController();
  Timer? _deb;

  @override
  void initState() {
    super.initState();
    market.start();
    market.focus(_syms(cat));
  }

  @override
  void dispose() {
    _deb?.cancel();
    ctl.dispose();
    super.dispose();
  }

  List<String> _syms(String c) => [
        for (final i in catalog)
          if (i.cat == c) i.sym
      ];

  double _chg(Inst i) => store.change[i.sym] ?? 0.0;

  List<Object> _items() {
    final ql = q.trim().toLowerCase();
    final base = [
      for (final i in catalog)
        if (ql.isEmpty
            ? i.cat == cat
            : (i.title.toLowerCase().contains(ql) ||
                i.sub.toLowerCase().contains(ql) ||
                i.sym.toLowerCase().contains(ql)))
          i
    ];
    if (base.isEmpty) return const [_Note('Kuch nahi mila')];
    if (sort == 'gain') {
      base.sort((a, b) => _chg(b).compareTo(_chg(a)));
    } else if (sort == 'loss') {
      base.sort((a, b) => _chg(a).compareTo(_chg(b)));
    } else if (sort == 'az') {
      base.sort((a, b) => a.title.compareTo(b.title));
    }
    final out = <Object>[];
    if (ql.isEmpty && cat == 'in') {
      out.add(const _Note(
          'Bhav Yahoo se aata hai, 15 minute tak late ho sakta hai'));
    } else if (ql.isEmpty && cat == 'fx') {
      out.add(const _Note('Forex bhav Yahoo se aata hai, thoda late ho sakta hai'));
    }
    if (sort != 'def') {
      out.addAll(base);
      return out;
    }
    String? g;
    for (final i in base) {
      if (i.group != g) {
        g = i.group;
        out.add(g);
      }
      out.add(i);
    }
    return out;
  }

  void _sortSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151A24),
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final e in const {
            'def': 'Default',
            'gain': 'Top gainers',
            'loss': 'Top losers',
            'az': 'A - Z',
          }.entries)
            ListTile(
              title: Text(e.value),
              trailing: sort == e.key
                  ? const Icon(Icons.check, color: Colors.green)
                  : null,
              onTap: () {
                setState(() => sort = e.key);
                Navigator.pop(c);
              },
            ),
        ]),
      ),
    );
  }

  Widget _searchBox() => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
              colors: [Color(0xFF111B36), Color(0xFF0A1022)]),
          border: Border.all(color: const Color(0xFF2F8BFF), width: 1.6),
          boxShadow: const [
            BoxShadow(color: Color(0x662F8BFF), blurRadius: 14),
            BoxShadow(
                color: Color(0xCC000000), blurRadius: 12, offset: Offset(0, 6)),
          ],
        ),
        child: Row(children: [
          const Padding(
              padding: EdgeInsets.only(left: 14),
              child: Icon(Icons.search, color: Colors.white70)),
          Expanded(
            child: TextField(
              controller: ctl,
              onChanged: (v) {
                _deb?.cancel();
                _deb = Timer(const Duration(milliseconds: 250), () {
                  if (mounted) setState(() => q = v);
                });
              },
              decoration: const InputDecoration(
                hintText: 'Search stock, crypto, forex...',
                hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
            ),
          ),
          InkWell(
            onTap: _sortSheet,
            child: Container(
              width: 50,
              height: 48,
              decoration: const BoxDecoration(
                  border: Border(left: BorderSide(color: Color(0x33FFFFFF)))),
              child: Icon(Icons.tune,
                  color: sort == 'def' ? Colors.white70 : const Color(0xFF2F8BFF)),
            ),
          ),
        ]),
      );

  Widget _catCard(String id, String title, String sub, Widget icon, Color c1,
      Color c2) {
    final on = q.isEmpty && cat == id;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            cat = id;
            q = '';
            ctl.clear();
          });
          FocusScope.of(context).unfocus();
          market.focus(_syms(id));
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFF04060B),
            boxShadow: [
              if (on) BoxShadow(color: c1.withAlpha(90), blurRadius: 18),
              const BoxShadow(
                  color: Color(0xCC000000),
                  blurRadius: 12,
                  offset: Offset(0, 8)),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c1.withAlpha(on ? 110 : 60), c2]),
              border: Border.all(
                  color: c1.withAlpha(on ? 230 : 110), width: on ? 1.6 : 1),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                      height: 32,
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: KeepColors(child: icon))),
                  const SizedBox(height: 8),
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                  Text(sub,
                      style: const TextStyle(
                          fontSize: 10, color: Color(0xFFB8C0D4))),
                  const SizedBox(height: 8),
                  Container(
                      height: 4,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          gradient: LinearGradient(
                              colors: [c1, c1.withAlpha(on ? 255 : 90)]))),
                ]),
          ),
        ),
      ),
    );
  }

  Widget _btcIcon() => const CircleAvatar(
      radius: 16,
      backgroundColor: Color(0xFFF7931A),
      child: Text('₿',
          style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)));

  Widget _fxIcons() => Row(mainAxisSize: MainAxisSize.min, children: [
        for (final t in ['€', '\$', '¥'])
          Padding(
              padding: const EdgeInsets.only(right: 3),
              child: CircleAvatar(
                  radius: 10,
                  backgroundColor: const Color(0xFF16A34A),
                  child: Text(t,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)))),
      ]);

  Widget _cards() => Row(children: [
        _catCard(
            'in',
            'Indian',
            'NSE • BSE',
            const Text('🇮🇳', style: TextStyle(fontSize: 26)),
            const Color(0xFFFF8A3D),
            const Color(0xFF2A1608)),
        const SizedBox(width: 10),
        _catCard('crypto', 'Crypto', 'Spot • Futures', _btcIcon(),
            const Color(0xFF8B5CF6), const Color(0xFF140E2E)),
        const SizedBox(width: 10),
        _catCard('fx', 'Forex', 'Major Pairs', _fxIcons(),
            const Color(0xFF22C55E), const Color(0xFF08241A)),
      ]);

  Widget _leading(Inst i) {
    if (i.cat == 'crypto') {
      return Container(
          decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [
            BoxShadow(
                color: Color(0xAA000000), blurRadius: 8, offset: Offset(2, 4)),
          ]),
          child: coinIcon(i.sym, 20));
    }
    if (i.cat == 'fx') {
      return Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
              shape: BoxShape.circle, color: Color(0xFF1C2438)),
          child: Text(i.icon, style: const TextStyle(fontSize: 13)));
    }
    if (i.group == 'Indices') {
      return const CircleAvatar(
          radius: 20,
          backgroundColor: Color(0xFF1D4ED8),
          child: Icon(Icons.show_chart, color: Colors.white, size: 22));
    }
    final p = _palette[i.sym.codeUnits.fold<int>(0, (a, b) => a + b) %
        _palette.length];
    return CircleAvatar(
        radius: 20,
        backgroundColor: p,
        child: Text(i.icon.toUpperCase(),
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.white)));
  }

  Widget _row(Inst i) {
    final has = store.price.containsKey(i.sym);
    final p = store.price[i.sym] ?? 0.0;
    final c = store.change[i.sym] ?? 0.0;
    return box(
      pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      margin: const EdgeInsets.only(bottom: 12, right: 4),
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => PerpTradePage(i.sym))),
      child: Row(children: [
        instLogo(i, 20),
        const SizedBox(width: 10),
        Expanded(
            flex: 5,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(i.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  Text(i.sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(color: Colors.grey, fontSize: 12)),
                ])),
        Expanded(
            flex: 3,
            child: SizedBox(
                height: 34,
                child: CustomPaint(
                    painter:
                        LinePainter(store.spark[i.sym] ?? const <double>[])))),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(has ? fmtPrice(i.sym, p) : '--',
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          if (has)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(c >= 0 ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                  color: tone(c), size: 20),
              Text('${c >= 0 ? '+' : ''}${c.toStringAsFixed(2)}%',
                  style: TextStyle(
                      color: tone(c),
                      fontSize: 13,
                      fontWeight: FontWeight.bold)),
            ]),
        ]),
        const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
      ]),
    );
  }

  Widget _item(Object o) {
    if (o is String) {
      return Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 0, 10),
          child: Text(o,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB8C0D4))));
    }
    if (o is _Note) {
      return Padding(
          padding: const EdgeInsets.fromLTRB(2, 4, 0, 10),
          child: Text(o.text,
              style: const TextStyle(color: Colors.grey, fontSize: 12)));
    }
    return _row(o as Inst);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, market]),
        builder: (context, _) {
          final items = _items();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 0),
            child: Column(children: [
              Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _searchBox()),
              const SizedBox(height: 14),
              Padding(
                  padding: const EdgeInsets.only(right: 4), child: _cards()),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: items.length,
                  itemBuilder: (c, i) => _item(items[i]),
                ),
              ),
            ]),
          );
        },
      );
}
