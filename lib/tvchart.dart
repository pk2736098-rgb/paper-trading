import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'common.dart';
import 'market_data.dart';
import 'fchart.dart';

String tvSymbol(String s) {
  if (!isYahoo(s)) return 'BINANCE:$s';
  const idx = {
    '^NSEI': 'NSE:NIFTY',
    '^NSEBANK': 'NSE:BANKNIFTY',
    '^BSESN': 'BSE:SENSEX',
    '^CNXIT': 'NSE:CNXIT',
    '^CNXAUTO': 'NSE:CNXAUTO',
    '^CNXPHARMA': 'NSE:CNXPHARMA',
    '^CNXFMCG': 'NSE:CNXFMCG',
    '^CNXMETAL': 'NSE:CNXMETAL',
    '^INDIAVIX': 'NSE:INDIAVIX',
  };
  final m = idx[s];
  if (m != null) return m;
  if (s.endsWith('=X')) {
    final p = s.substring(0, s.length - 2);
    return p.contains('INR') ? 'FX_IDC:$p' : 'FX:$p';
  }
  if (s.endsWith('.NS')) {
    final t = s
        .substring(0, s.length - 3)
        .replaceAll('&', '_')
        .replaceAll('-', '_');
    return 'NSE:$t';
  }
  return s;
}

String _html(String tv) => '''<!DOCTYPE html>
<html><head>
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<style>
html,body{margin:0;height:100%;background:#0e1015;}
.tradingview-widget-container{height:100%;width:100%;}
a{color:#8a93a8;font-size:10px;text-decoration:none;}
</style></head>
<body>
<div class="tradingview-widget-container">
<div class="tradingview-widget-container__widget" style="height:calc(100% - 18px);width:100%"></div>
<div style="height:18px;text-align:center"><a href="https://www.tradingview.com/" target="_blank">Chart by TradingView</a></div>
<script type="text/javascript" src="https://s3.tradingview.com/external-embedding/embed-widget-advanced-chart.js" async>
{
  "autosize": true,
  "symbol": "$tv",
  "interval": "15",
  "timezone": "Asia/Kolkata",
  "theme": "dark",
  "style": "1",
  "locale": "en",
  "backgroundColor": "#0E1015",
  "withdateranges": true,
  "hide_side_toolbar": false,
  "allow_symbol_change": true,
  "save_image": false,
  "calendar": false,
  "support_host": "https://www.tradingview.com"
}
</script>
</div>
</body></html>''';

class TvChartPage extends StatefulWidget {
  final String symbol;
  const TvChartPage(this.symbol, {super.key});
  @override
  State<TvChartPage> createState() => _TvChartState();
}

