import 'dart:async';
import 'dart:math';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'common.dart';
import 'auth.dart';
import 'cloud.dart';
import 'bonus.dart';
import 'keep_colors.dart';

const _blue = Color(0xFF3B82FF);

// App kholte hi pehle ye premium Sign up / Login screen aati hai.
String _usedLink = '';

class LoginGate extends StatefulWidget {
  const LoginGate({super.key});
  @override
  State<LoginGate> createState() => _LoginGateState();
}

class _LoginGateState extends State<LoginGate>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _anim;
  StreamSubscription<Uri>? _sub;
  late bool signup;
  bool busy = false, gBusy = false, gotLink = false, showEmail = false;
  bool native = false;
  String err = '';
  final nameCtl = TextEditingController();
  final emailCtl = TextEditingController();
  final pwCtl = TextEditingController();
  final pw2Ctl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    signup = !auth.hasAccount;
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3600))
      ..repeat(reverse: true);
    try {
      final al = AppLinks();
      _sub = al.uriLinkStream.listen(_onLink);
      al.getInitialLink().then((u) {
        if (u != null) _onLink(u);
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _anim.dispose();
    nameCtl.dispose();
    emailCtl.dispose();
    pwCtl.dispose();
    pw2Ctl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed && gBusy) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted && gBusy && !gotLink && !native) setState(() => gBusy = false);
      });
    }
  }

  Future<void> _onLink(Uri u) async {
    if (u.scheme != 'ptpm') return;
    // ek hi link dobara use na ho (logout ke baad purana link auto-login na kare)
    if (u.toString() == _usedLink) return;
    _usedLink = u.toString();
    gotLink = true;
    if (mounted) setState(() => gBusy = true);
    final e = await auth.googleFinish(u);
    if (!mounted) return;
    if (e != null) {
      setState(() {
        gBusy = false;
        gotLink = false;
        err = e;
      });
      return;
    }
    bonus.syncRefs();
    cloud.pushScore(store.total, pnlPct(), force: true);
  }

  Future<void> _google() async {
    if (gBusy) return;
    setState(() {
      gBusy = true;
      gotLink = false;
      err = '';
    });
    // 1) App ke andar Google account chooser (bottom sheet)
    native = true;
    try {
      final gs = GoogleSignIn(
          scopes: const ['email', 'profile'],
          serverClientId: googleWebClientId);
      try {
        await gs.signOut();
      } catch (_) {}
      final acc = await gs.signIn();
      if (acc == null) {
        // user ne chooser band kar diya
        native = false;
        if (mounted) setState(() => gBusy = false);
        return;
      }
      final a = await acc.authentication;
      final id = a.idToken;
      if (id != null && id.isNotEmpty) {
        final e = await auth.googleNative(id, a.accessToken);
        native = false;
        if (!mounted) return;
        if (e != null) {
          setState(() {
            gBusy = false;
            err = e;
          });
          return;
        }
        bonus.syncRefs();
        cloud.pushScore(store.total, pnlPct(), force: true);
        return;
      }
    } catch (_) {
      // chooser nahi khula, browser wala tareeka try karo
    }
    native = false;
    if (!mounted) return;
    // 2) Backup: browser se login
    var ok = false;
    try {
      ok = await launchUrl(cloud.googleUri,
          mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) {
      setState(() {
        gBusy = false;
        err = 'Google login nahi khul paya';
      });
    }
  }

  Future<void> _submit() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    if (signup && pwCtl.text != pw2Ctl.text) {
      setState(() => err = 'Dono password same nahi hain');
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    final e = signup
        ? await auth.signUpOnline(emailCtl.text, pwCtl.text, nameCtl.text)
        : await auth.loginOnline(emailCtl.text, pwCtl.text);
    if (!mounted) return;
    setState(() {
      busy = false;
      err = e ?? '';
    });
    if (e == null) {
      bonus.syncRefs();
      cloud.pushScore(store.total, pnlPct(), force: true);
    }
  }

  // ---------- pieces ----------

  Widget _logo() => AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final v = Curves.easeInOut.transform(_anim.value);
          return SizedBox(
            width: 230,
            height: 190,
            child: Stack(alignment: Alignment.center, children: [
              Container(
                width: 230,
                height: 190,
                decoration: const BoxDecoration(
                    gradient: RadialGradient(
                        colors: [Color(0x553B82FF), Color(0x00000000)])),
              ),
              Transform.translate(
                offset: Offset(0, -6 * sin(v * pi)),
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateX(-0.1)
                    ..rotateY((v - 0.5) * 0.9),
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(34),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x773B82FF),
                            blurRadius: 34,
                            offset: Offset(0, 8)),
                        BoxShadow(
                            color: Color(0xAA000000),
                            blurRadius: 18,
                            offset: Offset(0, 14)),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(34),
                      child: Image.asset('app_icon.png',
                          width: 150,
                          height: 150,
                          cacheWidth: 400,
                          fit: BoxFit.cover,
                          errorBuilder: (c, e, st) => const SizedBox(
                              width: 150,
                              height: 150,
                              child: CustomPaint(painter: _LogoPainter()))),
                    ),
                  ),
                ),
              ),
            ]),
          );
        },
      );

  Widget _title() => Column(children: [
        const Text('Paper Trading',
            style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 0.5,
                shadows: [Shadow(color: Color(0x883B82FF), blurRadius: 18)])),
        const SizedBox(height: 2),
        ShaderMask(
          shaderCallback: (r) => const LinearGradient(
                  colors: [Color(0xFF8DBBFF), Color(0xFFFFFFFF), Color(0xFF3B82FF)])
              .createShader(r),
          child: const Text('PRO MAX',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 8)),
        ),
      ]);

  Widget _tick(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF7FB2FF), Color(0xFF1F4FD8)]),
              border: Border.all(color: const Color(0x99FFFFFF), width: 0.8),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x883B82FF),
                    blurRadius: 10,
                    offset: Offset(0, 3))
              ],
            ),
            child: const Icon(Icons.check_rounded, size: 17, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(child: child),
        ]),
      );

  Widget _chip(String t, IconData i) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1B2640), Color(0xFF0C1220)]),
          border: Border.all(color: const Color(0x663B82FF)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 3))
          ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 15, color: const Color(0xFF8DBBFF)),
          const SizedBox(width: 5),
          Text(t,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
        ]),
      );

  TextStyle get _tx => const TextStyle(
      fontSize: 15.5, fontWeight: FontWeight.w600, color: Colors.white);

  Widget _benefits() => Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF16203A), Color(0xFF080B14)]),
          border: Border.all(color: const Color(0x553B82FF), width: 1.2),
          boxShadow: const [
            BoxShadow(
                color: Color(0x333B82FF), blurRadius: 24, offset: Offset(0, 6)),
            BoxShadow(
                color: Color(0xCC000000), blurRadius: 16, offset: Offset(0, 12)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _tick(Text('\$10,000 virtual balance', style: _tx)),
          _tick(Text('Real live market data', style: _tx)),
          _tick(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Market type', style: _tx),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _chip('Indian', Icons.currency_rupee_rounded),
              _chip('Crypto', Icons.currency_bitcoin_rounded),
              _chip('Forex', Icons.currency_exchange_rounded),
            ]),
          ])),
        ]),
      );

  Widget _googleBtn() => GestureDetector(
        onTap: _google,
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFFFFF), Color(0xFFD9E3F7)]),
            border: Border.all(color: const Color(0xFFFFFFFF), width: 1.2),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x773B82FF),
                  blurRadius: 22,
                  offset: Offset(0, 4)),
              BoxShadow(
                  color: Color(0xAA000000),
                  blurRadius: 10,
                  offset: Offset(0, 8)),
            ],
          ),
          child: gBusy
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.6, color: Color(0xFF1F4FD8)))
              : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  ShaderMask(
                    shaderCallback: (r) => const LinearGradient(colors: [
                      Color(0xFF4285F4),
                      Color(0xFFEA4335),
                      Color(0xFFFBBC05),
                      Color(0xFF34A853)
                    ]).createShader(r),
                    child: const Text('G',
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: Colors.white)),
                  ),
                  const SizedBox(width: 12),
                  const Text('Sign in with Google',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827))),
                ]),
        ),
      );

  Widget _seg(String t, bool on, VoidCallback f) => Expanded(
        child: GestureDetector(
          onTap: f,
          child: Container(
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: on ? const Color(0xFF2B4FB8) : const Color(0xFF1A2032),
                borderRadius: BorderRadius.circular(10)),
            child: Text(t,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ),
      );

  Widget _emailForm() => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1B2136), Color(0xFF0E121E)]),
            border: Border.all(color: const Color(0x33FFFFFF))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _seg('Sign up', signup, () => setState(() {
                  signup = true;
                  err = '';
                })),
            const SizedBox(width: 8),
            _seg('Login', !signup, () => setState(() {
                  signup = false;
                  err = '';
                })),
          ]),
          const SizedBox(height: 14),
          if (signup)
            TextField(
                controller: nameCtl,
                decoration: const InputDecoration(
                    labelText: 'Naam (optional)',
                    prefixIcon: Icon(Icons.person_outline))),
          TextField(
              controller: emailCtl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  labelText: 'Gmail',
                  hintText: 'example@gmail.com',
                  prefixIcon: Icon(Icons.mail_outline))),
          TextField(
              controller: pwCtl,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline))),
          if (signup)
            TextField(
                controller: pw2Ctl,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Password dobara',
                    prefixIcon: Icon(Icons.lock_outline))),
          const SizedBox(height: 14),
          SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                  onPressed: busy ? null : _submit,
                  child: busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Text(signup ? 'Account banao' : 'Login'))),
        ]),
      );

  @override
  Widget build(BuildContext context) => KeepColors(
        child: Scaffold(
          backgroundColor: const Color(0xFF04060C),
          body: Container(
            decoration: const BoxDecoration(
                gradient: RadialGradient(
                    center: Alignment(0, -0.7),
                    radius: 1.1,
                    colors: [Color(0xFF0C1B42), Color(0xFF04060C)])),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    _logo(),
                    _title(),
                    const SizedBox(height: 22),
                    _benefits(),
                    const SizedBox(height: 22),
                    _googleBtn(),
                    if (err.isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(err,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Color(0xFFFF6B6B)))),
                    const SizedBox(height: 6),
                    TextButton(
                        onPressed: () =>
                            setState(() => showEmail = !showEmail),
                        child: Text(
                            showEmail
                                ? 'Email form chhupao'
                                : 'Gmail + password se login',
                            style: const TextStyle(color: Color(0xFF8DBBFF)))),
                    if (showEmail) _emailForm(),
                    const SizedBox(height: 10),
                    const Text(
                        'No real money involved. This is a paper trading platform.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF7D879C), fontSize: 12)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  void _box(Canvas c, double x, double top, double bottom, double w, double d,
      List<Color> face, Color side, Color topc, {bool gloss = true}) {
    final front = Rect.fromLTRB(x, top, x + w, bottom);
    c.drawRRect(RRect.fromRectAndRadius(front, const Radius.circular(3)),
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: face)
              .createShader(front));
    final sp = Path()
      ..moveTo(x + w, top)
      ..lineTo(x + w + d, top - d)
      ..lineTo(x + w + d, bottom - d)
      ..lineTo(x + w, bottom)
      ..close();
    c.drawPath(sp, Paint()..color = side);
    final tp = Path()
      ..moveTo(x, top)
      ..lineTo(x + d, top - d)
      ..lineTo(x + w + d, top - d)
      ..lineTo(x + w, top)
      ..close();
    c.drawPath(tp, Paint()..color = topc);
    if (gloss) {
      c.drawRect(Rect.fromLTWH(x + 5, top + 5, 5, (bottom - top) - 10),
          Paint()..color = const Color(0x44FFFFFF));
    }
  }

  void _candle(Canvas c, double x, double wt, double bt, double bb, double wb,
      List<Color> face, Color side, Color topc) {
    const w = 36.0, d = 11.0;
    _box(c, x + w / 2 - 2.5, wt, wb, 5, 4, face, side, topc, gloss: false);
    _box(c, x, bt, bb, w, d, face, side, topc);
  }

  @override
  void paint(Canvas c, Size s) {
    final oval = Rect.fromCenter(
        center: Offset(s.width / 2, s.height * 0.95),
        width: s.width * 0.95,
        height: 18);
    c.drawOval(
        oval,
        Paint()
          ..shader = const RadialGradient(
                  colors: [Color(0x883B82FF), Color(0x00000000)])
              .createShader(oval));
    const blue = [Color(0xFF7FB2FF), Color(0xFF1F4FD8)];
    const white = [Color(0xFFFFFFFF), Color(0xFFC3CFE8)];
    _candle(c, 10, 90, 100, 132, 142, blue, const Color(0xFF123A9E),
        const Color(0xFF9CC4FF));
    _candle(c, 64, 52, 66, 116, 130, white, const Color(0xFF8593B3),
        const Color(0xFFFFFFFF));
    _candle(c, 118, 14, 32, 96, 108, blue, const Color(0xFF123A9E),
        const Color(0xFF9CC4FF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
