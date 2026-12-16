import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';
import 'trade.dart';
import 'india.dart';

const descriptions = {
  'BTCUSDT': 'Bitcoin / TetherUS',
  'ETHUSDT': 'Ethereum / TetherUS',
  'SOLUSDT': 'Solana / TetherUS',
  'BNBUSDT': 'BNB / TetherUS',
  'DOGEUSDT': 'Dogecoin / TetherUS',
  'XRPUSDT': 'XRP / TetherUS',
  'ADAUSDT': 'Cardano / TetherUS',
  'PAXGUSDT': 'Gold token (1 PAXG = 1 oz)',
  'LTCUSDT': 'Litecoin / TetherUS',
  'AVAXUSDT': 'Avalanche / TetherUS',
  'LINKUSDT': 'Chainlink / TetherUS',
  'DOTUSDT': 'Polkadot / TetherUS',
  'TRXUSDT': 'TRON / TetherUS',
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
  'LTCUSDT': 0xFFBFBBBB,
  'AVAXUSDT': 0xFFE84142,
  'LINKUSDT': 0xFF2A5ADA,
  'DOTUSDT': 0xFFE6007A,
  'TRXUSDT': 0xFFEF0027,
};

class WatchStore extends ChangeNotifier {
  Map<String, List<String>> lists = {'Watchlist': coins.take(8).toList()};
  String active = 'Watchlist';
  bool loaded = false;

  List<String> get current => lists[active] ?? <String>[];
  bool has(String s) => current.contains(s);

  Future<void> load() async {
    loaded = true;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('watchlists_v1');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        final m = (d['lists'] as Map).map(
            (k, v) => MapEntry(k as String, List<String>.from(v as List)));
        if (m.isNotEmpty) {
          lists = m;
          final a = d['active'];
          active = (a is String && lists.containsKey(a)) ? a : lists.keys.first;
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'watchlists_v1', jsonEncode({'lists': lists, 'active': active}));
  }

  void select(String n) {
    active = n;
    save();
    notifyListeners();
  }

  void toggle(String s) {
    final l = lists[active];
    if (l == null) return;
    if (l.contains(s)) {
      l.remove(s);
    } else {
      l.add(s);
    }
    save();
    notifyListeners();
  }

  String? addList(String raw) {
    final n = raw.trim();
    if (n.isEmpty) return 'Naam likho';
    if (lists.containsKey(n)) return 'Ye naam pehle se hai';
    lists[n] = <String>[];
    active = n;
    save();
    notifyListeners();
    return null;
  }

  void removeList(String n) {
    if (lists.length <= 1) return;
    lists.remove(n);
    if (active == n) active = lists.keys.first;
    save();
    notifyListeners();
  }
}

final wstore = WatchStore();

// ---------- 3D (ubhre hue) box ----------

BoxDecoration raised({double r = 14, List<Color>? colors}) => BoxDecoration(
      borderRadius: BorderRadius.circular(r),
      gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors ?? const [Color(0xFF252E4A), Color(0xFF121726)]),
      border: Border.all(color: const Color(0x33FFFFFF), width: 0.8),
      boxShadow: const [
        BoxShadow(
            color: Color(0xCC000000), blurRadius: 14, offset: Offset(5, 7)),
        BoxShadow(
            color: Color(0x16FFFFFF), blurRadius: 8, offset: Offset(-3, -3)),
      ],
    );

Widget box({
  required Widget child,
  VoidCallback? onTap,
  VoidCallback? onLongPress,
  double r = 14,
  EdgeInsets pad = const EdgeInsets.all(14),
  List<Color>? colors,
  EdgeInsets margin = const EdgeInsets.only(bottom: 14, right: 6),
}) =>
    Container(
      margin: margin,
      decoration: raised(r: r, colors: colors),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(r),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(padding: pad, child: child),
        ),
      ),
    );

Widget pill(String label,
        {bool selected = false,
        IconData? icon,
        VoidCallback? onTap,
        VoidCallback? onLongPress}) =>
    box(
      r: 22,
      pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      margin: const EdgeInsets.only(right: 12, bottom: 12),
      colors:
          selected ? const [Color(0xFF5B93FF), Color(0xFF2B4FB8)] : null,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: Colors.white),
          const SizedBox(width: 8),
        ],
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w600, color: Colors.white)),
      ]),
    );

Widget coinIcon(String s, double r) {
  final base = name(s).toLowerCase();
  final short = name(s).length > 3 ? name(s).substring(0, 3) : name(s);
  final fallback = CircleAvatar(
      radius: r,
      backgroundColor: Color(iconColors[s] ?? 0xFF4F8CFF),
      child: Text(short,
          style: TextStyle(
              fontSize: r * 0.5,
              fontWeight: FontWeight.bold,
              color: Colors.white)));
  return SizedBox(
      width: r * 2,
      height: r * 2,
      child: ClipOval(
          child: Image.network(
        'https://cdn.jsdelivr.net/gh/spothq/cryptocurrency-icons@master/128/color/$base.png',
        fit: BoxFit.cover,
        errorBuilder: (c, e, st) => fallback,
        loadingBuilder: (c, child, p) => p == null ? child : fallback,
      )));
}

