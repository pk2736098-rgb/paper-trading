import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'common.dart';
import 'market_data.dart';
import 'fchart.dart';

// NSE/BSE ka data TradingView ke free widget me nahi milta, isliye apna chart
bool ownChartFor(String s) => isYahoo(s) && !s.endsWith('=X');

String tvSymbol(String s) {
  if (!isYahoo(s)) return 'BINANCE:$s';
  if (s.endsWith('=X')) {
    final p = s.substring(0, s.length - 2);
        if (const ['XAUUSD', 'XAGUSD', 'XPTUSD', 'XPDUSD'].contains(p)) {
      return 'OANDA:$p';
    }
    return p.contains('INR') ? 'FX_IDC:$p' : 'FX:$p';
  }
  return s;
}

String _html(String tv, double scale) => '''<!DOCTYPE html>
<html><head>
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
<style>
html,body{margin:0;padding:0;width:100%;height:100%;overflow:hidden;background:#0e1015;position:fixed;top:0;left:0;overscroll-behavior:none;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none;-webkit-tap-highlight-color:transparent;}
#wrap{position:absolute;top:0;left:0;width:100vw;height:100vh;transform-origin:0 0;}
.tradingview-widget-container{width:100%;height:100%;}
#w{width:100%;height:calc(100% - 16px);}
#cp{height:16px;line-height:16px;text-align:center;font:10px sans-serif;color:#8a93a8;}
</style></head>
<body>
<div id="wrap">
<div class="tradingview-widget-container">
<div id="w" class="tradingview-widget-container__widget"></div>
<div id="cp">Chart by TradingView</div>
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
</div>
<script>
function setScale(s){
  var c=document.getElementById('wrap');
  c.style.width=(100/s)+'vw';
  c.style.height=(100/s)+'vh';
  c.style.transform='scale('+s+')';
}
setScale($scale);
</script>
</body></html>''';

class TvChartPage extends StatefulWidget {
  final String symbol;
  const TvChartPage(this.symbol, {super.key});
  @override
  State<TvChartPage> createState() => _TvChartState();
}

