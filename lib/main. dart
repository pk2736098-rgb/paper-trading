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

String money(double v) =>
    '${v < 0 ? '-' : ''}\$${v.abs().toStringAsFixed(v.abs() < 1 && v != 0 ? 5 : 2)}';
Color tone(double v) => v < 0 ? red : green;

class Store extends ChangeNotifier {
  double cash = start;
  Map<String, double> qty = {}, avg = {}, price = {}, change = {};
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
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('account',
        jsonEncode({'cash': cash, 'qty': qty, 'avg': avg, 'history': history}));
  }

  Future<void> refresh() async {
    try {
      final r = await http
          .get(Uri.https(host, '/api/v3/ticker/24hr',
              {'symbols': jsonEncode(coins)}))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) throw Exception();
      for (final t in jsonDecode(r.body)) {
        price[t['symbol']] = double.parse(t['lastPrice']);
        change[t['symbol']] = double.parse(t['priceChangePercent']);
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

  Widget stat(String label, String value, [Color? c]) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(value, style: TextStyle(fontSize: 16, color: c)),
      ]);

  Widget title(String t) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(t,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)));

  List<Widget> home() {
    final pl = store.total - start;
    return [
      title('Portfolio  (Paper Trading)'),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: card, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Total value', style: TextStyle(color: Colors.grey)),
          Text(money(store.total),
              style:
                  const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
          SizedBox(
              height: 60,
              width: double.infinity,
              child: CustomPaint(painter: LinePainter(store.curve))),
          const Divider(),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            stat('Cash', money(store.cash)),
            stat('Invested', money(store.invested)),
            stat('Total P&L', money(pl), tone(pl)),
          ]),
        ]),
      ),
      title(store.online ? 'Watchlist (live)' : 'Watchlist (connecting...)'),
      for (final s in coins)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(s.replaceAll('USDT', '')),
          subtitle: const Text('Crypto'),
          trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(money(store.price[s] ?? 0),
                    style: const TextStyle(fontSize: 16)),
                Text('${(store.change[s] ?? 0).toStringAsFixed(2)}%',
                    style: TextStyle(color: tone(store.change[s] ?? 0))),
              ]),
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => TradePage(s))),
        ),
    ];
  }

  List<Widget> portfolio() => [
        title('Open positions'),
        if (store.qty.isEmpty) const Text('Koi position nahi'),
        for (final s in store.qty.keys)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s),
            subtitle: Text('Qty ${store.qty[s]}'),
            trailing: Builder(builder: (_) {
              final g = store.qty[s]! *
                  ((store.price[s] ?? store.avg[s]!) - store.avg[s]!);
              return Text(money(g), style: TextStyle(color: tone(g)));
            }),
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => TradePage(s))),
          ),
        title('History'),
        for (final h in store.history.take(30)) Text(h),
        const SizedBox(height: 24),
        OutlinedButton(
            onLongPress: store.reset,
            onPressed: () {},
            child: const Text('Reset account (der tak dabao)')),
      ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) => Scaffold(
          body: SafeArea(
              child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: tab == 0 ? home() : portfolio())),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: tab,
            onTap: (i) => setState(() => tab = i),
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.work), label: 'Portfolio'),
            ],
          ),
        ),
      );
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
}
