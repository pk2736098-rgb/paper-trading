import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';
import 'market_data.dart';
import 'logos.dart';
import 'tvchart.dart';
import 'trade_perp.dart';

export 'logos.dart';

const defaultWatch = <String>[
  '^NSEI',
  '^NSEBANK',
  '^BSESN',
  'RELIANCE.NS',
  'TCS.NS',
  'BTCUSDT',
  'ETHUSDT',
  'SOLUSDT',
  'BNBUSDT',
  'EURUSD=X',
  'GBPUSD=X',
  'USDINR=X',
];

class WatchStore extends ChangeNotifier {
  Map<String, List<String>> lists = {
    'Watchlist': List<String>.from(defaultWatch)
  };
  String active = 'Watchlist';
  bool loaded = false;

  List<String> get current => lists[active] ?? <String>[];
  bool has(String s) => current.contains(s);

  void _focus() => market.focus(List<String>.from(current));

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
    _focus();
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
    _focus();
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
    _focus();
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
    _focus();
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

Widget watchRow(BuildContext context, String s) {
  final i = instOf(s);
  final has = store.price.containsKey(s);
  final p = store.price[s] ?? 0.0;
  final c = store.change[s] ?? 0.0;
  final diff = p - p / (1 + c / 100);
  return box(
    onTap: () => Navigator.push(
        context, MaterialPageRoute(builder: (_) => PerpTradePage(s))),
    onLongPress: () {
      wstore.toggle(s);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${i?.title ?? s} list se hata diya')));
    },
    child: Row(children: [
      Container(
        decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [
          BoxShadow(
              color: Color(0xAA000000), blurRadius: 8, offset: Offset(2, 4)),
        ]),
        child: symLogo(s, 22),
      ),
      const SizedBox(width: 12),
      Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Text(i?.title ?? s,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            Text(i?.sub ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
          ])),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(has ? fmtPrice(s, p) : '--',
            style: const TextStyle(fontSize: 16)),
        Text(
            has
                ? '${diff >= 0 ? '+' : ''}${priceText(diff)}   ${c >= 0 ? '+' : ''}${c.toStringAsFixed(2)}%'
                : '',
            style: TextStyle(color: tone(c), fontSize: 13)),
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

const _groupOrder = ['Indices', 'ETF', 'Stocks', 'Forex', 'Crypto'];

class WatchView extends StatefulWidget {
  const WatchView({super.key});
  @override
  State<WatchView> createState() => _WatchViewState();
}

class _WatchViewState extends State<WatchView> {
  @override
  void initState() {
    super.initState();
    market.start();
    if (!wstore.loaded) {
      wstore.load();
    } else {
      market.focus(List<String>.from(wstore.current));
    }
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
          Text('Stock, crypto, forex search karo',
              style: TextStyle(color: Colors.grey)),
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
        listenable: Listenable.merge([store, wstore, market]),
        builder: (context, _) {
          final syms = wstore.current;
          final byGroup = <String, List<String>>{};
          for (final s in syms) {
            final g = instOf(s)?.group ?? 'Crypto';
            byGroup.putIfAbsent(g, () => <String>[]).add(s);
          }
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
                          'Ye list khaali hai. Upar search se kuch jodo.')),
                for (final g in _groupOrder)
                  if (byGroup.containsKey(g))
                    watchSection(g, [
                      for (final s in byGroup[g]!) watchRow(context, s),
                    ]),
                const SizedBox(height: 16),
                const Text(
                    'Row ko der tak dabao: list se hatao. List ke naam ko der tak dabao: list hatao.',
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

  bool _match(Inst i) {
    if (q.isEmpty) return true;
    final hay =
        '${i.title} ${i.sub} ${i.sym} ${i.group} ${i.cat == 'in' ? 'india indian nse bse' : ''}'
            .toLowerCase();
    return hay.contains(q);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                  hintText: 'Naam ya symbol likho (reliance, eur, btc...)',
                  border: InputBorder.none),
              onChanged: (v) => setState(() => q = v.trim().toLowerCase())),
        ),
        body: ListenableBuilder(
          listenable: Listenable.merge([store, wstore]),
          builder: (context, _) {
            final res = [
              for (final i in catalog)
                if (_match(i)) i
            ];
            if (res.isEmpty) {
              return const Center(
                  child: Text('Kuch nahi mila',
                      style: TextStyle(color: Colors.grey)));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: res.length,
              itemBuilder: (c, k) {
                final i = res[k];
                return box(
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => PerpTradePage(i.sym))),
                  child: Row(children: [
                    instLogo(i, 20),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(i.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                          Text('${i.group} · ${i.sub}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 13)),
                        ])),
                    IconButton(
                      icon: Icon(
                          wstore.has(i.sym)
                              ? Icons.check_circle
                              : Icons.add_circle_outline,
                          color: wstore.has(i.sym) ? green : Colors.grey),
                      onPressed: () => wstore.toggle(i.sym),
                    ),
                  ]),
                );
              },
            );
          },
        ),
      );
}
