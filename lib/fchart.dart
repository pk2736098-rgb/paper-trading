import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'market_http.dart' as http;
import 'market_data.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';
import 'fcore.dart';
import 'fpaint.dart';
import 'trade_perp.dart';
import 'fdraw.dart';
import 'ftools.dart';

const _types = {
  'candle': 'Candles',
  'bars': 'Bars',
  'line': 'Line',
  'area': 'Area',
  'ha': 'Heikin Ashi',
};

const _hints = {
  'trend': 'Ungli se kheench kar trend line banao',
  'ray': 'Ungli se kheench kar ray banao (aage tak jati hai)',
  'arrow': 'Ungli se kheench kar arrow banao',
  'rect': 'Ungli se kheench kar rectangle banao',
  'ellipse': 'Ungli se kheench kar ellipse banao',
  'fib': 'Ungli se kheench kar Fib banao (upar se neeche ya neeche se upar)',
  'channel': 'Ungli se kheench kar channel banao',
  'longpos': 'Entry se target tak kheencho (SL apne aap aayega)',
  'shortpos': 'Entry se target tak kheencho (SL apne aap aayega)',
  'measure': 'Do point ke beech kheencho, bhaav aur candle nap jayengi',
  'brush': 'Ungli se haath se banao',
  'hl': 'Ungli se highlight karo',
  'hline': 'Jahan line chahiye wahan tap karo',
  'vline': 'Jahan khadi line chahiye wahan tap karo',
  'hray': 'Jahan se line chahiye wahan tap karo',
  'text': 'Jahan likhna hai wahan tap karo',
  'emoji': 'Jahan emoji chahiye wahan tap karo',
  'xabcd': 'X, A, B, C, D ke 5 point par ek ek tap karo',
  'abcd': 'A, B, C, D ke 4 point par ek ek tap karo',
  'elliott': '0 se 5 tak 6 point par ek ek tap karo',
  'path': 'Point par tap karte jao, khatam karne ke liye aakhri point par dubara tap karo',
  'extline': 'Ungli se kheench kar extended line banao (dono taraf jati hai)',
  'crossline': 'Jahan cross line chahiye wahan tap karo',
  'fibext': 'Ungli se kheench kar Fib extension banao',
  'fibchan': 'Ungli se kheench kar Fib channel banao',
  'circle': 'Centre se bahar kheench kar circle banao',
  'arrowmarker': 'Ungli se kheench kar arrow marker banao',
  'arrup': 'Jahan upar wala arrow chahiye wahan tap karo',
  'arrdn': 'Jahan neeche wala arrow chahiye wahan tap karo',
  'arrlf': 'Jahan left arrow chahiye wahan tap karo',
  'arrrt': 'Jahan right arrow chahiye wahan tap karo',
  'note': 'Jahan note chahiye wahan tap karo',
  'pnote': 'Jis bhaav par price note chahiye wahan tap karo',
  'pin': 'Jahan pin lagana hai wahan tap karo',
  'comment': 'Jahan comment chahiye wahan tap karo',
  'eraser': 'Jis drawing ko hatana hai uske upar tap karo',
};

class FullChartPage extends StatefulWidget {
  final String symbol;
  const FullChartPage(this.symbol, {super.key});
  @override
  State<FullChartPage> createState() => _FullChartState();
}

