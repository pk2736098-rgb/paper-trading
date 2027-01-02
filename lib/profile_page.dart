import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'common.dart';
import 'auth.dart';
import 'cloud.dart';
import 'theme_mode.dart';
import 'trade_log.dart';
import 'watch.dart';
import 'bonus.dart';
import 'social.dart';
import 'profile_hero.dart';
import 'month_stats.dart';
import 'acct_data.dart';
import 'rank_page.dart';
import 'pin_flow.dart';
import 'admin_page.dart';

const _gold = Color(0xFFF5C84C);

class ProfilePage extends StatefulWidget {
  final Widget header;
  const ProfilePage({super.key, required this.header});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late bool signup;
  String err = '';
  bool busy = false;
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

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  // ---------- sign up / login ----------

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
      pwCtl.clear();
      pw2Ctl.clear();
      bonus.syncRefs();
      cloud.pushScore(rankEquity(), pnlPct(), force: true);
    }
  }

  Widget _seg(String t, bool on, VoidCallback f) => Expanded(
        child: GestureDetector(
          onTap: f,
          child: Container(
            height: 40,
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

  Widget _form() => box(
        r: 18,
        pad: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 14),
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
          if (err.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(err,
                    style: const TextStyle(color: Color(0xFFEF4444)))),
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
          const SizedBox(height: 10),
          const Text(
              'Account secure server par save hota hai. Password encrypt rehta hai, kisi ko nahi dikhta. Internet chahiye.',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
        ]),
      );

  // ---------- dialogs ----------

  Future<bool> _confirm(String title, String body,
      {IconData icon = Icons.help_outline_rounded,
      String yes = 'Yes',
      bool danger = false}) async {
    final r = await showDialog<bool>(
        context: context,
        builder: (c) => _PDialog(
              icon: icon,
              title: title,
              message: body,
              confirm: yes,
              danger: danger,
              onCancel: () => Navigator.pop(c, false),
              onConfirm: () => Navigator.pop(c, true),
            ));
    return r == true;
  }

  Future<String?> _askText(String title, String initial) async {
    final ctl = TextEditingController(text: initial);
    return showDialog<String>(
        context: context,
        builder: (c) => _PDialog(
              icon: Icons.edit_rounded,
              title: title,
              confirm: 'Save',
              body: TextField(
                controller: ctl,
                autofocus: true,
                maxLength: 20,
                style: const TextStyle(color: Colors.white, fontSize: 17),
                cursorColor: const Color(0xFF3B82F6),
                decoration: _pField('Your name'),
              ),
              onCancel: () => Navigator.pop(c),
              onConfirm: () => Navigator.pop(c, ctl.text),
            ));
  }

  Future<String?> _askPin(String title) async {
    final ctl = TextEditingController();
    return showDialog<String>(
        context: context,
        builder: (c) => _PDialog(
              icon: Icons.lock_rounded,
              title: title,
              confirm: 'OK',
              body: TextField(
                controller: ctl,
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                cursorColor: const Color(0xFF3B82F6),
                style: const TextStyle(
                    color: Colors.white, fontSize: 24, letterSpacing: 8),
                decoration: _pField(''),
              ),
              onCancel: () => Navigator.pop(c),
              onConfirm: () => Navigator.pop(c, ctl.text),
            ));
  }

    Future<void> _setPin() async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                PinFlowPage(auth.pinSet ? PinMode.change : PinMode.set)));
    if (mounted) setState(() {});
  }

  Future<void> _oldSetPin() async {
    if (auth.pinSet) {
      final old = await _askPin('Enter old PIN');
      if (!mounted || old == null) return;
      if (!auth.checkPin(old)) {
        _snack('Purana MPIN galat hai');
        return;
      }
    }
    final a = await _askPin('Enter new PIN');
    if (!mounted || a == null) return;
    final b = await _askPin('Confirm new PIN');
    if (!mounted || b == null) return;
    if (a != b) {
      _snack('Dono MPIN alag hain');
      return;
    }
    final e = auth.setPin(a);
    _snack(e ?? 'MPIN chalu ho gaya');
  }

    Future<void> _offPin() async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => const PinFlowPage(PinMode.off)));
    if (mounted) setState(() {});
  }

  Future<void> _oldOffPin() async {
    final old = await _askPin('Enter PIN');
    if (!mounted || old == null) return;
    if (!auth.checkPin(old)) {
      _snack('MPIN galat hai');
      return;
    }
    auth.clearPin();
    _snack('MPIN band kar diya');
  }

  Future<void> _rename() async {
    final n = await _askText('Change name', auth.name);
    if (n != null) auth.setName(n);
  }

  Future<void> _pickPhoto() async {
    auth.suppressLock = true;
    try {
      final x = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 400,
          maxHeight: 400,
          imageQuality: 75);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      auth.setPhoto(base64Encode(bytes));
    } catch (_) {
      _snack('Photo nahi mili');
    } finally {
      auth.suppressLock = false;
    }
  }

  Future<void> _clearHistory() async {
    if (await _confirm('Clear trade history?', 'All your old trades will be removed.',
        icon: Icons.history_rounded, yes: 'Clear')) {
      tradeLog.clearHistory();
      _snack('History saaf ho gayi');
    }
  }

  Future<void> _resetAccount() async {
    if (await _confirm('Reset balance?',
        'Your balance will go back to \$10,000 (plus any referral bonus) and open positions will be closed. Your rank, history and referral bonus stay as they are.',
        icon: Icons.restart_alt_rounded, yes: 'Reset', danger: true)) {
      final pnlSoFar = store.total - start - bonus.total + bonus.carry;
      bonus.resetKeep(pnlSoFar);
      _snack('Balance reset ho gaya');
    }
  }

  Future<void> _openUrl(String u) async {
    try {
      await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
    } catch (_) {
      _snack('Link nahi khul paya');
    }
  }

  Future<void> _disclaimer() async {
    await showDialog<void>(
        context: context,
        builder: (c) => _PDialog(
              icon: Icons.warning_amber_rounded,
              title: 'Disclaimer',
              message:
                  'Paper Trading Pro Max uses virtual money only. No real money is involved and nothing here can be withdrawn.\n\nPrices, charts and community posts are for practice and education. They are not financial advice, and market data may be delayed or wrong.\n\nVirtual profits do not guarantee real profits. Real trading involves risk of loss.',
              confirm: 'I understand',
              cancel: 'Close',
              onCancel: () => Navigator.pop(c),
              onConfirm: () => Navigator.pop(c),
            ));
  }

  Widget _sectionLabel(String t) => Padding(
        padding: const EdgeInsets.only(left: 6, top: 10, bottom: 8),
        child: Text(t,
            style: const TextStyle(
                color: Colors.grey, fontWeight: FontWeight.w700, fontSize: 13)),
      );

  Widget _chev() => const Icon(Icons.chevron_right, color: Colors.grey);

  Future<void> _logout() async {
    final ok = await _confirm('Logout', 'Are you sure you want to logout?',
        icon: Icons.logout_rounded, yes: 'Logout');
    if (ok) {
      await acctData.backup(force: true);
      auth.logout();
    }
  }

  Future<void> _deleteAccount() async {
    if (await _confirm('Delete account?',
        'Your account will be permanently deleted from the server, including your rank and posts. This cannot be undone.',
        icon: Icons.delete_forever_rounded, yes: 'Delete', danger: true)) {
      final em = auth.email;
      final e = await auth.removeAccount();
      if (!mounted) return;
      if (e != null) {
        _snack(e);
        return;
      }
      store.reset();
      tradeLog.clearAll();
      bonus.clear();
      monthStats.clear();
      acctData.forget(em);
      setState(() => signup = true);
    }
  }

  // ---------- refer & earn ----------

  void _copy(String t, String msg) {
    Clipboard.setData(ClipboardData(text: t));
    _snack(msg);
  }

  Future<void> _redeem() async {
    final ctl = TextEditingController();
    final code = await showDialog<String>(
        context: context,
        builder: (c) => _PDialog(
              icon: Icons.card_giftcard_rounded,
              title: "Enter friend's code",
              message: 'You get \$10,000 virtual cash.',
              confirm: 'Redeem',
              body: TextField(
                controller: ctl,
                autofocus: true,
                textAlign: TextAlign.center,
                textCapitalization: TextCapitalization.characters,
                cursorColor: const Color(0xFF3B82F6),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2),
                decoration: _pField('PTPMXXXXXX'),
              ),
              onCancel: () => Navigator.pop(c),
              onConfirm: () => Navigator.pop(c, ctl.text),
            ));
    if (code == null || !mounted) return;
    final e = await bonus.redeemOnline(code);
    _snack(e ?? '\$10,000 mil gaye!');
  }

  Widget _refer() {
    final code = cloud.refCode.isEmpty ? '...' : cloud.refCode;
    final invite =
        'Paper Trading Pro Max try karo! Mera code: $code\nDownload: $inviteSite?ref=$code\nCode daalne par \$10,000 virtual cash milega.';
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3A2C08), Color(0xFF14100A)]),
        border: Border.all(color: const Color(0x88F5C84C)),
        boxShadow: const [
          BoxShadow(color: Color(0x33F5C84C), blurRadius: 18),
          BoxShadow(
              color: Color(0xAA000000), blurRadius: 12, offset: Offset(0, 8)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    colors: [Color(0xFFFFE9A8), Color(0xFFE0B14A)])),
            child: const Icon(Icons.card_giftcard, color: Color(0xFF4A3200)),
          ),
          const SizedBox(width: 12),
          const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Refer & Earn',
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800, color: _gold)),
                Text('Har refer par \$10,000 virtual cash',
                    style: TextStyle(color: Color(0xFFD9C79A), fontSize: 12.5)),
              ])),
        ]),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => _copy(code, 'Code copy ho gaya'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
                color: const Color(0x66000000),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x55F5C84C))),
            child: Row(children: [
              Expanded(
                  child: Text(code,
                      style: const TextStyle(
                          fontSize: 19,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w800))),
              const Icon(Icons.copy, size: 20, color: _gold),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: _gold,
                      side: const BorderSide(color: Color(0x88F5C84C))),
                  onPressed: () => Share.share(invite),
                  child: const Text('Link share karo'))),
          const SizedBox(width: 10),
          Expanded(
              child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: const Color(0xFF3A2800)),
                  onPressed: _redeem,
                  child: const Text('Code daalo'))),
        ]),
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Text(
              'Code server par check hota hai. Dost ka code daalne par use \$10,000 milte hain, aur aapko bhi har dost ke \$10,000 (max 5).',
              style: TextStyle(color: Color(0xFF9C8F6A), fontSize: 11)),
        ),
      ]),
    );
  }

  // ---------- profile ----------

  Widget _stat(String k, String v, Color c) => Expanded(
          child: Column(children: [
        Text(k, style: const TextStyle(color: Color(0xFFAAB2C8), fontSize: 12)),
        const SizedBox(height: 3),
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(v,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800, color: c))),
      ]));

  Widget _hero() {
    final pl = store.total - start - bonus.total;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A3350), Color(0xFF0E1322)]),
        border: Border.all(color: const Color(0x55F5C84C), width: 1.2),
        boxShadow: const [
          BoxShadow(
              color: Color(0x33F5C84C), blurRadius: 24, offset: Offset(0, 8)),
          BoxShadow(
              color: Color(0xCC000000), blurRadius: 16, offset: Offset(0, 10)),
        ],
      ),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [
                Color(0xFFFFE9A8),
                Color(0xFFE0B14A),
                Color(0xFF8A5A00)
              ])),
          child: CircleAvatar(
            radius: 42,
            backgroundColor: const Color(0xFF2B4FB8),
            backgroundImage: auth.photo.isEmpty
                ? null
                : MemoryImage(base64Decode(auth.photo)),
            child: auth.photo.isEmpty
                ? Text(auth.initial,
                    style: const TextStyle(
                        fontSize: 34, fontWeight: FontWeight.bold))
                : null,
          ),
        ),
        const SizedBox(height: 10),
        Text(auth.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        Text(auth.email, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                  colors: [Color(0xFFE0B14A), Color(0xFF9A6B00)])),
          child: const Text('PRO MAX MEMBER',
              style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2A1C00))),
        ),
        const SizedBox(height: 14),
        Container(height: 1, color: const Color(0x22FFFFFF)),
        const SizedBox(height: 12),
        Row(children: [
          _stat('Capital', money(store.total), _gold),
          _stat('P&L', money(pl), tone(pl)),
          _stat('Trades', '${tradeLog.recs.length}', Colors.white),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 10, children: [
          OutlinedButton.icon(
              onPressed: _pickPhoto,
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: const Text('Photo badlo')),
          if (auth.photo.isNotEmpty)
            TextButton(
                onPressed: auth.removePhoto, child: const Text('Photo hatao')),
        ]),
      ]),
    );
  }

  Widget _tile(IconData icon, String title,
          {String? sub, Widget? trailing, VoidCallback? onTap, Color? color}) =>
      box(
        pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        margin: const EdgeInsets.only(bottom: 10),
        onTap: onTap,
        child: Row(children: [
          Icon(icon, color: color ?? const Color(0xFF9DB4FF), size: 22),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: color)),
                if (sub != null)
                  Text(sub,
                      style:
                          const TextStyle(color: Colors.grey, fontSize: 12.5)),
              ])),
          if (trailing != null) trailing,
        ]),
      );

  List<Widget> _items() => [
        ProfileHero(onPhoto: _pickPhoto),
        _refer(),
        _tile(Icons.edit_outlined, 'Change name', sub: auth.name, onTap: _rename),
        _tile(Icons.pin_outlined, 'MPIN lock',
            sub: auth.pinSet ? 'Chalu (app kholte hi poochega)' : 'Band',
            trailing: Switch(
                value: auth.pinSet,
                onChanged: (v) => v ? _setPin() : _offPin()),
            onTap: () => auth.pinSet ? _offPin() : _setPin()),
        if (auth.pinSet)
          _tile(Icons.password_outlined, 'MPIN badlo', onTap: _setPin),
        _tile(Icons.dark_mode_outlined, 'Dark mode',
            trailing: ValueListenableBuilder<bool>(
                valueListenable: darkMode,
                builder: (c, d, _) =>
                    Switch(value: d, onChanged: (_) => toggleTheme())),
            onTap: toggleTheme),
        _tile(Icons.history, 'Trade history saaf karo',
            sub: 'Sirf pichhle 5 din ki history rakhi jaati hai',
            onTap: _clearHistory),
        _tile(Icons.restart_alt, 'Practice account reset',
            sub: 'Balance wapas \$10,000', onTap: _resetAccount),
        if (cloud.isAdmin)
          _tile(Icons.admin_panel_settings_outlined, 'Admin panel',
              sub: 'Users, posts, announcements, reports',
              trailing: _chev(),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AdminPage()))),
        _sectionLabel('About'),
        _tile(Icons.info_outline, 'App', sub: 'Paper Trading Pro Max'),
        _tile(Icons.currency_rupee, 'Money', sub: 'Virtual (Paper)'),
        _sectionLabel('Legal'),
        _tile(Icons.lock_outline, 'Privacy Policy',
            trailing: _chev(),
            onTap: () => _openUrl('https://pk2736098-rgb.github.io/privacy.html')),
        _tile(Icons.description_outlined, 'Terms & Conditions',
            trailing: _chev(),
            onTap: () => _openUrl('https://pk2736098-rgb.github.io/terms.html')),
        _tile(Icons.warning_amber_rounded, 'Disclaimer',
            trailing: _chev(), onTap: _disclaimer),
        GestureDetector(
          onTap: () => _openUrl(
              'mailto:pk2736098@gmail.com?subject=Paper%20Trading%20Pro%20Max%20support'),
          child: Container(
            margin: const EdgeInsets.only(top: 4, bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
                color: const Color(0xFF22C55E),
                borderRadius: BorderRadius.circular(28)),
            child: const Row(children: [
              Icon(Icons.forum_outlined, color: Colors.white),
              SizedBox(width: 12),
              Expanded(
                  child: Text('Contact Us',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700))),
              Icon(Icons.chevron_right, color: Colors.white),
            ]),
          ),
        ),
        _tile(Icons.logout, 'Logout', onTap: _logout),
        _tile(Icons.delete_outline, 'Account delete karo',
            color: const Color(0xFFEF4444), onTap: _deleteAccount),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Center(
         child: Text('Paper Trading Pro Max v1.0\nNakli paisa, asli bhav',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 12))),
        ),
      ];

  // ---------- fixed bottom boxes ----------

  void _open(Widget page) {
    if (!auth.loggedIn) {
      _snack('Pehle login / sign up karo');
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Widget _bigBox(String title, String sub, IconData icon, List<Color> cols,
          VoidCallback onTap) =>
      Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 84,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: cols),
              border: Border.all(color: const Color(0x66FFFFFF)),
              boxShadow: [
                BoxShadow(
                    color: cols.last.withAlpha(110),
                    blurRadius: 16,
                    offset: const Offset(0, 8)),
                const BoxShadow(
                    color: Color(0x88000000),
                    blurRadius: 8,
                    offset: Offset(0, 4)),
              ],
            ),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: Color(0x33FFFFFF)),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                    Text(sub,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xDDFFFFFF))),
                  ])),
            ]),
          ),
        ),
      );

  Widget _bottomBoxes() => Row(children: [
        _bigBox('Community', 'Message aur trend share karo', Icons.forum_rounded,
            const [Color(0xFF6D5BFF), Color(0xFF241F6B)],
            () => _open(const CommunityPage())),
        const SizedBox(width: 12),
        _bigBox('Rank', 'P&L % ke hisaab se top traders',
            Icons.emoji_events_rounded,
            const [Color(0xFFE0A52A), Color(0xFF6B4300)],
            () => _open(const RankBoard())),
      ]);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([auth, store, tradeLog, bonus, cloud]),
        builder: (context, _) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            widget.header,
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                  padding: const EdgeInsets.only(bottom: 12),
                  children: auth.loggedIn ? _items() : [_form()]),
            ),
            _bottomBoxes(),
            const SizedBox(height: 8),
          ]),
        ),
      );
}


