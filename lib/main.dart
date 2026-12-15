import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const coins = ['BTCUSDT', 'ETHUSDT', 'SOLUSDT', 'BNBUSDT', 'DOGEUSDT'];
const host = 'data-api.binance.vision';
const start = 10000.0;
const fee = 0.001;
const green = Color(0xFF22C55E), red = Color(0xFFEF4444);
const bg = Color(0xFF0A0D16), card = Color(0xFF131722);
const blue = Color(0xFF4F8CFF);

String money(double v) =>
    '${v < 0 ? '-' : ''}\$${v.abs().toStringAsFixed(v.abs() < 1 && v != 0 ? 5 : 2)}';
Color tone(double v) => v < 0 ? red : green;
String name(String s) => s.replaceAll('USDT', '');

class Store extends ChangeNotifier {
  double cash = start;
  Map<String, double> qty = {}, avg = {}, price = {}, change = {};
  Map<String, List<double>> spark = {};
  List<String> history = [];
  List<double> curve = [];
  bool online = false;

  double get invested =>
      qty.keys.fold(0, (a, s) => a + qty[s]! * avg[s]!);
  double get total =>
      cash + qty.keys.fold(0, (a, s) => a + qty[s]! * (price[s] ?? avg[s]!));

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('account');
    if (raw != null) {
      final d = jsonDecode(raw);
      cash = (d['cash'] as num).toDouble();
      for (final e in (d['qty'] as Map).entries) {
        qty[e.key] = (e.value as num).toDouble();
        avg[e.key] = (d['avg'][e.key] as num).toDouble();
      }
      history = List<String>.from(d['history']);
    }
    await refresh();
    await loadSpark();
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('account',
        jsonEncode({'cash': cash, 'qty': qty, 'avg': avg, 'history': history}));
  }

  Future<void> loadSpark() async {
    for (final s in coins) {
      try {
        final r = await http
            .get(Uri.https(host, '/api/v3/klines',
                {'symbol': s, 'interval': '1h', 'limit': '24'}))
            .timeout(const Duration(seconds: 8));
        if (r.statusCode != 200) continue;
        spark[s] = [for (final k in jsonDecode(r.body)) double.parse(k[4])];
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> refresh() async {
    try {
      final r = await http
          .get(Uri.https(host, '/api/v3/ticker/24hr',
              {'symbols': jsonEncode(coins)}))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) throw Exception();
      for (final t in jsonDecode(r.body)) {
        final s = t['symbol'] as String;
        price[s] = double.parse(t['lastPrice']);
        change[s] = double.parse(t['priceChangePercent']);
        final sp = spark[s];
        if (sp != null && sp.isNotEmpty) sp[sp.length - 1] = price[s]!;
      }
      online = true;
      if (qty.keys.every(price.containsKey)) {
        curve.add(total);
        if (curve.length > 60) curve.removeAt(0);
      }
    } catch (_) {
      online = false;
    }
    notifyListeners();
  }

  String trade(String s, double q, bool buy) {
    final p = price[s];
    if (!online || p == null) return 'Internet check karo';
    if (!q.isFinite || q <= 0) return 'Sahi quantity dalo';
    final have = qty[s] ?? 0;
    final value = q * p;
    if (buy) {
      final cost = value * (1 + fee);
      if (cost > cash) return 'Balance kam hai';
      avg[s] = (have * (avg[s] ?? 0) + cost) / (have + q);
      qty[s] = have + q;
      cash -= cost;
    } else {
      if (q > have + 1e-9) return 'Itni holding nahi hai';
      cash += value * (1 - fee);
      qty[s] = have - q;
      if (qty[s]! < 1e-9) {
        qty.remove(s);
        avg.remove(s);
      }
    }
    final msg = '${buy ? 'Buy' : 'Sell'} $q $s @ ${money(p)}';
    history.insert(0, msg);
    save();
    notifyListeners();
    return msg;
  }

  void reset() {
    cash = start;
    qty.clear();
    avg.clear();
    history.clear();
    curve.clear();
    save();
    notifyListeners();
  }
}

final store = Store();

void main() {
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: bg),
    home: const Home(),
  ));
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    store.load();
    timer = Timer.periodic(const Duration(seconds: 3), (_) => store.refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void openTrade(String s) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => TradePage(s)));

  Widget stat(String label, String value, [Color? c]) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 15, color: c)),
      ]);

  Widget title(String t) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 6),
      child: Text(t,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)));

  Widget coinRow(String s) {
    final c = store.change[s] ?? 0;
    return InkWell(
      onTap: () => openTrade(s),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFF222838)))),
        child: Row(children: [
          Expanded(
              flex: 3,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name(s), style: const TextStyle(fontSize: 16)),
                    const Text('Crypto',
                        style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ])),
          Expanded(
              flex: 3,
              child: SizedBox(
                  height: 32,
                  child: CustomPaint(
                      painter: LinePainter(store.spark[s] ?? const <double>[])))),
          Expanded(
              flex: 3,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(money(store.price[s] ?? 0),
                        style: const TextStyle(fontSize: 16)),
                    Text('${c.toStringAsFixed(2)}%',
                        style: TextStyle(color: tone(c), fontSize: 13)),
                  ])),
        ]),
      ),
    );
  }

  Widget positionRow(String s) {
    final q = store.qty[s]!;
    final a = store.avg[s]!;
    final g = q * ((store.price[s] ?? a) - a);
    final pct = a * q == 0 ? 0.0 : g / (a * q) * 100;
    return InkWell(
      onTap: () => openTrade(s),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFF222838)))),
        child: Row(children: [
          Expanded(
              flex: 3,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name(s), style: const TextStyle(fontSize: 16)),
                    Text('${q.toStringAsFixed(4)} qty, Buy',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12)),
                  ])),
          Expanded(
              flex: 3,
              child: SizedBox(
                  height: 32,
                  child: CustomPaint(
                      painter: LinePainter(store.spark[s] ?? const <double>[])))),
          Expanded(
              flex: 3,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(money(g),
                        style: TextStyle(fontSize: 16, color: tone(g))),
                    Text('${pct.toStringAsFixed(2)}%',
                        style: TextStyle(color: tone(g), fontSize: 13)),
                  ])),
        ]),
      ),
    );
  }

  Widget header(String t) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(t,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF2C3550)),
                  borderRadius: BorderRadius.circular(8)),
              child: const Text('PAPER TRADING',
                  style: TextStyle(
                      color: Color(0xFF9DB4FF),
                      fontSize: 11,
                      letterSpacing: 1.5)),
            ),
          ]);

  List<Widget> home() {
    final pl = store.total - start;
    final plPct = pl / start * 100;
    return [
      header('Portfolio'),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: card,
            border: Border.all(color: const Color(0xFF222838)),
            borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Total value', style: TextStyle(color: Colors.grey)),
          Text(money(store.total),
              style:
                  const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
          Text(
              '${pl < 0 ? '' : '+'}${money(pl)} (${plPct.toStringAsFixed(2)}%) total',
              style: TextStyle(color: tone(pl))),
          SizedBox(
              height: 70,
              width: double.infinity,
              child: CustomPaint(painter: LinePainter(store.curve))),
          const Divider(color: Color(0xFF222838)),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            stat('Cash', money(store.cash)),
            stat('Invested', money(store.invested)),
            stat('Total P&L', money(pl), tone(pl)),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (final s in ['BTCUSDT', 'ETHUSDT', 'SOLUSDT'])
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name(s),
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
            Text((store.price[s] ?? 0).round().toString(),
                style: const TextStyle(fontSize: 16)),
            Text('${(store.change[s] ?? 0).toStringAsFixed(2)}%',
                style: TextStyle(
                    color: tone(store.change[s] ?? 0), fontSize: 12)),
          ]),
      ]),
      title(store.online ? 'Watchlist (live)' : 'Watchlist (connecting...)'),
      for (final s in coins.take(3)) coinRow(s),
      title('Open position'),
      if (store.qty.isEmpty)
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Abhi koi position nahi. Trade tab se Buy karo.',
                style: TextStyle(color: Colors.grey))),
      for (final s in store.qty.keys) positionRow(s),
    ];
  }

  List<Widget> watchlist() => [
        header('Watchlist'),
        const SizedBox(height: 8),
        for (final s in coins) coinRow(s),
      ];

  List<Widget> tradeTab() => [
        header('Trade'),
        title('Coin chuno'),
        for (final s in coins) coinRow(s),
      ];

  List<Widget> portfolio() {
    final pl = store.total - start;
    return [
      header('Portfolio'),
      title('Summary'),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        stat('Total value', money(store.total)),
        stat('Cash', money(store.cash)),
        stat('P&L', money(pl), tone(pl)),
      ]),
      title('Open positions'),
      if (store.qty.isEmpty)
        const Text('Koi position nahi', style: TextStyle(color: Colors.grey)),
      for (final s in store.qty.keys) positionRow(s),
      title('History'),
      if (store.history.isEmpty)
        const Text('Abhi koi trade nahi', style: TextStyle(color: Colors.grey)),
      for (final h in store.history.take(30))
        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(h)),
    ];
  }

  List<Widget> profile() => [
        header('Profile'),
        title('Practice account'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: card, borderRadius: BorderRadius.circular(14)),
          child: const Text(
              'Shuruaati balance \$10,000 (nakli paisa).\n'
              'Crypto ke bhav Binance se live aate hain.\n'
              'Account ka data sirf is phone me save rehta hai.'),
        ),
        const SizedBox(height: 24),
        OutlinedButton(
            onLongPress: store.reset,
            onPressed: () {},
            child: const Text('Reset account (der tak dabao)')),
      ];

  @override
  Widget build(BuildContext context) {
    final pages = [home, watchlist, tradeTab, portfolio, profile];
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        body: SafeArea(
            child: ListView(
                padding: const EdgeInsets.all(16), children: pages[tab]())),
        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: bg,
          selectedItemColor: blue,
          unselectedItemColor: Colors.grey,
          currentIndex: tab,
          onTap: (i) => setState(() => tab = i),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
            BottomNavigationBarItem(
                icon: Icon(Icons.bookmark_border), label: 'Watchlist'),
            BottomNavigationBarItem(
                icon: Icon(Icons.swap_horiz), label: 'Trade'),
            BottomNavigationBarItem(
                icon: Icon(Icons.work_outline), label: 'Portfolio'),
            BottomNavigationBarItem(
                icon: Icon(Icons.person_outline), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

class TradePage extends StatefulWidget {
  final String symbol;
  const TradePage(this.symbol, {super.key});
  @override
  State<TradePage> createState() => _TradeState();
}

class _TradeState extends State<TradePage> {
  List<List<double>> candles = [];
  final input = TextEditingController();
  Timer? timer;

  Future<void> fetch() async {
    try {
      final r = await http.get(Uri.https(host, '/api/v3/klines',
          {'symbol': widget.symbol, 'interval': '1m', 'limit': '40'}));
      if (r.statusCode != 200 || !mounted) return;
      setState(() => candles = [
            for (final k in jsonDecode(r.body))
              [for (var i = 1; i <= 4; i++) double.parse(k[i])]
          ]);
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    fetch();
    timer = Timer.periodic(const Duration(seconds: 3), (_) => fetch());
  }

  @override
  void dispose() {
    timer?.cancel();
    input.dispose();
    super.dispose();
  }

  void order(bool buy) {
    final q = double.tryParse(input.text) ?? 0;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(store.trade(widget.symbol, q, buy))));
  }

  Widget button(String label, Color c, bool buy) => Expanded(
      child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: c),
          onPressed: () => order(buy),
          child: Text(label)));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.symbol)),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) =>
              ListView(padding: const EdgeInsets.all(16), children: [
            Text(money(store.price[widget.symbol] ?? 0),
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const Text('1 minute chart', style: TextStyle(color: Colors.grey)),
            SizedBox(
                height: 280,
                width: double.infinity,
                child: CustomPaint(painter: CandlePainter(candles))),
            TextField(
                controller: input,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Quantity')),
            const SizedBox(height: 8),
            Text(
                'Cash ${money(store.cash)}   Holding ${store.qty[widget.symbol] ?? 0}'),
            const SizedBox(height: 12),
            Row(children: [
              button('BUY', green, true),
              const SizedBox(width: 12),
              button('SELL', red, false),
            ]),
          ]),
        ),
      );
}

