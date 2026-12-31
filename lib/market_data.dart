import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';

class Inst {
  final String sym, title, sub, cat, group, icon;
  const Inst(this.sym, this.title, this.sub, this.cat, this.group,
      [this.icon = '']);
}

String ySym(String s) {
  const alias = {
    'XAUUSD=X': 'GC=F',
    'XAGUSD=X': 'SI=F',
    'XPTUSD=X': 'PL=F',
    'XPDUSD=X': 'PA=F',
  };
  return alias[s] ?? s;
}
bool isYahoo(String s) =>
    s.startsWith('^') || s.contains('.') || s.endsWith('=X');

const _indices = <Inst>[
  Inst('^NSEI', 'Nifty 50', 'NSE Index', 'in', 'Indices'),
  Inst('^NSEBANK', 'Bank Nifty', 'NSE Index', 'in', 'Indices'),
  Inst('^BSESN', 'Sensex', 'BSE Index', 'in', 'Indices'),
  Inst('^CNXIT', 'Nifty IT', 'NSE Index', 'in', 'Indices'),
  Inst('^CNXAUTO', 'Nifty Auto', 'NSE Index', 'in', 'Indices'),
  Inst('^CNXPHARMA', 'Nifty Pharma', 'NSE Index', 'in', 'Indices'),
  Inst('^CNXFMCG', 'Nifty FMCG', 'NSE Index', 'in', 'Indices'),
  Inst('^CNXMETAL', 'Nifty Metal', 'NSE Index', 'in', 'Indices'),
  Inst('^INDIAVIX', 'India VIX', 'Volatility Index', 'in', 'Indices'),
];

const _etfs = <Inst>[
  Inst('LIQUIDBEES.NS', 'LIQUIDBEES', 'Liquid ETF (cash / bond jaisa)', 'in',
      'ETF', 'LI'),
  Inst('GOLDBEES.NS', 'GOLDBEES', 'Gold ETF', 'in', 'ETF', 'GO'),
  Inst('SILVERBEES.NS', 'SILVERBEES', 'Silver ETF', 'in', 'ETF', 'SI'),
  Inst('NIFTYBEES.NS', 'NIFTYBEES', 'Nifty 50 ETF', 'in', 'ETF', 'NI'),
  Inst('BANKBEES.NS', 'BANKBEES', 'Bank Nifty ETF', 'in', 'ETF', 'BA'),
];

