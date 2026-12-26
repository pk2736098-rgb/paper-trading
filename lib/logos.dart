import 'dart:math';
import 'package:flutter/material.dart';
import 'common.dart';
import 'market_data.dart';
import 'keep_colors.dart';
import 'keys.dart';

const _domains = <String, String>{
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

const _idxTag = <String, String>{
  '^NSEI': 'N50',
  '^NSEBANK': 'BNF',
  '^BSESN': 'SX',
  '^CNXIT': 'IT',
  '^CNXAUTO': 'AUTO',
  '^CNXPHARMA': 'PH',
  '^CNXFMCG': 'FMCG',
  '^CNXMETAL': 'MET',
  '^INDIAVIX': 'VIX',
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

List<String> _logoUrls(String d) => [
      if (logoDevKey.isNotEmpty)
        'https://img.logo.dev/$d?token=$logoDevKey&size=128&format=png',
      'https://t3.gstatic.com/faviconV2?client=SOCIAL&type=FAVICON&fallback_opts=TYPE,SIZE,URL&url=https://$d&size=256',
      'https://www.google.com/s2/favicons?domain=$d&sz=128',
      'https://favicon.im/$d?larger=true',
      'https://icon.horse/icon/$d',
    ];

Widget _badge(String t, Color c, double r) {
  final len = t.length;
  final fs = r * (len <= 2 ? 0.72 : (len == 3 ? 0.56 : 0.44));
  return Container(
    width: r * 2,
    height: r * 2,
    alignment: Alignment.center,
    decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c, Color.lerp(c, Colors.black, 0.45)!])),
    child: Text(t,
        style: TextStyle(
            fontSize: fs,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: len > 2 ? -0.3 : 0)),
  );
}

// Sirf sharp logo dikhata hai. Chhota mila to agla link, aakhir me fallback.
class NetLogo extends StatefulWidget {
  final List<String> urls;
  final double size, pad;
  final int minPx;
  final Widget fallback;
  final Widget? corner;
  final Color? bg;
  const NetLogo({
    super.key,
    required this.urls,
    required this.size,
    required this.fallback,
    this.bg,
    this.pad = 0,
    this.minPx = 0,
    this.corner,
  });
  @override
  State<NetLogo> createState() => _NetLogoState();
}