class _TvChartState extends State<TvChartPage> {
  late String sym;
  WebViewController? ctl;
  Widget? web;
  bool redirect = false;
  bool landscape = true;
  double scale = 0.8;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    sym = widget.symbol;
    if (ownChartFor(sym)) {
      redirect = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => FullChartPage(sym)));
      });
      return;
    }
    _lock();
    final c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0E1015))
      ..setNavigationDelegate(NavigationDelegate(onNavigationRequest: _nav))
      ..loadHtmlString(_html(tvSymbol(sym), scale),
          baseUrl: 'https://www.tradingview.com');
    ctl = c;
    web = WebViewWidget(controller: c);
    _poll();
    timer = Timer.periodic(const Duration(seconds: 15), (_) => _poll());
  }

  // TradingView ki website app ke andar kholne se roko (login / ad popup aate hain)
  NavigationDecision _nav(NavigationRequest r) {
    if (!r.isMainFrame) return NavigationDecision.navigate;
    final u = r.url;
    if (u.startsWith('data:') ||
        u.startsWith('about:') ||
        u == 'https://www.tradingview.com') {
      return NavigationDecision.navigate;
    }
    return NavigationDecision.prevent;
  }

  @override
  void dispose() {
    timer?.cancel();
    if (!redirect) {
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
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

  Future<void> _applyScale() async {
    try {
      await ctl?.runJavaScript('setScale($scale)');
    } catch (_) {}
  }

  void _zoom(double d) {
    setState(() => scale = cl(scale + d, 0.5, 1.3));
    _applyScale();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  void _rotate() {
    landscape = !landscape;
    scale = landscape ? 0.8 : 1.0;
    _lock();
    setState(() {});
    Future.delayed(const Duration(milliseconds: 500), _applyScale);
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
          title: Text(
              '${long ? 'BUY / LONG' : 'SELL / SHORT'}  ${quoteLabel(sym)}'),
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
                minimumSize: const Size(64, 36),
                padding: const EdgeInsets.symmetric(horizontal: 14)),
            onPressed: () => _tradeDialog(long),
            child: Text(label)),
      );

  Widget _kv(String k, String v, Color c) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$k ',
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
            Text(v,
                style: TextStyle(
                    color: c, fontSize: 13, fontWeight: FontWeight.bold)),
          ]);

  void _posSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151A24),
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ListenableBuilder(
              listenable: store,
              builder: (c, _) {
                final p = store.pos[sym];
                if (p == null) return const Text('Position band ho gayi');
                final g = store.pnl(sym);
                return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${p.qty > 0 ? 'LONG' : 'SHORT'} ${p.lev}x',
                          style: TextStyle(
                              color: p.qty > 0 ? green : red,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Wrap(spacing: 18, runSpacing: 8, children: [
                        _kv('P&L', money(g), tone(g)),
                        _kv('Entry', priceText(p.entry), gold),
                        _kv('Size', p.qty.abs().toStringAsFixed(4),
                            Colors.white),
                        _kv('Margin', money(p.margin), Colors.white),
                        if (p.sl != null) _kv('SL', priceText(p.sl!), red),
                        if (p.tp != null) _kv('TP', priceText(p.tp!), green),
                        _kv('LIQ', priceText(store.liq(sym)), Colors.orange),
                      ]),
                      const SizedBox(height: 12),
                      SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                              onPressed: () {
                                _snack(store.closePosition(sym));
                                Navigator.pop(c);
                              },
                              child: const Text('Close position'))),
                    ]);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _posChip(Pos p) {
    final g = store.pnl(sym);
    return GestureDetector(
      onTap: _posSheet,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
            color: const Color(0xFF1B2130),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0x33FFFFFF))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('${p.qty > 0 ? 'LONG' : 'SHORT'} ${p.lev}x',
              style: TextStyle(
                  color: p.qty > 0 ? green : red,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
          const SizedBox(width: 6),
          Text(money(g),
              style: TextStyle(
                  color: tone(g), fontSize: 12, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }

  Widget _bottom(double p, double c, Pos? pos) => Container(
        height: 50,
        color: const Color(0xFF12151C),
        child: Row(children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context)),
                Text(quoteLabel(sym),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Text(p == 0 ? '--' : fmtPrice(sym, p),
                    style: TextStyle(
                        color: tone(c), fontWeight: FontWeight.bold)),
                Text('  ${c >= 0 ? '+' : ''}${c.toStringAsFixed(2)}%',
                    style: TextStyle(color: tone(c), fontSize: 12)),
                if (pos != null) _posChip(pos),
                IconButton(
                    tooltip: 'Chart chhota (zyada tools dikhein)',
                    icon: const Icon(Icons.zoom_out),
                    onPressed: () => _zoom(-0.1)),
                Text('${(scale * 100).round()}%',
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
                IconButton(
                    tooltip: 'Chart bada',
                    icon: const Icon(Icons.zoom_in),
                    onPressed: () => _zoom(0.1)),
                IconButton(
                    tooltip: 'Apna chart (entry/SL/TP lines)',
                    icon: const Icon(Icons.show_chart),
                    onPressed: _ownChart),
                IconButton(
                    icon: const Icon(Icons.screen_rotation),
                    onPressed: _rotate),
              ]),
            ),
          ),
          _btn('SELL', false, red),
          _btn('BUY', true, green),
          const SizedBox(width: 8),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    if (redirect) {
      return const Scaffold(backgroundColor: Color(0xFF0E1015));
    }
    return Scaffold(
      backgroundColor: const Color(0xFF0E1015),
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final live = store.price[sym] ?? 0.0;
            final chg = store.change[sym] ?? 0.0;
            final pos = store.pos[sym];
            return Column(children: [
              Expanded(child: web!),
              _bottom(live, chg, pos),
            ]);
          },
        ),
      ),
    );
  }
}