class _FullChartState extends State<FullChartPage> {
  late String sym;
  String tf = '15m';
  List<Candle> candles = [];
  double visible = 70, offset = 0, startVisible = 70;
  double vz = 1.0, vc = 0.0, _startVz = 1.0;
  String _zone = 'body';
  Offset _startPt = Offset.zero;
  String type = 'candle';
  bool vol = true, ma = false, ema = false, bb = false, rsi = false, macd = false;
  String tool = 'cursor';
  final Map<int, String> grpSel = {};
  final Set<String> favs = {};
  bool magnet = false, stay = false, lockD = false, hideD = false;
  Drawing? draft;
  List<Drawing> drawings = [];
  final List<Drawing> redo = [];
  Offset? cross;
  Drawing? sel;
  int _dh = -2;
  String _pd = '';
  bool landscape = true;
  Size _size = Size.zero;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    sym = widget.symbol;
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _loadDrawings();
    _loadFavs();
    _fetch(full: true);
    timer = Timer.periodic(const Duration(seconds: 3), (_) => _fetch());
  }

  @override
  void dispose() {
    timer?.cancel();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ---------- data ----------

  bool _fetching = false;
  bool _stale = false;

  Future<void> _fetch({bool full = false}) async {
    if (_fetching && !full) return;
    _fetching = true;
    try {
      await _fetchInner(full: full);
    } finally {
      _fetching = false;
    }
  }

  Future<void> _fetchInner({bool full = false}) async {
    final s = sym, t = tf;
    if (candles.isEmpty && isYahoo(s)) {
      final d = await yahooDisk(s, t);
      if (d.isNotEmpty && mounted && s == sym && t == tf && candles.isEmpty) {
        setState(() {
          candles = [
            for (final k in d)
              Candle((k[0] as num).toDouble(), double.parse('${k[1]}'),
                  double.parse('${k[2]}'), double.parse('${k[3]}'),
                  double.parse('${k[4]}'), double.parse('${k[5]}'))
          ];
        });
        _stale = true;
      }
    }
    final lim = (full || candles.isEmpty || _stale) ? 500 : 3;
    try {
      final r = await http.get(Uri.https(host, '/api/v3/klines',
          {'symbol': s, 'interval': t, 'limit': '$lim'}));
      if (r.statusCode != 200 || !mounted || s != sym || t != tf) return;
      final fresh = [
        for (final k in jsonDecode(r.body))
          Candle(
              (k[0] as num).toDouble(),
              double.parse(k[1]),
              double.parse(k[2]),
              double.parse(k[3]),
              double.parse(k[4]),
              double.parse(k[5]))
      ];
      _stale = false;
      setState(() {
        if (lim > 10) {
          candles = fresh;
        } else {
          for (final c in fresh) {
            var j = candles.length - 1;
            while (j >= 0 && candles[j].t > c.t) {
              j--;
            }
            if (j >= 0 && candles[j].t == c.t) {
              candles[j] = c;
            } else if (j == candles.length - 1) {
              final ms = _ivMs(t);
              final l = candles[j];
              if (c.t - l.t < ms * 0.9) {
                // adhura live row: usi candle me jodo, nayi candle mat banao
                candles[j] = Candle(l.t, l.o, max(l.h, c.h), min(l.l, c.l),
                    c.c, max(l.v, c.v));
              } else {
                candles.add(c);
              }
            }
          }
          _liveTick();
        }
      });
    } catch (_) {}
  }

  double _ivMs(String t) {
    switch (t) {
      case '1m':
        return 60000;
      case '5m':
        return 300000;
      case '15m':
        return 900000;
      case '1h':
        return 3600000;
      case '4h':
        return 14400000;
      default:
        return 86400000;
    }
  }

  // Candle aur bhav ki line ek hi source se chalein: current candle ka close
  // hamesha live bhav ke barabar. (Forex / gold me Yahoo candle nahi deta tab bhi chalti hai.) Bhav badla ho tabhi nayi candle banti hai.
  void _liveTick() {
    if (candles.isEmpty) return;
    if (isYahoo(sym)) {
      if (tf != '1m' && tf != '5m' && tf != '15m') return;
      if (sym.startsWith('^') || sym.contains('.')) return;
    }
    final p = store.price[sym];
    if (p == null || p <= 0) return;
    final ms = _ivMs(tf);
    final now = DateTime.now().millisecondsSinceEpoch.toDouble();
    final bucket = (now / ms).floorToDouble() * ms;
    final l = candles.last;
    if (l.t >= bucket) {
      candles[candles.length - 1] =
          Candle(l.t, l.o, max(l.h, p), min(l.l, p), p, l.v);
    } else if (p != l.c && bucket - l.t < ms * 3) {
      candles.add(Candle(bucket, l.c, max(l.c, p), min(l.c, p), p, 0));
    }
  }

  Future<void> _loadDrawings() async {
    final s = sym;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('drawings_v1');
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final l = m[s];
      if (l is List && mounted && s == sym) {
        setState(() =>
            drawings = [for (final e in l) Drawing.fromJson(e as List)]);
      }
    } catch (_) {}
  }

  Future<void> _saveDrawings() async {
    final s = sym;
    final list = [
      for (final d in drawings)
        if (d.kind != 'measure') d.toJson()
    ];
    final p = await SharedPreferences.getInstance();
    Map<String, dynamic> m = {};
    final raw = p.getString('drawings_v1');
    if (raw != null) {
      try {
        m = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {}
    }
    m[s] = list;
    await p.setString('drawings_v1', jsonEncode(m));
  }

  void _setSym(String s) {
    _saveDrawings();
    setState(() {
      sym = s;
      candles = [];
      drawings = [];
      redo.clear();
      draft = null;
      cross = null;
      offset = 0;
      vz = 1.0;
      vc = 0.0;
    });
    _loadDrawings();
    _fetch(full: true);
  }

  List<Candle> get _shown => type == 'ha' ? heikin(candles) : candles;
  int get _subs => (rsi ? 1 : 0) + (macd ? 1 : 0);
  Geo _geo() => Geo(_size, _shown, visible, offset, _subs,
      vz: vz,
      vc: vc,
      anchor: store.price[sym] ?? (candles.isNotEmpty ? candles.last.c : null));

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  // ---------- gestures ----------

  Future<void> _loadFavs() async {
    final p = await SharedPreferences.getInstance();
    final l = p.getStringList('fav_tools_v1');
    if (l != null && mounted) setState(() => favs.addAll(l));
  }

  Future<void> _toggleFav(String id) async {
    setState(() {
      if (!favs.remove(id)) favs.add(id);
    });
    final p = await SharedPreferences.getInstance();
    await p.setStringList('fav_tools_v1', favs.toList());
  }

  void _pick(String id) {
    if (lockD && id != 'cursor') {
      _snack('Drawings lock hain, pehle lock kholo');
      return;
    }
    setState(() {
      tool = id;
      draft = null;
      sel = null;
      if (id == 'cursor' || id == 'brush' || id == 'hl' || id == 'eraser') {
        cross = null;
      } else {
        cross ??= Offset(_size.width * 0.5, max(40.0, (_size.height - Geo.timeH) * 0.4));
      }
      for (var i = 0; i < toolGroups.length; i++) {
        if (toolGroups[i].any((t) => t.id == id)) grpSel[i] = id;
      }
    });
  }

  void _zoomIn() => setState(() => visible =
      cl(visible * 0.7, 12.0, max(15.0, candles.length.toDouble())));

  void _trashMenu() {
    showDialog<void>(
      context: context,
      builder: (dc) => SimpleDialog(title: const Text('Hatao'), children: [
        SimpleDialogOption(
            onPressed: () {
              Navigator.pop(dc);
              _undo();
            },
            child: const Text('Undo (pichli drawing)')),
        SimpleDialogOption(
            onPressed: () {
              Navigator.pop(dc);
              _redo();
            },
            child: const Text('Redo')),
        SimpleDialogOption(
            onPressed: () {
              Navigator.pop(dc);
              _clearAll();
            },
            child: const Text('Saare drawings')),
        SimpleDialogOption(
            onPressed: () {
              Navigator.pop(dc);
              setState(() {
                ma = false;
                ema = false;
                bb = false;
                rsi = false;
                macd = false;
              });
            },
            child: const Text('Saare indicators (Volume chhodkar)')),
      ]),
    );
  }

  static const _palette = [
    0xFFFFFFFF, 0xFF9598A1, 0xFFF7525F, 0xFFFF9800, 0xFFFFEB3B, 0xFF4CAF50,
    0xFF26A69A, 0xFF00BCD4, 0xFF2962FF, 0xFF7E57C2, 0xFFE91E63, 0xFF8D6E63,
  ];
  static const _widths = [1.0, 2.0, 3.0, 4.0, 6.0];

  Widget _selBtn(Widget c, VoidCallback f) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: f,
        child: Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            child: c),
      );

  Widget _selBar(Drawing d) {
    final col = Color(d.color != 0 ? d.color : 0xFF2F8BFF);
    final wpx = d.width > 0 ? d.width : 2.0;
    return Container(
      height: 44,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF23262E), Color(0xFF1A1D24)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x2EFFFFFF)),
        boxShadow: const [
          BoxShadow(color: Color(0xB3000000), blurRadius: 14, offset: Offset(0, 4))
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 6),
        const Icon(Icons.drag_indicator, size: 18, color: Color(0xFF6B7080)),
        _selBtn(
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                  color: col,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white70, width: 1.5)),
            ),
            () => _pickColor(d)),
        _selBtn(
            Text('${wpx.toStringAsFixed(0)}px',
                style: const TextStyle(
                    color: Color(0xFFE6E8ED),
                    fontSize: 14,
                    fontWeight: FontWeight.w600)), () {
          final i = _widths.indexOf(wpx);
          setState(() => d.width = _widths[(i + 1) % _widths.length]);
          _saveDrawings();
        }),
        _selBtn(const Icon(Icons.copy_rounded, size: 20, color: Color(0xFFD1D4DC)),
            () {
          final g = _geo();
          final c = Drawing(d.kind, d.t1, d.p1, d.t2, d.p2,
              d.pts == null ? null : List<double>.from(d.pts!));
          c.color = d.color;
          c.width = d.width;
          shiftDrawing(g, c, const Offset(22, 22));
          setState(() {
            drawings.add(c);
            sel = c;
          });
          _saveDrawings();
        }),
        _selBtn(
            const Icon(Icons.delete_outline_rounded,
                size: 22, color: Color(0xFFF7525F)), () {
          setState(() {
            drawings.remove(d);
            sel = null;
          });
          _saveDrawings();
        }),
        _selBtn(const Icon(Icons.close_rounded, size: 20, color: Color(0xFF9AA0AE)),
            () => setState(() => sel = null)),
      ]),
    );
  }

  void _pickColor(Drawing d) {
    showDialog<void>(
      context: context,
      builder: (dc) => AlertDialog(
        backgroundColor: const Color(0xFF1C1F27),
        title: const Text('Rang chuno', style: TextStyle(fontSize: 16)),
        content: Wrap(spacing: 12, runSpacing: 12, children: [
          for (final c in _palette)
            GestureDetector(
              onTap: () {
                Navigator.pop(dc);
                setState(() => d.color = c);
                _saveDrawings();
              },
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    color: Color(c),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: d.color == c ? Colors.orange : Colors.white24,
                        width: d.color == c ? 3 : 1)),
              ),
            ),
          GestureDetector(
            onTap: () {
              Navigator.pop(dc);
              setState(() => d.color = 0);
              _saveDrawings();
            },
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(color: Colors.white24)),
              child: const Text('Default'),
            ),
          ),
        ]),
      ),
    );
  }

  bool get _free => tool == 'brush' || tool == 'hl';
  bool get _twoTap => isDragTool(tool) && !_free;
  String? get _hint => _twoTap
      ? 'Cross line ko ungli se hilao. Tap karke pehla point lagao, phir doosre point par dubara tap karo'
      : _hints[tool];

  Future<String?> _askText() {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dc) => AlertDialog(
        title: const Text('Text likho'),
        content: TextField(
            controller: c,
            autofocus: true,
            maxLength: 40,
            decoration:
                const InputDecoration(hintText: 'Chart par kya likhna hai')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dc), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(dc, c.text),
              child: const Text('Add')),
        ],
      ),
    );
  }

  Future<String?> _askEmoji() {
    const list = [
      '🔥', '🚀', '📈', '📉', '💰', '⚠️', '✅', '❌',
      '🎯', '⭐', '👍', '👎', '🐂', '🐻', '💎', '🛑'
    ];
    return showDialog<String>(
      context: context,
      builder: (dc) => SimpleDialog(
        title: const Text('Emoji chuno'),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(spacing: 10, runSpacing: 10, children: [
              for (final e in list)
                GestureDetector(
                    onTap: () => Navigator.pop(dc, e),
                    child: Text(e, style: const TextStyle(fontSize: 30))),
            ]),
          ),
        ],
      ),
    );
  }

  // magnet: candle ke open/high/low/close par chipak jao
  double _snap(double p, double idxF) {
    if (!magnet) return p;
    final i = idxF.round();
    final sh = _shown;
    if (i < 0 || i >= sh.length) return p;
    final g = _geo();
    final c = sh[i];
    var best = p;
    var bd = 1e18;
    for (final v in [c.o, c.h, c.l, c.c]) {
      final dd = (g.yOf(v) - g.yOf(p)).abs();
      if (dd < bd) {
        bd = dd;
        best = v;
      }
    }
    return bd < 28 ? best : p;
  }

  void _beginDraw(Offset pos) {
    if (candles.isEmpty || _size.width < 120 || lockD) return;
    final g = _geo();
    if (pos.dx > g.w || pos.dy > g.mainH) return;
    final ix = g.idxOf(pos.dx);
    final t = g.timeOfIdx(ix);
    final p = _snap(g.pOf(pos.dy), ix);
    final dr = Drawing(tool, t, p);
    if (tool == 'brush' || tool == 'hl') dr.pts = [t, p];
    setState(() {
      drawings.removeWhere((x) => x.kind == 'measure');
      draft = dr;
    });
  }

  void _updateDraw(Offset pos) {
    final d = draft;
    if (d == null) return;
    final g = _geo();
    final x = min(max(pos.dx, 0.0), g.w), y = min(max(pos.dy, 0.0), g.mainH);
    final ix = g.idxOf(x);
    final free = d.kind == 'brush' || d.kind == 'hl';
    setState(() {
      d.t2 = g.timeOfIdx(ix);
      d.p2 = free ? g.pOf(y) : _snap(g.pOf(y), ix);
      final pp = d.pts;
      if (pp != null) {
        pp.add(d.t2);
        pp.add(d.p2);
      }
    });
  }

  void _endDraw() {
    final d = draft;
    if (d == null) return;
    final pp = d.pts;
    final moved = pp != null
        ? pp.length > 4
        : ((d.t1 - d.t2).abs() > 0 || (d.p1 - d.p2).abs() > 0);
    if (moved && (d.kind == 'channel' || d.kind == 'fibchan')) {
      final g = _geo();
      d.pts = [(g.hi - g.lo) * 0.12];
    }
    setState(() {
      if (moved) {
        drawings.add(d);
        sel = d;
        redo.clear();
      }
      draft = null;
      if (!stay) {
        tool = 'cursor';
        cross = null;
      }
    });
    if (moved) _saveDrawings();
  }

  Future<void> _tapTool(Offset pos) async {
    if (candles.isEmpty || _size.width < 120 || lockD) return;
    final g = _geo();
    if (pos.dx > g.w || pos.dy > g.mainH) return;
    final ix = g.idxOf(pos.dx);
    final t = g.timeOfIdx(ix);
    final p = _snap(g.pOf(pos.dy), ix);
    if (tool == 'eraser') {
      var bi = -1;
      var bd = 26.0;
      for (var i = 0; i < drawings.length; i++) {
        final dd = hitDist(g, drawings[i], pos, g.w, g.mainH);
        if (dd < bd) {
          bd = dd;
          bi = i;
        }
      }
      if (bi >= 0) {
        setState(() => drawings.removeAt(bi));
        _saveDrawings();
      }
      return;
    }
    final mp = multiPoints(tool);
    if (mp != 0) {
      final d = draft ?? Drawing(tool, t, p, t, p, <double>[]);
      var done = false;
      if (mp < 0 && d.pts!.length >= 4) {
        final lt = d.pts![d.pts!.length - 2], lp = d.pts![d.pts!.length - 1];
        final lo = Offset(g.xOf(g.idxOfTime(lt)), g.yOf(lp));
        if ((lo - pos).distance < 26) done = true;
      }
      if (!done) {
        d.pts!.addAll([t, p]);
        d.t2 = t;
        d.p2 = p;
        if (mp > 0 && d.pts!.length >= mp * 2) done = true;
      }
      if (done) {
        setState(() {
          drawings.add(d);
          sel = d;
          redo.clear();
          draft = null;
          if (!stay) {
        tool = 'cursor';
        cross = null;
      }
        });
        _saveDrawings();
      } else {
        setState(() => draft = d);
      }
      return;
    }
    var kind = tool;
    if (tool == 'text') {
      final s = await _askText();
      if (s == null || s.trim().isEmpty) return;
      kind = 'text:${s.trim()}';
    } else if (tool == 'note') {
      final s = await _askText();
      if (s == null || s.trim().isEmpty) return;
      kind = 'note:${s.trim()}';
    } else if (tool == 'comment') {
      final s = await _askText();
      if (s == null || s.trim().isEmpty) return;
      kind = 'cmt:${s.trim()}';
    } else if (tool == 'pin') {
      final s = await _askText();
      kind = 'pin:${(s ?? '').trim()}';
    } else if (tool == 'emoji') {
      final s = await _askEmoji();
      if (s == null) return;
      kind = 'emoji:$s';
    }
    if (!mounted) return;
    setState(() {
      final nd = Drawing(kind, t, p);
      drawings.add(nd);
      sel = nd;
      redo.clear();
      if (!stay) {
        tool = 'cursor';
        cross = null;
      }
    });
    _saveDrawings();
  }

  void _onScaleStart(ScaleStartDetails d) {
    startVisible = visible;
    _startVz = vz;
    _startPt = d.localFocalPoint;
    _zone = 'body';
    if (d.pointerCount == 1 && _size.width > 120) {
      if (d.localFocalPoint.dx > _size.width - Geo.axisW - 18) {
        _zone = 'price';
      } else if (d.localFocalPoint.dy > _size.height - Geo.timeH - 14) {
        _zone = 'time';
      }
    }
    _dh = -2;
    final sd0 = sel;
    if (tool == 'cursor' && _zone == 'body' && d.pointerCount == 1 &&
        sd0 != null && drawings.contains(sd0) && !lockD && !hideD &&
        _size.width > 120) {
      final g0 = _geo();
      final an = anchorsPx(g0, sd0, g0.w);
      var bi = -1;
      var bd = 32.0;
      for (var i = 0; i < an.length; i++) {
        final dd = (an[i] - d.localFocalPoint).distance;
        if (dd < bd) {
          bd = dd;
          bi = i;
        }
      }
      if (bi >= 0) {
        _dh = bi;
      } else if (hitDist(g0, sd0, d.localFocalPoint, g0.w, g0.mainH) < 26) {
        _dh = -1;
      }
    }
    _pd = '';
    final ps0 = store.pos[sym];
    if (ps0 != null && _dh == -2 && tool == 'cursor' && _zone == 'body' &&
        d.pointerCount == 1 && _size.width > 120) {
      final gp = _geo();
      var bestD = 26.0;
      for (final isTp in [true, false]) {
        final v = isTp ? ps0.tp : ps0.sl;
        final y = v != null ? gp.yOf(v) : posChipY(gp, ps0, isTp, gp.mainH);
        final dd = (d.localFocalPoint.dy - y).abs();
        final br = posBoxRect(gp.w, y, null, v != null ? posTpslText(ps0, v) : (isTp ? 'TP' : 'SL'))
            .inflate(10);
        if (dd < bestD && br.contains(d.localFocalPoint)) {
          bestD = dd;
          _pd = isTp ? 'tp' : 'sl';
        }
      }
    }
    if (_zone == 'body' && _free && d.pointerCount == 1) {
      _beginDraw(d.localFocalPoint);
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (draft != null && _free) {
      _updateDraw(d.localFocalPoint);
      return;
    }
    if (_pd != '' && d.pointerCount < 2) {
      final psd = store.pos[sym];
      if (psd != null) {
        final gp = _geo();
        final pr = gp.pOf(min(max(d.localFocalPoint.dy, 0.0), gp.mainH));
        final lg = psd.qty > 0;
        setState(() {
          if (_pd == 'tp') {
            psd.tp = lg ? max(pr, psd.entry * 1.0001) : min(pr, psd.entry * 0.9999);
          } else {
            psd.sl = lg ? min(pr, psd.entry * 0.9999) : max(pr, psd.entry * 1.0001);
          }
        });
      }
      return;
    }
    if (_dh != -2 && sel != null && d.pointerCount < 2) {
      final gm = _geo();
      setState(() {
        if (_dh == -1) {
          shiftDrawing(gm, sel!, d.focalPointDelta);
        } else {
          moveAnchor(gm, sel!, _dh, d.localFocalPoint);
        }
      });
      return;
    }
    if (_size.width < 120 || candles.isEmpty) return;
    if (_zone == 'price') {
      final dy = d.localFocalPoint.dy - _startPt.dy;
      setState(() => vz = cl(_startVz * exp(-dy / 450), 0.2, 12.0));
      return;
    }
    if (_zone == 'time') {
      final dx = d.localFocalPoint.dx - _startPt.dx;
      setState(() => visible = cl(startVisible * exp(dx / 350), 12.0,
          max(15.0, candles.length.toDouble())));
      return;
    }
    if (cross != null && d.pointerCount < 2 && !_free) {
      final gc = _geo();
      final c0 = cross!;
      final nc = Offset(min(max(c0.dx + d.focalPointDelta.dx, 0.0), gc.w),
          min(max(c0.dy + d.focalPointDelta.dy, 0.0), gc.mainH));
      setState(() => cross = nc);
      if (draft != null && _twoTap) _updateDraw(nc);
      return;
    }
    if (tool != 'cursor' && d.pointerCount < 2) return;
    final g = _geo();
    setState(() {
      if (vz != 1.0 || vc != 0.0) {
        vc += d.focalPointDelta.dy / g.mainH / vz;
      }
      final maxVisible = max(15.0, candles.length.toDouble());
      if (d.scale != 1.0) {
        visible = cl(startVisible / d.scale, 15.0, maxVisible);
      }
      final step = g.w / visible;
      offset = cl(offset + d.focalPointDelta.dx / step, -visible * 0.4,
          max(0.0, candles.length - visible));
    });
  }

  void _onScaleEnd(ScaleEndDetails d) {
    if (_pd != '') {
      _pd = '';
      store.save();
    }
    if (_dh != -2) {
      _dh = -2;
      _saveDrawings();
    }
    if (draft != null && _free) _endDraw();
  }

  void _onTapUp(TapUpDetails d) {
    if (_size.width > 120 && d.localPosition.dx > _size.width - Geo.axisW) {
      setState(() {
        vz = 1.0;
        vc = 0.0;
      });
      return;
    }
    final psT = store.pos[sym];
    if (psT != null && tool == 'cursor' && _size.width > 120) {
      final gt = _geo();
      final lastPx = store.price[sym] ?? (candles.isNotEmpty ? candles.last.c : psT.entry);
      if (entryXRect(psT, gt.w, lastPx, gt.yOf(psT.entry))
          .inflate(8)
          .contains(d.localPosition)) {
        _snack(store.closePosition(sym));
        return;
      }
      for (final isTp in [true, false]) {
        final v = isTp ? psT.tp : psT.sl;
        if (v == null) continue;
        if ((d.localPosition - Offset(20, gt.yOf(v))).distance < 24) {
          setState(() {
            if (isTp) {
              psT.tp = null;
            } else {
              psT.sl = null;
            }
          });
          store.save();
          return;
        }
      }
    }
    if (_twoTap) {
      final c = cross ?? d.localPosition;
      if (draft == null) {
        _beginDraw(c);
      } else {
        _updateDraw(c);
        _endDraw();
      }
    } else if (isTapTool(tool)) {
      _tapTool(tool == 'eraser' ? d.localPosition : (cross ?? d.localPosition));
    } else if (tool == 'cursor') {
      final g = _geo();
      Drawing? best;
      var bd = 24.0;
      if (!hideD && _size.width > 120) {
        for (final dd in drawings) {
          final x = hitDist(g, dd, d.localPosition, g.w, g.mainH);
          if (x <= bd) {
            bd = x;
            best = dd;
          }
        }
      }
      setState(() {
        sel = best;
        cross = null;
      });
    } else if (cross != null) {
      setState(() => cross = null);
    }
  }

  void _undo() {
    if (drawings.isEmpty) return;
    setState(() => redo.add(drawings.removeLast()));
    _saveDrawings();
  }

  void _redo() {
    if (redo.isEmpty) return;
    setState(() => drawings.add(redo.removeLast()));
    _saveDrawings();
  }

  void _clearAll() {
    setState(() {
      drawings.clear();
      redo.clear();
    });
    _saveDrawings();
  }

  void _rotate() {
    landscape = !landscape;
    SystemChrome.setPreferredOrientations(landscape
        ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
        : [DeviceOrientation.portraitUp]);
    setState(() {});
  }

  // ---------- ui pieces ----------

  Widget _tfChip(String t) => GestureDetector(
        onTap: () {
          setState(() {
            tf = t;
            offset = 0;
            visible = 70;
            candles = [];
            cross = null;
          });
          _fetch(full: true);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
              color: t == tf ? const Color(0xFF2F8BFF) : Colors.transparent,
              borderRadius: BorderRadius.circular(8)),
          child: Text(t,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: t == tf ? Colors.white : const Color(0xFFB8C0D4))),
        ),
      );

  Widget _tradeBtn(String label, bool long, Color c) => Padding(
        padding: const EdgeInsets.only(left: 6),
        child: FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: c,
                minimumSize: const Size(64, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12)),
            onPressed: () => showTradeSheet(context, sym, long),
            child: Text(label)),
      );

  Widget _topBar(double price, double chg) => Container(
        height: 50,
        color: const Color(0xFF12151C),
        child: Row(children: [
          const SizedBox(width: 4),
          SizedBox(
            width: 58,
            child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context)),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                PopupMenuButton<String>(
                  onSelected: _setSym,
                  itemBuilder: (c) => [
                    for (final s in coins)
                      PopupMenuItem(value: s, child: Text(s)),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(quoteLabel(sym),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            const Icon(Icons.arrow_drop_down),
                          ]),
                          Text.rich(TextSpan(children: [
                            TextSpan(
                                text: priceText(price),
                                style: TextStyle(
                                    color: tone(chg),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13)),
                            TextSpan(
                                text:
                                    ' ${chg >= 0 ? '+' : ''}${chg.toStringAsFixed(2)}%',
                                style:
                                    TextStyle(color: tone(chg), fontSize: 11)),
                          ])),
                        ]),
                  ),
                ),
                const SizedBox(width: 10),
            for (final t in frames) _tfChip(t),
            PopupMenuButton<String>(
              icon: const Icon(Icons.bar_chart),
              onSelected: (v) => setState(() => type = v),
              itemBuilder: (c) => [
                for (final e in _types.entries)
                  PopupMenuItem(value: e.key, child: Text(e.value)),
              ],
            ),
            IconButton(
                icon: const Icon(Icons.functions), onPressed: _indicatorSheet),
            IconButton(
                icon: const Icon(Icons.screen_rotation), onPressed: _rotate),
              ]),
            ),
          ),
          const SizedBox(width: 6),
          _tradeBtn('Short', false, red),
          _tradeBtn('Long', true, green),
          const SizedBox(width: 10),
        ]),
      );

  Widget _tools() => ToolRail(
        tool: tool,
        sel: grpSel,
        favs: favs,
        magnet: magnet,
        stay: stay,
        lock: lockD,
        hide: hideD,
        maxH: max(120.0, _size.height - Geo.timeH - 10),
        onTool: _pick,
        onFav: _toggleFav,
        onZoom: _zoomIn,
        onMagnet: () => setState(() => magnet = !magnet),
        onStay: () => setState(() => stay = !stay),
        onLock: () => setState(() => lockD = !lockD),
        onHide: () => setState(() => hideD = !hideD),
        onTrash: _trashMenu,
        onFavs: () => showFavDialog(context, favs, tool, _pick),
        onLayers: () => showLayersDialog(context, drawings, (i) {
          setState(() => drawings.removeAt(i));
          _saveDrawings();
        }),
      );


  void _indicatorSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151A24),
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(builder: (c, setS) {
        Widget sw(String t, bool v, ValueChanged<bool> f) => SwitchListTile(
            dense: true,
            title: Text(t),
            value: v,
            onChanged: (x) {
              setState(() => f(x));
              setS(() {});
            });
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(c).size.height * 0.85),
            child: ListView(shrinkWrap: true, children: [
              sw('Volume', vol, (x) => vol = x),
              sw('MA (20)', ma, (x) => ma = x),
              sw('EMA (50)', ema, (x) => ema = x),
              sw('Bollinger Bands (20, 2)', bb, (x) => bb = x),
              sw('RSI (14)', rsi, (x) => rsi = x),
              sw('MACD (12, 26, 9)', macd, (x) => macd = x),
            ]),
          ),
        );
      }),
    );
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
          title: Text('${long ? 'BUY / LONG' : 'SELL / SHORT'}  ${name(sym)}'),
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
                      decoration:
                          const InputDecoration(labelText: 'Quantity (coin)')),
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
              style: FilledButton.styleFrom(
                  backgroundColor: long ? green : red),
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

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF050507),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              _liveTick();
              final live = store.price[sym] ??
                  (candles.isNotEmpty ? candles.last.c : 0.0);
              final chg = store.change[sym] ?? 0.0;
              final pos = store.pos[sym];
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _topBar(live, chg),
                Expanded(
                  child: Stack(children: [
                    if (candles.isEmpty)
                      const Center(
                          child: CircularProgressIndicator(strokeWidth: 2)),
                    Positioned.fill(
                      child: LayoutBuilder(builder: (context, cons) {
                        _size = Size(cons.maxWidth, cons.maxHeight);
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onScaleStart: _onScaleStart,
                          onScaleUpdate: _onScaleUpdate,
                          onScaleEnd: _onScaleEnd,
                          onTapUp: _onTapUp,
                          onLongPressStart: (d) =>
                              setState(() => cross = d.localPosition),
                          onLongPressMoveUpdate: (d) =>
                              setState(() => cross = d.localPosition),
                          child: CustomPaint(
                            size: _size,
                            painter: FChartPainter(
                              data: _shown,
                              type: type,
                              symbol: name(sym),
                              visible: visible,
                              offset: offset,
                              last: live,
                              vol: vol,
                              ma: ma,
                              ema: ema,
                              bb: bb,
                              rsi: rsi,
                              macd: macd,
                              drawings: hideD ? const <Drawing>[] : drawings,
                              draft: draft,
                              selected: (sel != null && drawings.contains(sel) && !hideD) ? sel : null,
                              cross: cross,
                              position: pos,
                              vz: vz,
                              vc: vc,
                              orders: [
                                for (final o in store.orders)
                                  if (o.sym == sym) o
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                    if (sel != null && drawings.contains(sel) && !hideD && !lockD)
                      Positioned(
                        top: 44,
                        left: 70,
                        right: 70,
                        child: Center(child: _selBar(sel!)),
                      ),
                    Positioned(
                      left: 4,
                      top: 4,
                      child: ConstrainedBox(
                          constraints: BoxConstraints(
                              maxHeight:
                                  max(120.0, _size.height - Geo.timeH - 10)),
                          child: _tools()),
                    ),
                    if (_hint != null)
                      Positioned(
                        bottom: 34,
                        left: 0,
                        right: 62,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                                color: const Color(0xE62F8BFF),
                                borderRadius: BorderRadius.circular(10)),
                            child: Text(_hint!,
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ),
                  ]),
                ),
              ]);
            },
          ),
        ),
      );
}