class _NetLogoState extends State<NetLogo> {
  int i = 0;
  bool ok = false;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  String get _key => widget.urls.join('|');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(NetLogo old) {
    super.didUpdateWidget(old);
    if (old.urls.join('|') != _key) {
      i = 0;
      ok = false;
      _load();
    }
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _stop() {
    final s = _stream, l = _listener;
    if (s != null && l != null) s.removeListener(l);
    _stream = null;
    _listener = null;
  }

  void _next() {
    i++;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  void _good(bool sync) {
    if (sync) {
      ok = true;
    } else if (mounted) {
      setState(() => ok = true);
    }
  }

  void _load() {
    _stop();
    if (i >= widget.urls.length) {
      if (mounted) setState(() => ok = false);
      return;
    }
    final stream =
        NetworkImage(widget.urls[i]).resolve(const ImageConfiguration());
    final l = ImageStreamListener((info, sync) {
      if (info.image.width < widget.minPx ||
          info.image.height < widget.minPx) {
        _next();
      } else {
        _good(sync);
      }
    }, onError: (e, st) => _next());
    _stream = stream;
    _listener = l;
    stream.addListener(l);
  }

  @override
  Widget build(BuildContext context) => KeepColors(child: _inner(context));

  Widget _inner(BuildContext context) {
    if (!ok || i >= widget.urls.length) return widget.fallback;
    final logo = Container(
      width: widget.size,
      height: widget.size,
      padding: EdgeInsets.all(widget.pad),
      decoration: BoxDecoration(shape: BoxShape.circle, color: widget.bg),
      child: ClipOval(
          child: Image.network(widget.urls[i],
              fit: BoxFit.cover,
              errorBuilder: (c, e, st) => widget.fallback)),
    );
    if (widget.corner == null) return logo;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(clipBehavior: Clip.none, children: [
        logo,
        Positioned(right: -3, bottom: -3, child: widget.corner!),
      ]),
    );
  }
}

Widget cryptoLogo(String s, double r) {
  final base = name(s).toLowerCase();
  final up = name(s).toUpperCase();
  final short = up.length > 3 ? up.substring(0, 3) : up;
  return NetLogo(
    urls: [
      'https://cdn.jsdelivr.net/gh/spothq/cryptocurrency-icons@master/128/color/$base.png',
      'https://assets.coincap.io/assets/icons/$base@2x.png',
    ],
    size: r * 2,
    fallback: _badge(short, Color(_cc[s] ?? 0xFF4F8CFF), r),
  );
}

Widget coinIcon(String s, double r) => cryptoLogo(s, r);

Widget _flagDot(String cur, double r) {
  final code = _flag[cur];
  final fb = _badge(cur.substring(0, 1), const Color(0xFF3B5BDB), r);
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

const _mTag = <String, String>{
  'XAU': 'Au',
  'XAG': 'Ag',
  'XPT': 'Pt',
  'XPD': 'Pd',
};

const _mCol = <String, List<Color>>{
  'XAU': [Color(0xFFFFE08A), Color(0xFFC9951B)],
  'XAG': [Color(0xFFF1F3F8), Color(0xFF9AA3B5)],
  'XPT': [Color(0xFFE9EDF5), Color(0xFF7C8AA5)],
  'XPD': [Color(0xFFD7DCE6), Color(0xFF6E7888)],
};

Widget? _metalLogo(Inst i, double r) {
  final b = i.sym.substring(0, 3);
  final tag = _mTag[b];
  final cols = _mCol[b];
  if (tag == null || cols == null) return null;
  return SizedBox(
    width: r * 2,
    height: r * 2,
    child: Stack(clipBehavior: Clip.none, children: [
      Container(
        width: r * 2,
        height: r * 2,
        alignment: const Alignment(-0.12, -0.12),
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: cols),
            border: Border.all(color: const Color(0x88FFFFFF), width: 1.2),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 3,
                  offset: Offset(0, 2))
            ]),
        child: Text(tag,
            style: TextStyle(
                fontSize: r * 0.72,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF3A2800))),
      ),
      Positioned(
          right: -r * 0.12, bottom: -r * 0.12, child: _flagDot('USD', r * 0.34)),
    ]),
  );
}

Widget _fxLogo(Inst i, double r) {
  final metal = _metalLogo(i, r);
  if (metal != null) return metal;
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

Widget _idxLogo(Inst i, double r) {
  final tag = _idxTag[i.sym] ?? 'IDX';
  final d = i.sym == '^BSESN' ? 'bseindia.com' : 'nseindia.com';
  return NetLogo(
    urls: _logoUrls(d),
    size: r * 2,
    pad: r * 0.14,
    bg: const Color(0xFFF2F4F8),
    minPx: 48,
    fallback: _badge(tag, const Color(0xFF1D4ED8), r),
    corner: Container(
      padding: EdgeInsets.symmetric(horizontal: r * 0.28, vertical: r * 0.08),
      decoration: BoxDecoration(
          color: const Color(0xFF1D4ED8),
          borderRadius: BorderRadius.circular(r),
          border: Border.all(color: const Color(0xFF0A0D16), width: 1.2)),
      child: Text(tag,
          style: TextStyle(
              fontSize: r * 0.4,
              fontWeight: FontWeight.w800,
              color: Colors.white)),
    ),
  );
}

Widget _inLogo(Inst i, double r) {
  if (i.group == 'Indices') return _idxLogo(i, r);
  final txt = (i.icon.isNotEmpty ? i.icon : i.title).toUpperCase();
  final two = txt.substring(0, min(2, txt.length));
  final p = _palette[
      i.sym.codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];
  final fb = _badge(two, p, r);
  final d = _domains[i.title];
  if (d == null) return fb;
  return NetLogo(
    urls: _logoUrls(d),
    size: r * 2,
    pad: r * 0.16,
    bg: const Color(0xFFF2F4F8),
    minPx: 48,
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
