import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';
import 'market_data.dart';

const _domains = <String, String>{
  '^NSEI': 'nseindia.com',
  '^NSEBANK': 'nseindia.com',
  '^CNXIT': 'nseindia.com',
  '^CNXAUTO': 'nseindia.com',
  '^CNXPHARMA': 'nseindia.com',
  '^CNXFMCG': 'nseindia.com',
  '^CNXMETAL': 'nseindia.com',
  '^INDIAVIX': 'nseindia.com',
  '^BSESN': 'bseindia.com',
  'LIQUIDBEES': 'nipponindiaetf.com',
  'GOLDBEES': 'nipponindiaetf.com',
  'SILVERBEES': 'nipponindiaetf.com',
  'NIFTYBEES': 'nipponindiaetf.com',
  'BANKBEES': 'nipponindiaetf.com',
  'RELIANCE': 'ril.com',
  'TCS': 'tcs.com',
  'HDFCBANK': 'hdfcbank.com',
  'ICICIBANK': 'icicibank.com',
  'INFY': 'infosys.com',
  'HINDUNILVR': 'hul.co.in',
  'ITC': 'itcportal.com',
  'SBIN': 'sbi.co.in',
  'BHARTIARTL': 'airtel.in',
  'KOTAKBANK': 'kotak.com',
  'LT': 'larsentoubro.com',
  'AXISBANK': 'axisbank.com',
  'BAJFINANCE': 'bajajfinance.in',
  'ASIANPAINT': 'asianpaints.com',
  'MARUTI': 'marutisuzuki.com',
  'SUNPHARMA': 'sunpharma.com',
  'TITAN': 'titancompany.in',
  'ULTRACEMCO': 'ultratechcement.com',
  'NESTLEIND': 'nestle.in',
  'WIPRO': 'wipro.com',
  'HCLTECH': 'hcltech.com',
  'M&M': 'mahindra.com',
  'NTPC': 'ntpc.co.in',
  'POWERGRID': 'powergrid.in',
  'ONGC': 'ongcindia.com',
  'TATASTEEL': 'tatasteel.com',
  'JSWSTEEL': 'jsw.in',
  'ADANIENT': 'adani.com',
  'ADANIPORTS': 'adaniports.com',
  'COALINDIA': 'coalindia.in',
  'TECHM': 'techmahindra.com',
  'INDUSINDBK': 'indusind.com',
  'BAJAJFINSV': 'bajajfinserv.in',
  'GRASIM': 'grasim.com',
  'CIPLA': 'cipla.com',
  'DRREDDY': 'drreddys.com',
  'EICHERMOT': 'eicher.in',
  'HEROMOTOCO': 'heromotocorp.com',
  'BPCL': 'bharatpetroleum.in',
  'DIVISLAB': 'divislabs.com',
  'BRITANNIA': 'britannia.co.in',
  'APOLLOHOSP': 'apollohospitals.com',
  'HINDALCO': 'hindalco.com',
  'SBILIFE': 'sbilife.co.in',
  'HDFCLIFE': 'hdfclife.com',
  'TATACONSUM': 'tataconsumer.com',
  'BAJAJ-AUTO': 'bajajauto.com',
  'SHRIRAMFIN': 'shriramfinance.in',
  'TRENT': 'trentlimited.com',
  'BEL': 'bel-india.in',
  'HAL': 'hal-india.co.in',
  'VEDL': 'vedantalimited.com',
  'PNB': 'pnbindia.in',
  'BANKBARODA': 'bankofbaroda.in',
  'IOC': 'iocl.com',
  'GAIL': 'gailonline.com',
  'DLF': 'dlf.in',
  'IRCTC': 'irctc.co.in',
  'PIDILITIND': 'pidilite.com',
  'SIEMENS': 'siemens.com',
  'TATAPOWER': 'tatapower.com',
  'JIOFIN': 'jfs.in',
  'DMART': 'dmartindia.com',
  'ADANIPOWER': 'adanipower.com',
  'UPL': 'upl-ltd.com',
  'ZYDUSLIFE': 'zyduslife.com',
  'CANBK': 'canarabank.com',
  'IDFCFIRSTB': 'idfcfirstbank.com',
  'YESBANK': 'yesbank.in',
  'SAIL': 'sail.co.in',
  'NMDC': 'nmdc.co.in',
  'LUPIN': 'lupin.com',
  'MARICO': 'marico.com',
  'GODREJCP': 'godrejcp.com',
  'HAVELLS': 'havells.com',
  'ABB': 'abb.com',
  'POLYCAB': 'polycab.com',
  'TVSMOTOR': 'tvsmotor.com',
  'ASHOKLEY': 'ashokleyland.com',
  'BHEL': 'bhel.com',
  'IRFC': 'irfc.co.in',
  'RECLTD': 'recindia.com',
  'PFC': 'pfcindia.com',
  'LICI': 'licindia.in',
};