class LinePainter extends CustomPainter {
  final List<double> data;
  LinePainter(this.data);
  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final lo = data.reduce(min), range = data.reduce(max) - lo;
    final path = Path();
    for (var i = 0; i < data.length; i++) {
      final x = i * size.width / (data.length - 1);
      final y = range == 0
          ? size.height / 2
          : size.height - (data[i] - lo) / range * size.height;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = tone(data.last - data.first)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(LinePainter old) => true;
}

class CandlePainter extends CustomPainter {
  final List<List<double>> data;
  CandlePainter(this.data);
  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final hi = data.map((c) => c[1]).reduce(max);
    final lo = data.map((c) => c[2]).reduce(min);
    final range = hi == lo ? 1.0 : hi - lo;
    double y(double v) => (hi - v) / range * size.height;
    final step = size.width / data.length;
    for (var i = 0; i < data.length; i++) {
      final c = data[i];
      final x = i * step + step / 2;
      final paint = Paint()..color = tone(c[3] - c[0]);
      canvas.drawLine(Offset(x, y(c[1])), Offset(x, y(c[2])), paint);
      canvas.drawRect(
          Rect.fromLTRB(x - step * .3, y(max(c[0], c[3])), x + step * .3,
              y(min(c[0], c[3])) + 1),
          paint);
    }
  }