const _stockPairs = <List<String>>[
  ['RELIANCE', 'Reliance Industries'],
  ['TCS', 'Tata Consultancy'],
  ['HDFCBANK', 'HDFC Bank'],
  ['ICICIBANK', 'ICICI Bank'],
  ['INFY', 'Infosys'],
  ['HINDUNILVR', 'Hindustan Unilever'],
  ['ITC', 'ITC Ltd'],
  ['SBIN', 'State Bank of India'],
  ['BHARTIARTL', 'Bharti Airtel'],
  ['KOTAKBANK', 'Kotak Mahindra Bank'],
  ['LT', 'Larsen & Toubro'],
  ['AXISBANK', 'Axis Bank'],
  ['BAJFINANCE', 'Bajaj Finance'],
  ['ASIANPAINT', 'Asian Paints'],
  ['MARUTI', 'Maruti Suzuki'],
  ['SUNPHARMA', 'Sun Pharma'],
  ['TITAN', 'Titan Company'],
  ['ULTRACEMCO', 'UltraTech Cement'],
  ['NESTLEIND', 'Nestle India'],
  ['WIPRO', 'Wipro'],
  ['HCLTECH', 'HCL Technologies'],
  ['M&M', 'Mahindra & Mahindra'],
  ['NTPC', 'NTPC'],
  ['POWERGRID', 'Power Grid'],
  ['ONGC', 'ONGC'],
  ['TATASTEEL', 'Tata Steel'],
  ['JSWSTEEL', 'JSW Steel'],
  ['ADANIENT', 'Adani Enterprises'],
  ['ADANIPORTS', 'Adani Ports'],
  ['COALINDIA', 'Coal India'],
  ['TECHM', 'Tech Mahindra'],
  ['INDUSINDBK', 'IndusInd Bank'],
  ['BAJAJFINSV', 'Bajaj Finserv'],
  ['GRASIM', 'Grasim'],
  ['CIPLA', 'Cipla'],
  ['DRREDDY', 'Dr Reddys Labs'],
  ['EICHERMOT', 'Eicher Motors'],
  ['HEROMOTOCO', 'Hero MotoCorp'],
  ['BPCL', 'BPCL'],
  ['DIVISLAB', 'Divis Labs'],
  ['BRITANNIA', 'Britannia'],
  ['APOLLOHOSP', 'Apollo Hospitals'],
  ['HINDALCO', 'Hindalco'],
  ['SBILIFE', 'SBI Life'],
  ['HDFCLIFE', 'HDFC Life'],
  ['TATACONSUM', 'Tata Consumer'],
  ['BAJAJ-AUTO', 'Bajaj Auto'],
  ['SHRIRAMFIN', 'Shriram Finance'],
  ['TRENT', 'Trent'],
  ['BEL', 'Bharat Electronics'],
  ['HAL', 'Hindustan Aeronautics'],
  ['VEDL', 'Vedanta'],
  ['PNB', 'Punjab National Bank'],
  ['BANKBARODA', 'Bank of Baroda'],
  ['IOC', 'Indian Oil'],
  ['GAIL', 'GAIL India'],
  ['DLF', 'DLF'],
  ['IRCTC', 'IRCTC'],
  ['PIDILITIND', 'Pidilite'],
  ['SIEMENS', 'Siemens India'],
  ['TATAPOWER', 'Tata Power'],
  ['JIOFIN', 'Jio Financial'],
  ['DMART', 'Avenue Supermarts'],
  ['ADANIPOWER', 'Adani Power'],
  ['UPL', 'UPL'],
  ['ZYDUSLIFE', 'Zydus Lifesciences'],
  ['CANBK', 'Canara Bank'],
  ['IDFCFIRSTB', 'IDFC First Bank'],
  ['YESBANK', 'Yes Bank'],
  ['SAIL', 'SAIL'],
  ['NMDC', 'NMDC'],
  ['LUPIN', 'Lupin'],
  ['MARICO', 'Marico'],
  ['GODREJCP', 'Godrej Consumer'],
  ['HAVELLS', 'Havells'],
  ['ABB', 'ABB India'],
  ['POLYCAB', 'Polycab'],
  ['TVSMOTOR', 'TVS Motor'],
  ['ASHOKLEY', 'Ashok Leyland'],
  ['BHEL', 'BHEL'],
  ['IRFC', 'IRFC'],
  ['RECLTD', 'REC Ltd'],
  ['PFC', 'PFC'],
  ['LICI', 'LIC of India'],
];

const _extraCrypto = <String>[
  'ATOMUSDT',
  'UNIUSDT',
  'XLMUSDT',
  'ETCUSDT',
  'NEARUSDT',
  'FILUSDT',
  'AAVEUSDT',
  'APTUSDT',
  'ARBUSDT',
  'OPUSDT',
  'INJUSDT',
  'SUIUSDT',
  'SHIBUSDT',
  'BCHUSDT',
  'ICPUSDT',
  'HBARUSDT',
  'ALGOUSDT',
];

const _cn = <String, String>{
  'BTC': 'Bitcoin',
  'ETH': 'Ethereum',
  'SOL': 'Solana',
  'BNB': 'BNB',
  'DOGE': 'Dogecoin',
  'XRP': 'XRP',
  'ADA': 'Cardano',
  'PAXG': 'Gold token',
  'LTC': 'Litecoin',
  'AVAX': 'Avalanche',
  'LINK': 'Chainlink',
  'DOT': 'Polkadot',
  'TRX': 'TRON',
  'ATOM': 'Cosmos',
  'UNI': 'Uniswap',
  'XLM': 'Stellar',
  'ETC': 'Ethereum Classic',
  'NEAR': 'NEAR Protocol',
  'FIL': 'Filecoin',
  'AAVE': 'Aave',
  'APT': 'Aptos',
  'ARB': 'Arbitrum',
  'OP': 'Optimism',
  'INJ': 'Injective',
  'SUI': 'Sui',
  'SHIB': 'Shiba Inu',
  'BCH': 'Bitcoin Cash',
  'ICP': 'Internet Computer',
  'HBAR': 'Hedera',
  'ALGO': 'Algorand',
};