Widget watchRow(BuildContext context, String s) {
  final p = store.price[s] ?? 0;
  final c = store.change[s] ?? 0;
  final diff = p - p / (1 + c / 100);
  return box(
    onTap: () => Navigator.push(
        context, MaterialPageRoute(builder: (_) => TradePage(s))),
    onLongPress: () {
      wstore.toggle(s);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${name(s)} list se hata diya')));
    },
    child: Row(children: [
      Container(
        decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [
          BoxShadow(
              color: Color(0xAA000000), blurRadius: 8, offset: Offset(2, 4)),
        ]),
        child: coinIcon(s, 22),
      ),
      const SizedBox(width: 12),
      Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Text(s,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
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
  );
}

Widget indexRow(String sym) {
  final q = india.quotes[sym];
  final up = (q?.change ?? 0) >= 0;
  final col = up ? const Color(0xFF22C55E) : const Color(0xFFEF4444);
  final name = indianIndices[sym]!;
  return box(
    child: Row(children: [
      CircleAvatar(
        radius: 22,
        backgroundColor: const Color(0xFF3B5BDB),
        child: Text(name.substring(0, 2).toUpperCase(),
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: Colors.white)),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold)),
          const Text('Index',
              style: TextStyle(color: Colors.grey, fontSize: 13)),
        ]),
      ),
      if (q == null)
        const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2))
      else
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(q.price.toStringAsFixed(2),
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold)),
          Text(
              '${up ? '+' : ''}${q.change.toStringAsFixed(2)}  '
              '${up ? '+' : ''}${q.pct.toStringAsFixed(2)}%',
              style: TextStyle(color: col, fontSize: 13)),
        ]),
    ]),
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

List<Widget> watchSections(BuildContext context) => [const WatchView()];

class WatchView extends StatefulWidget {
  const WatchView({super.key});
  @override
  State<WatchView> createState() => _WatchViewState();
}

class _WatchViewState extends State<WatchView> {
  @override
  void initState() {
    super.initState();
    if (!wstore.loaded) wstore.load();
    india.start();
  }

  Future<void> newList() async {
    final ctl = TextEditingController();
    final n = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
              title: const Text('Nayi list'),
              content: TextField(
                  controller: ctl,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'List ka naam')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, ctl.text),
                    child: const Text('Banao')),
              ],
            ));
    if (n == null || !mounted) return;
    final err = wstore.addList(n);
    if (err != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Future<void> confirmDelete(String n) async {
    if (wstore.lists.length <= 1) return;
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text('"$n" list hatao?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Nahi')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Haan')),
              ],
            ));
    if (ok == true) wstore.removeList(n);
  }

  Widget searchBar() => box(
        r: 16,
        pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        margin: const EdgeInsets.only(top: 4, bottom: 16, right: 6),
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const SearchPage())),
        child: const Row(children: [
          Icon(Icons.search, color: Colors.grey),
          SizedBox(width: 10),
          Text('Symbol search karo', style: TextStyle(color: Colors.grey)),
        ]),
      );

  Widget chips() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(top: 2, left: 2, right: 12),
        child: Row(children: [
          for (final n in wstore.lists.keys)
            pill(n,
                selected: n == wstore.active,
                icon: n == wstore.active ? Icons.check : null,
                onTap: () => wstore.select(n),
                onLongPress: () => confirmDelete(n)),
          pill('Add list', icon: Icons.add, onTap: newList),
        ]),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, wstore, india]),
        builder: (context, _) {
          final syms = wstore.current;
          final crypto = [
            for (final s in syms)
              if (s != 'PAXGUSDT') s
          ];
          final isDefault = wstore.active == 'Watchlist';
          final hasGold = syms.contains('PAXGUSDT');
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                searchBar(),
                chips(),
                const SizedBox(height: 4),
                if (syms.isEmpty)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: emptyNote(
                          'Ye list khaali hai. Upar search se coin jodo.')),
                  if (isDefault)
      watchSection('Indices', [for (final s in indianIndices.keys) indexRow(s)]),
                if (isDefault)
                  watchSection(
                      'Stocks', [emptyNote('Indian stocks: jald aayega')]),
                if (hasGold || isDefault)
                  watchSection('Futures', [
                    if (hasGold) watchRow(context, 'PAXGUSDT'),
                    if (isDefault) emptyNote('Silver, Oil: jald aayega'),
                  ]),
                if (isDefault)
                  watchSection(
                      'Forex', [emptyNote('USD/INR, EUR/USD: jald aayega')]),
                if (crypto.isNotEmpty)
                  watchSection('Crypto', [
                    for (final s in crypto) watchRow(context, s),
                  ]),
                const SizedBox(height: 16),
                const Text(
                    'Coin ko der tak dabao: list se hatao. List ke naam ko der tak dabao: list hatao.',
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
              ]);
        },
      );
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchState();
}

class _SearchState extends State<SearchPage> {
  String q = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                  hintText: 'Symbol ya naam search karo',
                  border: InputBorder.none),
              onChanged: (v) => setState(() => q = v.trim().toLowerCase())),
        ),
        body: ListenableBuilder(
          listenable: Listenable.merge([store, wstore]),
          builder: (context, _) {
            final res = [
              for (final s in coins)
                if (q.isEmpty ||
                    s.toLowerCase().contains(q) ||
                    (descriptions[s] ?? '').toLowerCase().contains(q))
                  s
            ];
            return ListView(padding: const EdgeInsets.all(16), children: [
              if (res.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Kuch nahi mila',
                        style: TextStyle(color: Colors.grey))),
              for (final s in res)
                box(
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => TradePage(s))),
                  child: Row(children: [
                    coinIcon(s, 20),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(s,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                          Text(descriptions[s] ?? '',
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 13)),
                        ])),
                    IconButton(
                      icon: Icon(
                          wstore.has(s)
                              ? Icons.check_circle
                              : Icons.add_circle_outline,
                          color: wstore.has(s) ? green : Colors.grey),
                      onPressed: () => wstore.toggle(s),
                    ),
                  ]),
                ),
            ]);
          },
        ),
      );
}