  @override
  bool shouldRepaint(CandlePainter old) => true;
} CandlePainter(candles))),
            TextField(
                controller: input,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Quantity')),
            const SizedBox(height: 8),
            Text(
                'Cash ${money(store.cash)}   Holding ${store.qty[widget.symbol] ?? 0}'),
            const SizedBox(height: 12),
            Row(children: [
              button('BUY', green, true),
              const SizedBox(width: 12),
              button('SELL', red, false),
            ]),
          ]),
        ),
      );
}

class LinePainter extends CustomPainter {
  final List<double> data;
  LinePainter(this.data);
  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final lo = data.reduce(min), range = data.reduce(max) - lo;
    final path = Path();
    for (var i = 0; i < data.length; i++) {
      final x = i * size.width / (data.length - 1);
      final y = range == 0
          ? size.height / 2
          : size.height - (data[i] - lo) / range * size.height;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = tone(data.last - data.first)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(LinePainter old) => true;
}

class CandlePainter extends CustomPainter {
  final List<List<double>> data;
  CandlePainter(this.data);
  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final hi = data.map((c) => c[1]).reduce(max);
    final lo = data.map((c) => c[2]).reduce(min);
    final range = hi == lo ? 1.0 : hi - lo;
    double y(double v) => (hi - v) / range * size.height;
    final step = size.width / data.length;
    for (var i = 0; i < data.length; i++) {
      final c = data[i];
      final x = i * step + step / 2;
      final paint = Paint()..color = tone(c[3] - c[0]);
      canvas.drawLine(Offset(x, y(c[1])), Offset(x, y(c[2])), paint);
      canvas.drawRect(
          Rect.fromLTRB(x - step * .3, y(max(c[0], c[3])), x + step * .3,
              y(min(c[0], c[3])) + 1),
          paint);
    }
  }

  @override
  bool shouldRepaint(CandlePainter old) => true;
}