const _fxPairs = <List<String>>[
  ['EURUSD', 'EUR/USD', 'Euro / US Dollar', '🇪🇺🇺🇸'],
  ['GBPUSD', 'GBP/USD', 'Pound / US Dollar', '🇬🇧🇺🇸'],
  ['USDJPY', 'USD/JPY', 'US Dollar / Yen', '🇺🇸🇯🇵'],
  ['USDCHF', 'USD/CHF', 'US Dollar / Swiss Franc', '🇺🇸🇨🇭'],
  ['AUDUSD', 'AUD/USD', 'Aus Dollar / US Dollar', '🇦🇺🇺🇸'],
  ['USDCAD', 'USD/CAD', 'US Dollar / Can Dollar', '🇺🇸🇨🇦'],
  ['USDINR', 'USD/INR', 'US Dollar / Rupee', '🇺🇸🇮🇳'],
  ['EURINR', 'EUR/INR', 'Euro / Rupee', '🇪🇺🇮🇳'],
  ['GBPINR', 'GBP/INR', 'Pound / Rupee', '🇬🇧🇮🇳'],
  ['JPYINR', 'JPY/INR', 'Yen / Rupee', '🇯🇵🇮🇳'],
  ['CHFINR', 'CHF/INR', 'Swiss Franc / Rupee', '🇨🇭🇮🇳'],
  ['AUDINR', 'AUD/INR', 'Aus Dollar / Rupee', '🇦🇺🇮🇳'],
  ['CADINR', 'CAD/INR', 'Can Dollar / Rupee', '🇨🇦🇮🇳'],
  ['EURGBP', 'EUR/GBP', 'Euro / Pound', '🇪🇺🇬🇧'],
  ['EURJPY', 'EUR/JPY', 'Euro / Yen', '🇪🇺🇯🇵'],
  ['GBPJPY', 'GBP/JPY', 'Pound / Yen', '🇬🇧🇯🇵'],
  ['AUDJPY', 'AUD/JPY', 'Aus Dollar / Yen', '🇦🇺🇯🇵'],
  ['XAUUSD', 'XAU/USD', 'Gold Spot / U.S. Dollar', '🥇'],
  ['XAGUSD', 'XAG/USD', 'Silver Spot / U.S. Dollar', '🥈'],
  ['XPTUSD', 'XPT/USD', 'Platinum / U.S. Dollar', '⚪'],
  ['XPDUSD', 'XPD/USD', 'Palladium / U.S. Dollar', '⚪'],
];

final List<Inst> catalog = [
  ..._indices,
  ..._etfs,
  for (final e in _stockPairs)
    Inst('${e[0]}.NS', e[0], 'NSE · ${e[1]}', 'in', 'Stocks',
        e[0].substring(0, 2)),
  for (final s in [...coins, ..._extraCrypto])
    Inst(s, name(s), _cn[name(s)] ?? 'Crypto', 'crypto', 'Crypto'),
  for (final e in _fxPairs)
    Inst('${e[0]}=X', e[1], e[2], 'fx', 'Forex', e[3]),
];

final Map<String, Inst> _bySym = {for (final i in catalog) i.sym: i};

Inst? instOf(String s) => _bySym[s];

String quoteLabel(String s) {
  final i = instOf(s);
  if (i == null) return '${name(s)}/USDT';
  if (i.cat == 'crypto') return '${i.title}/USDT';
  return i.title;
}

String fmtPrice(String s, double v) {
  final i = instOf(s);
  if (i != null && i.cat == 'fx') return v.toStringAsFixed(v >= 20 ? 3 : 5);
  final pre = (i != null && i.cat == 'in')
      ? (i.group == 'Indices' ? '' : '₹')
      : '\$';
  return '$pre${priceText(v)}';
}

const _yh = {'User-Agent': 'Mozilla/5.0'};

const _yTf = {
  '1m': ['1m', '1d'],
  '5m': ['5m', '5d'],
  '15m': ['15m', '5d'],
  '1h': ['60m', '1mo'],
  '4h': ['60m', '3mo'],
  '1d': ['1d', '1y'],
};

final Map<String, List<List<dynamic>>> _kCache = {};
final Map<String, DateTime> _kTime = {};

// 4h candle: UTC ke 4-ghante ke bucket (Binance jaisa), index se nahi
List<List<double>> _merge4(List<List<double>> a) {
  const b = 14400000.0;
  final out = <List<double>>[];
  double key = -1;
  for (final x in a) {
    final k = (x[0] / b).floorToDouble();
    if (out.isNotEmpty && k == key) {
      final l = out.last;
      if (x[2] > l[2]) l[2] = x[2];
      if (x[3] < l[3]) l[3] = x[3];
      l[4] = x[4];
      l[5] += x[5];
    } else {
      key = k;
      out.add([k * b, x[1], x[2], x[3], x[4], x[5]]);
    }
  }
  return out;
}

const _tfMs = <String, double>{
  '1m': 60000,
  '5m': 300000,
  '15m': 900000,
  '1h': 3600000,
  '4h': 3600000,
  '1d': 86400000,
};

