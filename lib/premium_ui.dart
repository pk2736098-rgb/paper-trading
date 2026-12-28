import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bonus.dart';
import 'common.dart';
import 'keep_colors.dart';

const _gold1 = Color(0xFFFFE08A);
const _gold2 = Color(0xFFE0A526);
const _gold3 = Color(0xFF9A6A0C);

class Premium extends ChangeNotifier {
  bool isPremium = false;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    isPremium = p.getBool('premium_v1') ?? false;
    notifyListeners();
  }
}

final premium = Premium();

// ---------- Home: Remove Ads ----------

class RemoveAdsButton extends StatelessWidget {
  const RemoveAdsButton({super.key});

  @override
  Widget build(BuildContext context) => KeepColors(
        child: GestureDetector(
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const PremiumPage())),
          child: Container(
            width: 172,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_gold1, _gold2, _gold3],
                  stops: [0, 0.55, 1]),
              border: Border.all(color: const Color(0xCCFFF3C4), width: 1.2),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x80E0A526),
                    blurRadius: 16,
                    offset: Offset(0, 5)),
                BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 6,
                    offset: Offset(0, 3)),
              ],
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
              Icon(Icons.workspace_premium_rounded,
                  color: Color(0xFF3A2600), size: 22),
              SizedBox(width: 6),
              Text('Remove Ads',
                  style: TextStyle(
                      color: Color(0xFF3A2600),
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
      );
}

class PremiumPage extends StatelessWidget {
  const PremiumPage({super.key});

  Widget _perk(String t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          const Icon(Icons.check_circle_rounded,
              color: Color(0xFF2ED573), size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(t, style: const TextStyle(fontSize: 16))),
        ]),
      );

  Widget _plan(BuildContext context, String title, String sub, bool best) =>
      Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF23283A), Color(0xFF12151F)]),
          border: Border.all(
              color: best ? _gold2 : const Color(0x33FFFFFF),
              width: best ? 1.8 : 1),
          boxShadow: const [
            BoxShadow(
                color: Color(0x99000000), blurRadius: 12, offset: Offset(0, 6))
          ],
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
                if (best) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        color: _gold2, borderRadius: BorderRadius.circular(8)),
                    child: const Text('BEST',
                        style: TextStyle(
                            color: Color(0xFF3A2600),
                            fontSize: 11,
                            fontWeight: FontWeight.w900)),
                  ),
                ],
              ]),
              const SizedBox(height: 4),
              Text(sub,
                  style: const TextStyle(color: Color(0xFFB8C0D4), fontSize: 13)),
            ]),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: _gold2,
                foregroundColor: const Color(0xFF3A2600)),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Plan jald aayega, abhi payment ready nahi hai'))),
            child: const Text('Jald aayega',
                style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Premium')),
        body: ListView(padding: const EdgeInsets.all(18), children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [_gold1, _gold3]),
                boxShadow: [
                  BoxShadow(
                      color: Color(0x80E0A526),
                      blurRadius: 24,
                      offset: Offset(0, 8))
                ],
              ),
              child: const Icon(Icons.workspace_premium_rounded,
                  size: 46, color: Color(0xFF3A2600)),
            ),
          ),
          const SizedBox(height: 14),
          const Center(
              child: Text('Pro Max Premium',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900))),
          const SizedBox(height: 18),
          _perk('Poore app me koi ad nahi'),
          _perk('Capital add karna bina ad ke'),
          _perk('Naye features sabse pehle'),
          const SizedBox(height: 18),
          _plan(context, 'Weekly', 'Har hafte', false),
          _plan(context, 'Monthly', 'Har mahine, zyada bachat', true),
        ]),
      );
}

// ---------- Profile: Add Money ----------

class AddMoneyButton extends StatelessWidget {
  const AddMoneyButton({super.key});