// ---------- premium dialog (sabhi boxes ka ek hi design) ----------

class _PDialog extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? body;
  final String confirm, cancel;
  final bool danger;
  final VoidCallback onConfirm, onCancel;
  const _PDialog({
    required this.icon,
    required this.title,
    this.message,
    this.body,
    required this.confirm,
    this.cancel = 'Cancel',
    this.danger = false,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final accent = danger ? const Color(0xFFEF4444) : const Color(0xFF3B82F6);
    final glow = danger ? const Color(0x44EF4444) : const Color(0x443B82F6);
    final edge = danger ? const Color(0x77EF4444) : const Color(0x773B82F6);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1C2646), Color(0xFF0D1325)]),
          border: Border.all(color: edge, width: 1.2),
          boxShadow: [
            BoxShadow(color: glow, blurRadius: 36, spreadRadius: 1),
            const BoxShadow(
                color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 12)),
          ],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [accent, danger ? const Color(0xFF991B1B) : const Color(0xFF1D4ED8)]),
              boxShadow: [BoxShadow(color: glow, blurRadius: 22)],
            ),
            child: Icon(icon, color: Colors.white, size: 30),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .2)),
          if (message != null) ...[
            const SizedBox(height: 10),
            Text(message!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFFB6BED2), fontSize: 14.5, height: 1.45)),
          ],
          if (body != null) ...[const SizedBox(height: 16), body!],
          const SizedBox(height: 24),
          Row(children: [
            Expanded(
                child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: const StadiumBorder(),
                        side: const BorderSide(color: Color(0x44FFFFFF))),
                    onPressed: onCancel,
                    child: Text(cancel,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)))),
            const SizedBox(width: 12),
            Expanded(
                child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        elevation: 6,
                        shadowColor: glow,
                        shape: const StadiumBorder()),
                    onPressed: onConfirm,
                    child: Text(confirm,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800)))),
          ]),
        ]),
      ),
    );
  }
}

InputDecoration _pField(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0x66FFFFFF)),
      counterText: '',
      filled: true,
      fillColor: const Color(0x22FFFFFF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1.4)),
    );