class _TvChartState extends State<TvChartPage> {
  late String sym;
  late final WebViewController ctl;
  bool landscape = true;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    sym = widget.symbol;
    _lock();
    ctl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0E1015))
      ..loadHtmlString(_html(tvSymbol(sym)),
          baseUrl: 'https://www.tradingview.com');
    _poll();
    timer = Timer.periodic(const Duration(seconds: 15), (_) => _poll());
  }

  @override
  void dispose() {
    timer?.cancel();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _lock() {
    SystemChrome.setPreferredOrientations(landscape
        ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
        : [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _poll() async {
    if (isYahoo(sym)) await yahooKlines(sym, '5m');
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  void _rotate() {
    landscape = !landscape;
    _lock();
    setState(() {});
  }

  Future<void> _ownChart() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => FullChartPage(sym)));
    if (mounted) _lock();
  }

  Future<void> _tradeDialog(bool long) async {
    final qty = TextEditingController();
    final sl = TextEditingController();
    final tp = TextEditingController();
    var lev = 10;
    await showDialog<void>(
      context: context,
      builder: (dc) => StatefulBuilder(
        builder: (dc, setD) => AlertDialog(
          title: Text('${long ? 'BUY / LONG' : 'SELL / SHORT'}  ${quoteLabel(sym)}'),
          content: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'Bhav ${priceText(store.price[sym] ?? 0)}   Cash ${money(store.cash)}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, children: [
                    for (final l in levs)
                      ChoiceChip(
                          label: Text('${l}x'),
                          selected: l == lev,
                          onSelected: (_) => setD(() => lev = l)),
                  ]),
                  TextField(
                      controller: qty,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Quantity')),
                  Row(children: [
                    Expanded(
                        child: TextField(
                            controller: sl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Stop-loss'))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: TextField(
                            controller: tp,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Target'))),
                  ]),
                ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dc),
                child: const Text('Cancel')),
            FilledButton(
              style:
                  FilledButton.styleFrom(backgroundColor: long ? green : red),
              onPressed: () {
                final q = double.tryParse(qty.text.trim()) ?? 0;
                final msg = store.open(sym, long, q, lev,
                    double.tryParse(sl.text.trim()),
                    double.tryParse(tp.text.trim()));
                Navigator.pop(dc);
                _snack(msg);
              },
              child: Text(long ? 'BUY' : 'SELL'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _btn(String label, bool long, Color c) => Padding(
        padding: const EdgeInsets.only(left: 6),
        child: FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: c,
                minimumSize: const Size(60, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12)),
            onPressed: () => _tradeDialog(long),
            child: Text(label)),
      );

  Widget _top(double p, double c) => Container(
        height: 46,
        color: const Color(0xFF12151C),
        child: Row(children: [
          IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context)),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                Text(quoteLabel(sym),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 10),
                Text(p == 0 ? '--' : fmtPrice(sym, p),
                    style: TextStyle(
                        color: tone(c), fontWeight: FontWeight.bold)),
                Text('  ${c >= 0 ? '+' : ''}${c.toStringAsFixed(2)}%',
                    style: TextStyle(color: tone(c), fontSize: 12)),
              ]),
            ),
          ),
          IconButton(
              tooltip: 'Apna chart (entry/SL/TP lines)',
              icon: const Icon(Icons.show_chart),
              onPressed: _ownChart),
          IconButton(
              icon: const Icon(Icons.screen_rotation), onPressed: _rotate),
          _btn('SELL', false, red),
          _btn('BUY', true, green),
          const SizedBox(width: 10),
        ]),
      );

  Widget _kv(String k, String v, Color c) => Padding(
        padding: const EdgeInsets.only(right: 14),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('$k ', style: const TextStyle(color: Colors.grey, fontSize: 11)),
          Text(v,
              style: TextStyle(
                  color: c, fontSize: 12, fontWeight: FontWeight.bold)),
        ]),
      );

  Widget _posBar(Pos p) {
    final g = store.pnl(sym);
    return Container(
      height: 34,
      color: const Color(0xFF151A24),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          Text('${p.qty > 0 ? 'LONG' : 'SHORT'} ${p.lev}x',
              style: TextStyle(
                  color: p.qty > 0 ? green : red,
                  fontWeight: FontWeight.bold,
                  fontSize: 12)),
          const SizedBox(width: 12),
          _kv('P&L', money(g), tone(g)),
          _kv('Entry', priceText(p.entry), gold),
          if (p.sl != null) _kv('SL', priceText(p.sl!), red),
          if (p.tp != null) _kv('TP', priceText(p.tp!), green),
          _kv('LIQ', priceText(store.liq(sym)), Colors.orange),
          TextButton(
              onPressed: () => _snack(store.closePosition(sym)),
              child: const Text('Close', style: TextStyle(fontSize: 12))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0E1015),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final live = store.price[sym] ?? 0.0;
              final chg = store.change[sym] ?? 0.0;
              final pos = store.pos[sym];
              return Column(children: [
                _top(live, chg),
                if (pos != null) _posBar(pos),
                Expanded(child: WebViewWidget(controller: ctl)),
              ]);
            },
          ),
        ),
      );
}