// Yahoo har baar ek adha-adhura "live" row bhejta hai (alag time ke saath).
// Agar row pichhli se 1 candle se kam door hai to wo usi candle ka hissa hai.
List<List<double>> _dedupe(List<List<double>> a, double ms) {
  final out = <List<double>>[];
  for (final x in a) {
    if (out.isNotEmpty && x[0] - out.last[0] < ms * 0.9) {
      final l = out.last;
      if (x[2] > l[2]) l[2] = x[2];
      if (x[3] < l[3]) l[3] = x[3];
      l[4] = x[4];
      if (x[5] > l[5]) l[5] = x[5];
    } else {
      out.add(List<double>.from(x));
    }
  }
  return out;
}

// Yahoo ke candles ko Binance ke format me badalta hai: [timeMs, "o","h","l","c","v"]
// Pichhli baar ke candles phone me save: chart turant khule
Future<void> _diskSave(String s, String tf, List<List<dynamic>> rows) async {
  try {
    final p = await SharedPreferences.getInstance();
    final cut = rows.length > 300 ? rows.sublist(rows.length - 300) : rows;
    await p.setString('yk_${s}_$tf', jsonEncode(cut));
  } catch (_) {}
}

Future<List<List<dynamic>>> yahooDisk(String s, String tf) async {
  try {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('yk_${s}_$tf');
    if (raw == null) return [];
    return [
      for (final e in jsonDecode(raw) as List) List<dynamic>.from(e as List)
    ];
  } catch (_) {
    return [];
  }
}

final Map<String, Future<List<List<dynamic>>>> _fly = {};

Future<List<List<dynamic>>> yahooKlines(String s, String tf) {
  final key = '$s|$tf';
  return _fly[key] ??=
      _yahooKlinesRaw(s, tf).whenComplete(() => _fly.remove(key));
}

// query1 aur query2 dono ko ek saath bhejo, jo pehle de wahi lo
Future<http.Response> _yGet(String path) {
  final c = Completer<http.Response>();
  var fails = 0;
  void bad(Object e) {
    if (++fails == 2 && !c.isCompleted) c.completeError(e);
  }

  for (final h in const ['query1', 'query2']) {
    http
        .get(Uri.parse('https://$h.finance.yahoo.com$path'), headers: _yh)
        .timeout(const Duration(seconds: 8))
        .then((r) {
      if (r.statusCode == 200) {
        if (!c.isCompleted) c.complete(r);
      } else {
        bad('http ${r.statusCode}');
      }
    }, onError: (Object e) => bad(e));
  }
  return c.future;
}

Future<List<List<dynamic>>> _yahooKlinesRaw(String s, String tf) async {
  final key = '$s|$tf';
  final t0 = _kTime[key];
  final cached = _kCache[key];
  if (cached != null &&
      t0 != null &&
      DateTime.now().difference(t0).inSeconds < 12) {
    return cached;
  }
  final cfg = _yTf[tf] ?? const ['15m', '5d'];
  try {
    final r = await _yGet(
        '/v8/finance/chart/${Uri.encodeComponent(ySym(s))}?interval=${cfg[0]}&range=${cfg[1]}');
    final res = jsonDecode(r.body)['chart']['result'][0];
    final ts = (res['timestamp'] as List?) ?? const [];
    final q = res['indicators']['quote'][0];
    final o = q['open'] as List;
    final h = q['high'] as List;
    final l = q['low'] as List;
    final c = q['close'] as List;
    final vv = (q['volume'] as List?) ?? const [];
    var rows = <List<double>>[];
    for (var i = 0; i < ts.length; i++) {
      if (i >= c.length ||
          o[i] == null ||
          h[i] == null ||
          l[i] == null ||
          c[i] == null) {
        continue;
      }
      rows.add([
        (ts[i] as num).toDouble() * 1000,
        (o[i] as num).toDouble(),
        (h[i] as num).toDouble(),
        (l[i] as num).toDouble(),
        (c[i] as num).toDouble(),
        (i < vv.length && vv[i] != null) ? (vv[i] as num).toDouble() : 0.0,
      ]);
    }
    rows = _dedupe(rows, _tfMs[tf] ?? 900000);
    if (tf == '4h') rows = _merge4(rows);
    final out = <List<dynamic>>[
      for (final x in rows)
        [x[0], '${x[1]}', '${x[2]}', '${x[3]}', '${x[4]}', '${x[5]}']
    ];
    _kCache[key] = out;
    _kTime[key] = DateTime.now();
    _diskSave(s, tf, out);
    final pn = res['meta']['regularMarketPrice'];
    if (pn is num) store.price[s] = pn.toDouble();
    return out;
  } catch (_) {
    return cached ?? <List<dynamic>>[];
  }
}

