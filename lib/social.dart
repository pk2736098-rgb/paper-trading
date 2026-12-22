import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';
import 'auth.dart';
import 'watch.dart' show box;
import 'composer.dart';

class Post {
  final String who, text, tag;
  final int time;
  final bool demo;
  int likes;
  Post(this.who, this.text, this.tag, this.time, this.demo, this.likes);
  List<dynamic> toJson() => [who, text, tag, time, likes];
  factory Post.fromJson(List<dynamic> j) => Post(
      j[0] as String,
      j[1] as String,
      j[2] as String,
      (j[3] as num).toInt(),
      false,
      (j[4] as num).toInt());
}

String _ago(int ms) {
  final d = DateTime.now().millisecondsSinceEpoch - ms;
  final m = d ~/ 60000;
  if (m < 1) return 'abhi';
  if (m < 60) return '$m min pehle';
  final h = m ~/ 60;
  if (h < 24) return '$h ghante pehle';
  return '${h ~/ 24} din pehle';
}

class SocialStore extends ChangeNotifier {
  final List<Post> mine = [];
  List<Post>? _demo;
  bool loaded = false;

  List<Post> get demo => _demo ??= _makeDemo();

  List<Post> _makeDemo() {
    final now = DateTime.now().millisecondsSinceEpoch;
    int ago(int min) => now - min * 60000;
    return [
      Post('Aarav', 'BTC 15m par 46k ke upar hold kare to long banta hai. SL 45.2k.',
          'BTC · Bullish', ago(18), true, 24),
      Post('Riya', 'Nifty aaj sideways hai, breakout ka wait kar rahi hu. Jaldi entry nahi.',
          'NIFTY · Neutral', ago(55), true, 11),
      Post('Kabir', 'EUR/USD par short try kiya, 1.0650 resistance se reject hua.',
          'EURUSD · Bearish', ago(140), true, 17),
      Post('Meera', 'Leverage kam rakho. 10x se zyada me ek galti sab saaf kar deti hai.',
          'Tip', ago(300), true, 52),
      Post('Dev', 'ETH me chhota long, target 1600. Stop-loss zaroor lagao.',
          'ETH · Bullish', ago(720), true, 9),
    ];
  }

  List<Post> get all {
    final out = [...mine, ...demo];
    out.sort((a, b) => b.time.compareTo(a.time));
    return out;
  }

  Future<void> load() async {
    loaded = true;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('social_posts_v1');
    if (raw != null) {
      try {
        mine
          ..clear()
          ..addAll([
            for (final e in (jsonDecode(raw) as List)) Post.fromJson(e as List)
          ]);
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'social_posts_v1', jsonEncode([for (final x in mine) x.toJson()]));
  }

  void post(String who, String text, String tag) {
    mine.insert(0, Post(who, text, tag, DateTime.now().millisecondsSinceEpoch,
        false, 0));
    if (mine.length > 50) mine.removeLast();
    _save();
    notifyListeners();
  }

  void like(Post p) {
    p.likes++;
    _save();
    notifyListeners();
  }
}

final social = SocialStore();

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});
  @override
  State<CommunityPage> createState() => _CommunityState();
}

class _CommunityState extends State<CommunityPage> {
  final ctl = TextEditingController();
  final symCtl = TextEditingController();
  String trend = '';

  @override
  void initState() {
    super.initState();
    if (!social.loaded) social.load();
  }

  @override
  void dispose() {
    ctl.dispose();
    symCtl.dispose();
    super.dispose();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  void _attach() {
    if (store.pos.isEmpty) {
      _snack('Koi open position nahi hai');
      return;
    }
    final s = store.pos.keys.first;
    final p = store.pos[s]!;
    final t =
        '${p.qty > 0 ? 'LONG' : 'SHORT'} ${name(s)} ${p.lev}x  P&L ${money(store.pnl(s))}';
    setState(() => ctl.text = ctl.text.isEmpty ? t : '${ctl.text}\n$t');
  }

  void _send() {
    final t = ctl.text.trim();
    if (t.isEmpty) return;
    final sym = symCtl.text.trim().toUpperCase();
    final tag = [if (sym.isNotEmpty) sym, if (trend.isNotEmpty) trend].join(' · ');
    social.post(auth.loggedIn ? auth.name : 'Guest', t, tag);
    FocusScope.of(context).unfocus();
    setState(() {
      ctl.clear();
      symCtl.clear();
      trend = '';
    });
  }

  Widget _trendChip(String t, String label) => ChoiceChip(
        label: Text(label),
        selected: trend == t,
        onSelected: (_) => setState(() => trend = trend == t ? '' : t),
      );

  Widget _composer() => Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF252E4A), Color(0xFF121726)]),
            border: Border.all(color: const Color(0x33FFFFFF))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(
            controller: ctl,
            maxLines: 3,
            minLines: 2,
            decoration: const InputDecoration(
                hintText: 'Apna trend ya message likho...',
                border: InputBorder.none),
          ),
          Row(children: [
            SizedBox(
                width: 90,
                child: TextField(
                    controller: symCtl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                        hintText: 'Symbol', isDense: true))),
            const SizedBox(width: 10),
            _trendChip('Bullish', 'Bullish'),
            const SizedBox(width: 6),
            _trendChip('Bearish', 'Bearish'),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            TextButton.icon(
                onPressed: _attach,
                icon: const Icon(Icons.attach_file, size: 18),
                label: const Text('Meri position')),
            const Spacer(),
            FilledButton(onPressed: _send, child: const Text('Post')),
          ]),
        ]),
      );

  Widget _card(Post p) {
    final bull = p.tag.contains('Bullish');
    final bear = p.tag.contains('Bearish');
    final tc = bull
        ? green
        : (bear ? red : const Color(0xFF4F9CFF));
    return box(
      pad: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
              radius: 18,
              backgroundColor:
                  p.demo ? const Color(0xFF3B5BDB) : const Color(0xFF2B4FB8),
              child: Text(p.who.isEmpty ? '?' : p.who.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold))),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(p.who,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                Text(_ago(p.time),
                    style: const TextStyle(color: Colors.grey, fontSize: 11.5)),
              ])),
          if (p.demo)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(8)),
              child: const Text('DEMO',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
            ),
        ]),
        const SizedBox(height: 10),
        Text(p.text, style: const TextStyle(fontSize: 14.5)),
        if (p.tag.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: tc.withAlpha(40),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(p.tag,
                  style: TextStyle(
                      color: tc, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => social.like(p),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.favorite_border, size: 18, color: Colors.grey),
            const SizedBox(width: 5),
            Text('${p.likes}', style: const TextStyle(color: Colors.grey)),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        appBar: AppBar(title: const Text('Community')),
        body: ListenableBuilder(
          listenable: social,
          builder: (context, _) {
            final posts = social.all;
            return Column(children: [
              const PostComposer(),
              Expanded(
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                            'Abhi sirf aapke phone ka data hai. DEMO wale namune ke liye hain. Asli users tab judenge jab server jodenge.',
                            style: TextStyle(color: Colors.grey, fontSize: 11.5)),
                      ),
                      for (final p in posts) _card(p),
                    ]),
              ),
            ]);
          },
        ),
      );
}

