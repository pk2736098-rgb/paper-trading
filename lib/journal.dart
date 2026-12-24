import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'common.dart';
import 'market_data.dart';
import 'trade_log.dart';
import 'watch.dart' show box;
import 'month_reports.dart';

const _gold = Color(0xFFF5C84C);
const _moods = ['😄', '🙂', '😐', '😟', '😡'];
const _tags = ['Idea', 'Win', 'Mistake', 'Lesson'];

const _mon = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec'
];

String _when(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  String t(int v) => v.toString().padLeft(2, '0');
  return '${d.day} ${_mon[d.month - 1]}, ${t(d.hour)}:${t(d.minute)}';
}

Color _tagColor(String t) {
  switch (t) {
    case 'Win':
      return green;
    case 'Mistake':
      return red;
    case 'Lesson':
      return const Color(0xFFC084FC);
    default:
      return const Color(0xFF4F9CFF);
  }
}

class JEntry {
  final int id, time;
  final String mood, tag, sym, text;
  const JEntry(this.id, this.time, this.mood, this.tag, this.sym, this.text);
  List<dynamic> toJson() => [id, time, mood, tag, sym, text];
  factory JEntry.fromJson(List<dynamic> j) => JEntry(
      (j[0] as num).toInt(),
      (j[1] as num).toInt(),
      j[2] as String,
      j[3] as String,
      j[4] as String,
      j[5] as String);
}

class JournalStore extends ChangeNotifier {
  final List<JEntry> items = [];
  bool loaded = false;

  Future<void> load() async {
    loaded = true;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('journal_v1');
    if (raw != null) {
      try {
        items
          ..clear()
          ..addAll([
            for (final e in (jsonDecode(raw) as List)) JEntry.fromJson(e as List)
          ]);
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'journal_v1', jsonEncode([for (final e in items) e.toJson()]));
  }

  void save(JEntry e) {
    final i = items.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      items[i] = e;
    } else {
      items.insert(0, e);
    }
    items.sort((a, b) => b.time.compareTo(a.time));
    _save();
    notifyListeners();
  }

  void remove(int id) {
    items.removeWhere((x) => x.id == id);
    _save();
    notifyListeners();
  }
}

final journal = JournalStore();

class JournalButton extends StatelessWidget {
  const JournalButton({super.key});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const JournalPage())),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                  colors: [Color(0xFF3A2C08), Color(0xFF1A1406)]),
              border: Border.all(color: const Color(0x88F5C84C))),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.menu_book_rounded, size: 16, color: _gold),
            SizedBox(width: 6),
            Text('Journal',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: _gold)),
          ]),
        ),
      );
}

class JournalPage extends StatefulWidget {
  const JournalPage({super.key});
  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  @override
  void initState() {
    super.initState();
    if (!journal.loaded) journal.load();
  }