const _cc = <String, int>{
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

const _flag = <String, String>{
  'EUR': 'eu',
  'USD': 'us',
  'GBP': 'gb',
  'JPY': 'jp',
  'CHF': 'ch',
  'AUD': 'au',
  'CAD': 'ca',
  'INR': 'in',
};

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

class NetLogo extends StatefulWidget {
  final List<String> urls;
  final double size, pad;
  final Widget fallback;
  final Color? bg;
  const NetLogo({
    super.key,
    required this.urls,
    required this.size,
    required this.fallback,
    this.bg,
    this.pad = 0,
  });
  @override
  State<NetLogo> createState() => _NetLogoState();
}

class _NetLogoState extends State<NetLogo> {
  int i = 0;
  int failed = -1;

  @override
  Widget build(BuildContext context) {
    if (i >= widget.urls.length) return widget.fallback;
    final img = Image.network(
      widget.urls[i],
      key: ValueKey(widget.urls[i]),
      fit: BoxFit.cover,
      errorBuilder: (c, e, st) {
        if (failed != i) {
          failed = i;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => i++);
          });
        }
        return widget.fallback;
      },
      loadingBuilder: (c, child, p) => p == null ? child : widget.fallback,
    );
    return Container(
      width: widget.size,
      height: widget.size,
      padding: EdgeInsets.all(widget.pad),
      decoration: BoxDecoration(shape: BoxShape.circle, color: widget.bg),
      child: ClipOval(child: img),
    );
  }
}

Widget cryptoLogo(String s, double r) {
  final base = name(s).toLowerCase();
  final up = name(s).toUpperCase();
  final short = up.length > 3 ? up.substring(0, 3) : up;
  final fb = CircleAvatar(
      radius: r,
      backgroundColor: Color(_cc[s] ?? 0xFF4F8CFF),
      child: Text(short,
          style: TextStyle(
              fontSize: r * 0.5,
              fontWeight: FontWeight.bold,
              color: Colors.white)));
  return NetLogo(
    urls: [
      'https://cdn.jsdelivr.net/gh/spothq/cryptocurrency-icons@master/128/color/$base.png',
      'https://assets.coincap.io/assets/icons/$base@2x.png',
    ],
    size: r * 2,
    fallback: fb,
  );
}

Widget coinIcon(String s, double r) => cryptoLogo(s, r);

Widget _flagDot(String cur, double r) {
  final code = _flag[cur];
  final fb = CircleAvatar(
      radius: r,
      backgroundColor: const Color(0xFF1C2438),
      child: Text(cur.substring(0, 1),
          style: TextStyle(
              fontSize: r * 0.8,
              fontWeight: FontWeight.bold,
              color: Colors.white)));
  if (code == null) return fb;
  return Container(
    decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF0A0D16), width: 1.5)),
    child: NetLogo(
        urls: ['https://flagcdn.com/w80/$code.png'],
        size: r * 2,
        fallback: fb),
  );
}

Widget _fxLogo(Inst i, double r) {
  final base = i.sym.substring(0, 3);
  final quote = i.sym.substring(3, 6);
  final rr = r * 0.72;
  return SizedBox(
    width: r * 2,
    height: r * 2,
    child: Stack(children: [
      Positioned(left: 0, top: 0, child: _flagDot(base, rr)),
      Positioned(right: 0, bottom: 0, child: _flagDot(quote, rr)),
    ]),
  );
}

Widget _inLogo(Inst i, double r) {
  final key = i.group == 'Indices' ? i.sym : i.title;
  final d = _domains[key];
  final txt = (i.icon.isNotEmpty ? i.icon : i.title).toUpperCase();
  final two = txt.substring(0, min(2, txt.length));
  final p = _palette[i.sym.codeUnits.fold<int>(0, (a, b) => a + b) %
      _palette.length];
  final fb = CircleAvatar(
      radius: r,
      backgroundColor: p,
      child: Text(two,
          style: TextStyle(
              fontSize: r * 0.62,
              fontWeight: FontWeight.bold,
              color: Colors.white)));
  if (d == null) return fb;
  return NetLogo(
    urls: ['https://www.google.com/s2/favicons?domain=$d&sz=128'],
    size: r * 2,
    pad: r * 0.18,
    bg: const Color(0xFFF2F4F8),
    fallback: fb,
  );
}

Widget instLogo(Inst i, double r) {
  if (i.cat == 'crypto') return cryptoLogo(i.sym, r);
  if (i.cat == 'fx') return _fxLogo(i, r);
  return _inLogo(i, r);
}

Widget symLogo(String s, double r) {
  final i = instOf(s);
  return i == null ? cryptoLogo(s, r) : instLogo(i, r);
}