class _R {
  final String n;
  final double c;
  final bool me;
  const _R(this.n, this.c, this.me);
}

const _demoTop = <_R>[
  _R('Aarav Sharma', 48250, false),
  _R('Riya Verma', 41720, false),
  _R('Kabir Singh', 36480, false),
  _R('Meera Nair', 31900, false),
  _R('Dev Patel', 27650, false),
  _R('Ishaan Gupta', 24300, false),
  _R('Ananya Rao', 21850, false),
  _R('Rohan Mehta', 19400, false),
  _R('Sana Khan', 16720, false),
  _R('Vikram Joshi', 14150, false),
  _R('Pooja Iyer', 12300, false),
  _R('Arjun Das', 10900, false),
];

class RankPage extends StatelessWidget {
  const RankPage({super.key});

  Widget _pod(_R r, int rank, double h) {
    final col = rank == 1
        ? const Color(0xFFF5C84C)
        : (rank == 2 ? const Color(0xFFC0C7D6) : const Color(0xFFCD7F32));
    final rad = rank == 1 ? 30.0 : 24.0;
    return Expanded(
      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        Icon(Icons.emoji_events, color: col, size: rank == 1 ? 34 : 26),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [col, col.withAlpha(120)])),
          child: CircleAvatar(
              radius: rad,
              backgroundColor:
                  r.me ? const Color(0xFF2B4FB8) : const Color(0xFF1A2032),
              child: Text(r.n.substring(0, 1).toUpperCase(),
                  style: TextStyle(
                      fontSize: rad * 0.8, fontWeight: FontWeight.bold))),
        ),
        const SizedBox(height: 6),
        Text(r.me ? 'Aap (${r.n})' : r.n,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: r.me ? const Color(0xFFF5C84C) : Colors.white)),
        Text(money(r.c),
            style: const TextStyle(color: Color(0xFFF5C84C), fontSize: 12)),
        const SizedBox(height: 6),
        Container(
          height: h,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [col, col.withAlpha(60)])),
          child: Text('#$rank',
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF101216))),
        ),
      ]),
    );
  }

  Widget _row(_R r, int rank) => box(
        pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        margin: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          SizedBox(
              width: 34,
              child: Text('#$rank',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.grey))),
          CircleAvatar(
              radius: 16,
              backgroundColor:
                  r.me ? const Color(0xFF2B4FB8) : const Color(0xFF1A2032),
              child: Text(r.n.substring(0, 1).toUpperCase())),
          const SizedBox(width: 10),
          Expanded(
              child: Text(r.me ? 'Aap (${r.n})' : r.n,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: r.me ? const Color(0xFFF5C84C) : Colors.white))),
          Text(money(r.c),
              style: const TextStyle(
                  color: Color(0xFFF5C84C),
                  fontWeight: FontWeight.w700,
                  fontSize: 14)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        appBar: AppBar(title: const Text('Rank')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final rows = [
              ..._demoTop,
              _R(auth.loggedIn ? auth.name : 'You', store.total, true),
            ];
            rows.sort((a, b) => b.c.compareTo(a.c));
            final myIx = rows.indexWhere((r) => r.me);
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(children: [
                SizedBox(
                  height: 250,
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _pod(rows[1], 2, 70),
                        _pod(rows[0], 1, 100),
                        _pod(rows[2], 3, 50),
                      ]),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(children: [
                    for (var i = 3; i < min(10, rows.length); i++)
                      _row(rows[i], i + 1),
                    if (myIx >= 10) ...[
                      const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                          child: Text('Aapka rank',
                              style: TextStyle(color: Colors.grey))),
                      _row(rows[myIx], myIx + 1),
                    ],
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                          'Rank capital (total value) se banta hai. Baaki traders DEMO hain, asli users server judne par aayenge.',
                          style: TextStyle(color: Colors.grey, fontSize: 11.5)),
                    ),
                  ]),
                ),
              ]),
            );
          },
        ),
      );
}