  Widget _stat(String k, String v, [Color? c]) => Expanded(
          child: Column(children: [
        Text(k, style: const TextStyle(color: Color(0xFFAAB2C8), fontSize: 12)),
        const SizedBox(height: 3),
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(v,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800, color: c))),
      ]));

  Widget _stats() {
    final rs = tradeLog.recs;
    final net = rs.fold<double>(0, (a, r) => a + r.net);
    final wins = rs.where((r) => r.net > 0).length;
    final best = rs.isEmpty ? 0.0 : rs.map((r) => r.net).reduce(max);
    final worst = rs.isEmpty ? 0.0 : rs.map((r) => r.net).reduce(min);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A3350), Color(0xFF0E1322)]),
        border: Border.all(color: const Color(0x55F5C84C)),
        boxShadow: const [
          BoxShadow(
              color: Color(0xAA000000), blurRadius: 12, offset: Offset(0, 8)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Pichhle 5 din ka hisaab',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Row(children: [
          _stat('Trades', '${rs.length}'),
          _stat('Win rate',
              rs.isEmpty ? '-' : '${(wins / rs.length * 100).round()}%'),
          _stat('Net P&L', money(net), tone(net)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _stat('Best trade', money(best), tone(best)),
          _stat('Worst trade', money(worst), tone(worst)),
        ]),
      ]),
    );
  }

  Future<void> _edit([JEntry? old]) async {
    var mood = old?.mood ?? _moods[1];
    var tag = old?.tag ?? _tags[0];
    final sym = TextEditingController(text: old?.sym ?? '');
    final txt = TextEditingController(text: old?.text ?? '');
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151A24),
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 16 + MediaQuery.of(c).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(old == null ? 'Nayi entry' : 'Entry badlo',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, children: [
                    for (final m in _moods)
                      GestureDetector(
                        onTap: () => setS(() => mood = m),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: mood == m
                                  ? const Color(0x33F5C84C)
                                  : const Color(0xFF1A2032),
                              border: Border.all(
                                  color: mood == m
                                      ? _gold
                                      : Colors.transparent)),
                          child: Text(m, style: const TextStyle(fontSize: 24)),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, children: [
                    for (final t in _tags)
                      ChoiceChip(
                          label: Text(t),
                          selected: tag == t,
                          onSelected: (_) => setS(() => tag = t)),
                  ]),
                  TextField(
                      controller: sym,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                          labelText: 'Symbol (optional)')),
                  TextField(
                      controller: txt,
                      minLines: 4,
                      maxLines: 8,
                      decoration: const InputDecoration(
                          labelText: 'Kya hua, kya seekha?')),
                  if (tradeLog.recs.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text('Trade se jodo',
                        style: TextStyle(color: Colors.grey, fontSize: 12)),
                    SizedBox(
                      height: 44,
                      child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final r in tradeLog.recs.take(10))
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ActionChip(
                                  label: Text(
                                      '${quoteLabel(r.sym)} ${r.long ? 'L' : 'S'} ${r.net >= 0 ? '+' : ''}${r.net.toStringAsFixed(1)}'),
                                  onPressed: () {
                                    final line =
                                        '${quoteLabel(r.sym)} ${r.long ? 'LONG' : 'SHORT'} ${r.lev}x | in ${fmtPrice(r.sym, r.entry)} out ${fmtPrice(r.sym, r.exit)} | net ${r.net.toStringAsFixed(2)}';
                                    txt.text = txt.text.isEmpty
                                        ? line
                                        : '${txt.text}\n$line';
                                    sym.text = quoteLabel(r.sym);
                                    setS(() {});
                                  },
                                ),
                              ),
                          ]),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                        onPressed: () {
                          if (txt.text.trim().isEmpty) return;
                          Navigator.pop(c, true);
                        },
                        child: const Text('Save')),
                  ),
                ]),
          ),
        ),
      ),
    );
    if (saved == true) {
      final now = DateTime.now().millisecondsSinceEpoch;
      journal.save(JEntry(old?.id ?? now, old?.time ?? now, mood, tag,
          sym.text.trim().toUpperCase(), txt.text.trim()));
    }
  }

  Future<void> _delete(JEntry e) async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: const Text('Entry hatao?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Nahi')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Haan')),
              ],
            ));
    if (ok == true) journal.remove(e.id);
  }

  Widget _card(JEntry e) {
    final tc = _tagColor(e.tag);
    return box(
      pad: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () => _edit(e),
      onLongPress: () => _delete(e),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(e.mood, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: tc.withAlpha(40),
                borderRadius: BorderRadius.circular(8)),
            child: Text(e.tag,
                style: TextStyle(
                    color: tc, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          if (e.sym.isNotEmpty) ...[
            const SizedBox(width: 8),
            Flexible(
                child: Text(e.sym,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _gold,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700))),
          ],
          const Spacer(),
          Text(_when(e.time),
              style: const TextStyle(color: Colors.grey, fontSize: 11.5)),
        ]),
        const SizedBox(height: 10),
        Text(e.text, style: const TextStyle(fontSize: 14.5)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        appBar: AppBar(title: const Text('Journal')),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _edit(),
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('Nayi entry')),
        body: ListenableBuilder(
          listenable: Listenable.merge([journal, tradeLog]),
          builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
              children: [
                _stats(),
                const MonthlyReports(),
                if (journal.items.isEmpty)
                  const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Center(
                          child: Text(
                              'Abhi koi entry nahi. Neeche "Nayi entry" dabao.\nEntry ko dabao to badlo, der tak dabao to hatao.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey))))
                else
                  for (final e in journal.items) _card(e),
              ]),
        ),
      );
}
