import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  return InkWell(
    onTap: () => Navigator.push(
        context, MaterialPageRoute(builder: (_) => TradePage(s))),
    onLongPress: () {
      wstore.toggle(s);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${name(s)} list se hata diya')));
    },
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        coinIcon(s, 22),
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

  Widget searchBar() => InkWell(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const SearchPage())),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
              color: card, borderRadius: BorderRadius.circular(12)),
          child: const Row(children: [
            Icon(Icons.search, color: Colors.grey),
            SizedBox(width: 10),
            Text('Symbol search karo', style: TextStyle(color: Colors.grey)),
          ]),
        ),
      );

  Widget chips() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final n in wstore.lists.keys)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onLongPress: () => confirmDelete(n),
                child: ChoiceChip(
                  label: Text(n),
                  selected: n == wstore.active,
                  onSelected: (_) => wstore.select(n),
                ),
              ),
            ),
          ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Add list'),
              onPressed: newList),
        ]),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([store, wstore]),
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
                const SizedBox(height: 12),
                chips(),
                const SizedBox(height: 8),
                if (syms.isEmpty)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: emptyNote(
                          'Ye list khaali hai. Upar search se coin jodo.')),
                if (isDefault)
                  watchSection(
                      'Indices', [emptyNote('Nifty 50, Sensex: jald aayega')]),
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
            return ListView(children: [
              if (res.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Kuch nahi mila',
                        style: TextStyle(color: Colors.grey))),
              for (final s in res)
                ListTile(
                  leading: coinIcon(s, 20),
                  title: Text(s),
                  subtitle: Text(descriptions[s] ?? ''),
                  trailing: IconButton(
                    icon: Icon(
                        wstore.has(s)
                            ? Icons.check_circle
                            : Icons.add_circle_outline,
                        color: wstore.has(s) ? green : Colors.grey),
                    onPressed: () => wstore.toggle(s),
                  ),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => TradePage(s))),
                ),
            ]);
          },
        ),
      );
}
