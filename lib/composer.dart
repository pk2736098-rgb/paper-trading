import 'package:flutter/material.dart';
import 'common.dart';
import 'auth.dart';
import 'social.dart';
import 'cloud.dart';

class PostComposer extends StatefulWidget {
  const PostComposer({super.key});
  @override
  State<PostComposer> createState() => _PostComposerState();
}

class _PostComposerState extends State<PostComposer> {
  final ctl = TextEditingController();
  final symCtl = TextEditingController();
  String trend = '';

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

  bool _busy = false;

  Future<void> _send() async {
    final t = ctl.text.trim();
    if (t.isEmpty || _busy) return;
    if (!cloud.on) {
      _snack('Post karne ke liye online login zaruri hai');
      return;
    }
    final sym = symCtl.text.trim().toUpperCase();
    final tag =
        [if (sym.isNotEmpty) sym, if (trend.isNotEmpty) trend].join(' · ');
    setState(() => _busy = true);
    final e = await social.send(t, tag);
    if (!mounted) return;
    setState(() => _busy = false);
    if (e != null) {
      _snack(e);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      ctl.clear();
      symCtl.clear();
      trend = '';
    });
  }

  Widget _pill(String t, IconData icon, Color c) {
    final on = trend == t;
    return GestureDetector(
      onTap: () => setState(() => trend = on ? '' : t),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: on
                  ? [c.withAlpha(210), c.withAlpha(90)]
                  : const [Color(0xFF1E2538), Color(0xFF111626)]),
          border: Border.all(color: on ? c : const Color(0x33FFFFFF)),
          boxShadow: on
              ? [BoxShadow(color: c.withAlpha(90), blurRadius: 10)]
              : const [],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 17, color: on ? Colors.white : c),
          const SizedBox(width: 6),
          Text(t,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: on ? Colors.white : Colors.grey)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final can = ctl.text.trim().isNotEmpty;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      padding: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0xFF04060B),
        boxShadow: const [
          BoxShadow(
              color: Color(0x446D5BFF), blurRadius: 22, offset: Offset(0, 8)),
          BoxShadow(
              color: Color(0xCC000000), blurRadius: 14, offset: Offset(0, 10)),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2A3050), Color(0xFF0F1426)]),
          border: Border.all(color: const Color(0x55FFFFFF)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      colors: [Color(0xFF7C6BFF), Color(0xFF2B4FB8)])),
              child: const Icon(Icons.edit_note_rounded,
                  size: 20, color: Colors.white),
            ),
            const SizedBox(width: 10),
            const Expanded(
                child: Text('Apna trend share karo',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
                color: const Color(0xFF0B0F1C),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0x33FFFFFF))),
            child: TextField(
              controller: ctl,
              maxLines: 4,
              minLines: 3,
              maxLength: 280,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                  hintText: 'Market me kya chal raha hai?',
                  border: InputBorder.none,
                  counterText: ''),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  width: 112,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                      color: const Color(0xFF0B0F1C),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0x33FFFFFF))),
                  child: Row(children: [
                    const Text('#',
                        style: TextStyle(
                            color: Color(0xFFF5C84C),
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                    const SizedBox(width: 4),
                    Expanded(
                        child: TextField(
                      controller: symCtl,
                      textCapitalization: TextCapitalization.characters,
                      style: const TextStyle(fontSize: 14),
                      decoration: const InputDecoration(
                          hintText: 'SYMBOL',
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 12)),
                    )),
                  ]),
                ),
                _pill('Bullish', Icons.trending_up, green),
                _pill('Bearish', Icons.trending_down, red),
              ]),
          const SizedBox(height: 12),
          Row(children: [
            GestureDetector(
              onTap: _attach,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                    color: const Color(0xFF161C30),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x33FFFFFF))),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.attach_file, size: 16, color: Color(0xFF9DB4FF)),
                  SizedBox(width: 4),
                  Text('Meri position',
                      style:
                          TextStyle(fontSize: 12.5, color: Color(0xFF9DB4FF))),
                ]),
              ),
            ),
            const Spacer(),
            Text('${ctl.text.length}/280',
                style: const TextStyle(color: Colors.grey, fontSize: 11)),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: can ? _send : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                      colors: can
                          ? const [Color(0xFF7C6BFF), Color(0xFF2B4FB8)]
                          : const [Color(0xFF2A3050), Color(0xFF1B2036)]),
                  boxShadow: can
                      ? const [
                          BoxShadow(
                              color: Color(0x667C6BFF),
                              blurRadius: 12,
                              offset: Offset(0, 5))
                        ]
                      : const [],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.send_rounded,
                      size: 17, color: can ? Colors.white : Colors.grey),
                  const SizedBox(width: 6),
                  Text('Post',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: can ? Colors.white : Colors.grey)),
                ]),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