  @override
  Widget build(BuildContext context) => KeepColors(
        child: GestureDetector(
          onTap: () => showAddMoney(context),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF3DDC84), Color(0xFF14A44D)]),
              border: Border.all(color: const Color(0x99FFFFFF), width: 1),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x6614A44D),
                    blurRadius: 12,
                    offset: Offset(0, 4)),
                BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 4,
                    offset: Offset(0, 2)),
              ],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: const [
              Text('+ \$ Add Money',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800)),
              SizedBox(width: 4),
              Text('\u{1F4B0}', style: TextStyle(fontSize: 16)),
            ]),
          ),
        ),
      );
}

void showAddMoney(BuildContext context) {
  Navigator.push(
      context, MaterialPageRoute(builder: (_) => const AddMoneyPage()));
}

const double usdInr = 92;

String _fmt(double v) {
  final neg = v < 0;
  final s = v.abs().toStringAsFixed(2);
  final parts = s.split('.');
  final d = parts[0];
  final b = StringBuffer();
  for (var i = 0; i < d.length; i++) {
    if (i > 0 && (d.length - i) % 3 == 0) b.write(',');
    b.write(d[i]);
  }
  return '${neg ? '-' : ''}$b.${parts[1]}';
}

class AddMoneyPage extends StatelessWidget {
  const AddMoneyPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Add Money')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          ListenableBuilder(
            listenable: Listenable.merge([store, bonus]),
            builder: (c, _) {
              final t = store.total;
              return KeepColors(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF2B3042), Color(0xFF0F121B)]),
                    border: Border.all(
                        color: const Color(0x66FFD866), width: 1.3),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x99000000),
                          blurRadius: 16,
                          offset: Offset(0, 8))
                    ],
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Value',
                            style: TextStyle(
                                color: Color(0xFF9AA0AE), fontSize: 14)),
                        const SizedBox(height: 8),
                        Text('\$${_fmt(t)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(height: 4),
                        Text('\u20B9${_fmt(t * usdInr)}',
                            style: const TextStyle(
                                color: Color(0xFFFFD866),
                                fontSize: 24,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        const Text('\$1 = \u20B992',
                            style: TextStyle(
                                color: Color(0xFF9AA0AE), fontSize: 12)),
                      ]),
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          const Text('Capital add karo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          ListenableBuilder(
            listenable: premium,
            builder: (c, _) => Text(
                premium.isPremium
                    ? 'Premium: seedha add hoga'
                    : 'Free: add karne se pehle ek chhota ad dekhna hoga',
                style: const TextStyle(color: Color(0xFF9AA0AE), fontSize: 13)),
          ),
          const SizedBox(height: 14),
          Row(children: [
            for (final a in const [1000, 5000, 10000]) ...[
              Expanded(child: _amtBox(context, a)),
              if (a != 10000) const SizedBox(width: 10),
            ]
          ]),
        ]),
      );
}

Widget _amtBox(BuildContext context, int a) => GestureDetector(
      onTap: () async {
        if (!premium.isPremium) {
          final ok = await showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const _AdDialog()) ??
              false;
          if (!ok) return;
        }
        bonus.grant(a.toDouble());
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('+\$$a capital add ho gaya')));
        }
      },
      child: KeepColors(
        child: Container(
          height: 84,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF2B3042), Color(0xFF151823)]),
            border: Border.all(color: const Color(0x66FFD866), width: 1.3),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x99000000), blurRadius: 10, offset: Offset(0, 5)),
              BoxShadow(
                  color: Color(0x14FFFFFF), blurRadius: 0, offset: Offset(0, -1)),
            ],
          ),
          child: Text('+\$$a',
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD866))),
        ),
      ),
    );

// Abhi demo ad. AdMob judne par yaha asli ad aayega.
class _AdDialog extends StatefulWidget {
  const _AdDialog();
  @override
  State<_AdDialog> createState() => _AdDialogState();
}

class _AdDialogState extends State<_AdDialog> {
  int left = 5;
  Timer? t;

  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (left > 0 && mounted) setState(() => left--);
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Ad'),
        content: SizedBox(
          height: 110,
          child: Center(
            child: Text(
                left > 0
                    ? 'Yaha ad aayega (demo)\n$left second...'
                    : 'Ad poora hua',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: left > 0 ? null : () => Navigator.pop(context, true),
              child: const Text('Capital lo')),
        ],
      );
}
