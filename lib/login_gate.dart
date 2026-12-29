import 'package:flutter/material.dart';
import 'common.dart';
import 'auth.dart';
import 'cloud.dart';
import 'bonus.dart';

// App kholte hi pehle ye Sign up / Login screen aati hai.
class LoginGate extends StatefulWidget {
  const LoginGate({super.key});
  @override
  State<LoginGate> createState() => _LoginGateState();
}

class _LoginGateState extends State<LoginGate> {
  late bool signup;
  bool busy = false;
  String err = '';
  final nameCtl = TextEditingController();
  final emailCtl = TextEditingController();
  final pwCtl = TextEditingController();
  final pw2Ctl = TextEditingController();

  @override
  void initState() {
    super.initState();
    signup = !auth.hasAccount;
  }

  @override
  void dispose() {
    nameCtl.dispose();
    emailCtl.dispose();
    pwCtl.dispose();
    pw2Ctl.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Paper Trading Pro Max',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                const Text('Nakli paisa, asli bhav',
                    style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1B2136), Color(0xFF0E121E)]),
                      border: Border.all(color: const Color(0x33FFFFFF))),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                        if (err.isNotEmpty)
                          Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(err,
                                  style:
                                      const TextStyle(color: Color(0xFFEF4444)))),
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
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2.5))
                                    : Text(signup ? 'Account banao' : 'Login'))),
                        const SizedBox(height: 10),
                        const Text(
                            'Account secure server par save hota hai. Password encrypt rehta hai. Internet chahiye.',
                            style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ]),
                ),
              ]),
            ),
          ),
        ),
      );
}