class Market extends ChangeNotifier {
  Timer? _timer;
  List<String> _focus = [];
  DateTime _lastFull = DateTime.fromMillisecondsSinceEpoch(0);
  bool _busy = false;
  bool _again = false;

  void start() {
    if (_timer != null) return;
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => refreshNow());
  }

  void focus(List<String> syms) {
    _focus = syms;
    _lastFull = DateTime.fromMillisecondsSinceEpoch(0);
    refreshNow();
  }

    Future<void> quoteNow(String s) async {
    if (isYahoo(s)) {
      await _yQuote(s);
    } else if (!coins.contains(s)) {
      await _binanceBatch([s]);
    }
    notifyListeners();
    }
  Future<void> refreshNow() async {
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      await _run();
    } finally {
      _busy = false;
    }
    if (_again) {
      _again = false;
      refreshNow();
    }
  }

  Future<void> _run() async {
    final full = DateTime.now().difference(_lastFull).inSeconds > 60;
    final syms = <String>{...store.pos.keys};
    if (full) {
      syms.addAll(_focus);
      _lastFull = DateTime.now();
    }
    final yahoo = [
      for (final s in syms)
        if (isYahoo(s)) s
    ];
    final extra = [
      for (final s in syms)
        if (!isYahoo(s) && !coins.contains(s)) s
    ];
    await _binanceBatch(extra);
    notifyListeners();
    for (var i = 0; i < yahoo.length; i += 6) {
      await Future.wait([for (final s in yahoo.skip(i).take(6)) _yQuote(s)]);
      notifyListeners();
    }
    for (final s in extra) {
      if (store.spark[s] == null) await _binanceSpark(s);
    }
    notifyListeners();
  }

  Future<void> _yQuote(String s) async {
    try {
      final r = await http
          .get(
              Uri.parse(
                  'https://query1.finance.yahoo.com/v8/finance/chart/${Uri.encodeComponent(ySym(s))}?interval=1d&range=1mo'),
              headers: _yh)
          .timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return;
      final res = jsonDecode(r.body)['chart']['result'][0];
      final meta = res['meta'];
      final raw = res['indicators']['quote'][0]['close'] as List;
      final closes = [
        for (final v in raw)
          if (v != null) (v as num).toDouble()
      ];
      final pn = meta['regularMarketPrice'];
      final p = pn is num
          ? pn.toDouble()
          : (closes.isNotEmpty ? closes.last : 0.0);
      if (p == 0) return;
      final prev = closes.length >= 2
          ? closes[closes.length - 2]
          : ((meta['chartPreviousClose'] ?? meta['previousClose'] ?? p)
                  as num)
              .toDouble();
      store.price[s] = p;
      store.change[s] = prev == 0 ? 0.0 : (p - prev) / prev * 100;
      if (closes.isNotEmpty) {
        final sp = List<double>.from(closes);
        sp[sp.length - 1] = p;
        store.spark[s] = sp;
      }
    } catch (_) {}
  }

  Future<void> _binanceBatch(List<String> syms) async {
    if (syms.isEmpty) return;
    try {
      final r = await http
          .get(Uri.https(
              host, '/api/v3/ticker/24hr', {'symbols': jsonEncode(syms)}))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) {
        for (final t in jsonDecode(r.body)) {
          final s = t['symbol'] as String;
          store.price[s] = double.parse(t['lastPrice']);
          store.change[s] = double.parse(t['priceChangePercent']);
        }
        return;
      }
    } catch (_) {
      return;
    }
    for (final s in syms) {
      try {
        final r = await http
            .get(Uri.https(host, '/api/v3/ticker/24hr', {'symbol': s}))
            .timeout(const Duration(seconds: 8));
        if (r.statusCode != 200) continue;
        final t = jsonDecode(r.body);
        store.price[s] = double.parse(t['lastPrice']);
        store.change[s] = double.parse(t['priceChangePercent']);
      } catch (_) {}
    }
  }

  Future<void> _binanceSpark(String s) async {
    try {
      final r = await http
          .get(Uri.https(host, '/api/v3/klines',
              {'symbol': s, 'interval': '1h', 'limit': '24'}))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return;
      store.spark[s] = [for (final k in jsonDecode(r.body)) double.parse(k[4])];
    } catch (_) {}
  }
}

final market = Market();
