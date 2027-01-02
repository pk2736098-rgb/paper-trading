import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Supabase server. Ye publishable key public hoti hai, secret nahi.
const sbUrl = 'https://nnmelxostfhzizrsqsom.supabase.co';
// Invite link (landing page). Play Store aane par ise badal denge.
// Google Web client ID (public). App ke andar Google chooser ke liye.
const googleWebClientId =
    '354589271995-sfujd209kkrjdk8nq9grj5hfo8b5eeqm.apps.googleusercontent.com';
const inviteSite = 'https://pk2736098-rgb.github.io/';
const sbKey = 'sb_publishable_TrSunoBRBMwAN2gFLkNYRw_AhkoMOHF';

class TopP {
  final String id, name;
  final double equity, pnl;
  const TopP(this.id, this.name, this.equity, this.pnl);
}

class CPost {
  final int id;
  final String uid, who, body, tag;
  final DateTime at;
  int likes;
  bool liked;
  CPost(this.id, this.uid, this.who, this.body, this.tag, this.at, this.likes,
      this.liked);
}

class Cloud extends ChangeNotifier {
  String token = '', refresh = '', uid = '', name = '', email = '';
  String refCode = '';
  int refCount = 0;
  bool isAdmin = false;
  Set<String> verifiedIds = {};
  int _exp = 0;
  int _lastPush = 0;
  double _lastPct = -999999;
  bool loaded = false;

  bool get on => token.isNotEmpty && uid.isNotEmpty;

  int get _now => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('cloud_v1');
    if (raw != null) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        token = (d['t'] ?? '') as String;
        refresh = (d['r'] ?? '') as String;
        uid = (d['u'] ?? '') as String;
        _exp = ((d['e'] ?? 0) as num).toInt();
      } catch (_) {}
    }
    loaded = true;
    notifyListeners();
    if (on) await loadMe();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('cloud_v1',
        jsonEncode({'t': token, 'r': refresh, 'u': uid, 'e': _exp}));
  }

  void _clear() {
    token = '';
    refresh = '';
    uid = '';
    name = '';
    email = '';
    refCode = '';
    refCount = 0;
    isAdmin = false;
    _exp = 0;
    _save();
    notifyListeners();
  }

  String _err(http.Response? r) {
    if (r == null) return 'Internet nahi hai, dobara try karo';
    String m = '';
    try {
      final j = jsonDecode(r.body);
      if (j is Map) {
        m = ((j['msg'] ?? j['error_description'] ?? j['message'] ?? '')
                as Object)
            .toString();
      }
    } catch (_) {}
    final l = m.toLowerCase();
    if (r.statusCode == 429 || l.contains('rate limit')) {
      return 'Bahut zyada try ho gaye, thodi der baad karo';
    }
    if (l.contains('already')) return 'Ye Gmail pehle se registered hai. Login karo';
    if (l.contains('invalid login')) return 'Gmail ya password galat hai';
    if (l.contains('password')) return 'Password kam se kam 6 akshar ka rakho';
    if (l.contains('confirm')) return 'Gmail confirm karna baaki hai';
    return m.isEmpty ? 'Kuch gadbad hui (${r.statusCode})' : m;
  }

  Future<http.Response?> _raw(String method, String path,
      {Object? body, Map<String, String>? extra, bool auth = true}) async {
    try {
      final req = http.Request(method, Uri.parse('$sbUrl$path'));
      req.headers['apikey'] = sbKey;
      req.headers['Content-Type'] = 'application/json';
      if (auth && token.isNotEmpty) {
        req.headers['Authorization'] = 'Bearer $token';
      }
      if (extra != null) req.headers.addAll(extra);
      if (body != null) req.body = jsonEncode(body);
      final s = await req.send().timeout(const Duration(seconds: 15));
      return await http.Response.fromStream(s);
    } catch (_) {
      return null;
    }
  }

  bool _session(http.Response r) {
    try {
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final t = j['access_token'];
      if (t == null) return false;
      token = t as String;
      refresh = (j['refresh_token'] ?? '') as String;
      final u = j['user'];
      if (u is Map && u['id'] != null) uid = u['id'] as String;
      _exp = ((j['expires_at'] ?? (_now + 3000)) as num).toInt();
      _save();
      return uid.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _ok() async {
    if (token.isEmpty) return false;
    if (_now < _exp - 60) return true;
    if (refresh.isEmpty) {
      _clear();
      return false;
    }
    final r = await _raw('POST', '/auth/v1/token?grant_type=refresh_token',
        body: {'refresh_token': refresh}, auth: false);
    if (r != null && r.statusCode == 200 && _session(r)) return true;
    if (r != null && (r.statusCode == 400 || r.statusCode == 401)) _clear();
    return false;
  }

  // ---------- login ----------

  Uri get googleUri => Uri.parse(
      '$sbUrl/auth/v1/authorize?provider=google&prompt=select_account&redirect_to=${Uri.encodeComponent('ptpm://login-callback')}');

  Future<String?> sessionFromUri(Uri u) async {
    final raw = u.fragment.isNotEmpty ? u.fragment : u.query;
    Map<String, String> q;
    try {
      q = Uri.splitQueryString(raw);
    } catch (_) {
      return 'Login link galat hai';
    }
    if (q['error_description'] != null) return q['error_description'];
    final t = q['access_token'];
    if (t == null || t.isEmpty) return 'Google login poora nahi hua';
    token = t;
    refresh = q['refresh_token'] ?? '';
    _exp = int.tryParse(q['expires_at'] ?? '') ?? (_now + 3000);
    final r = await _raw('GET', '/auth/v1/user');
    if (r == null || r.statusCode != 200) {
      token = '';
      return _err(r);
    }
    try {
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      uid = (j['id'] ?? '') as String;
      email = (j['email'] ?? '') as String;
    } catch (_) {
      token = '';
      return 'Google login nahi ho paya';
    }
    if (uid.isEmpty) {
      token = '';
      return 'Google login nahi ho paya';
    }
    _save();
    await loadMe();
    notifyListeners();
    return null;
  }

  // Google chooser (app ke andar) se mila id token Supabase ko do
  Future<String?> sessionFromGoogleToken(String idToken, String? access) async {
    final r = await _raw('POST', '/auth/v1/token?grant_type=id_token',
        body: {
          'provider': 'google',
          'id_token': idToken,
          if (access != null && access.isNotEmpty) 'access_token': access,
        },
        auth: false);
    if (r == null || r.statusCode >= 300) return _err(r);
    if (!_session(r)) return 'Google login nahi ho paya';
    try {
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final u = j['user'];
      if (u is Map) email = (u['email'] ?? '') as String;
    } catch (_) {}
    _save();
    await loadMe();
    notifyListeners();
    return null;
  }

  Future<String?> signUp(String email, String pw, String nm) async {
    final r = await _raw('POST', '/auth/v1/signup',
        body: {
          'email': email,
          'password': pw,
          'data': {'name': nm}
        },
        auth: false);
    if (r == null || r.statusCode >= 300) return _err(r);
    if (!_session(r)) return 'Gmail confirm karna baaki hai, server setting check karo';
    await loadMe();
    return null;
  }

  Future<String?> login(String email, String pw) async {
    final r = await _raw('POST', '/auth/v1/token?grant_type=password',
        body: {'email': email, 'password': pw}, auth: false);
    if (r == null || r.statusCode >= 300) return _err(r);
    if (!_session(r)) return 'Login nahi ho paya';
    await loadMe();
    return null;
  }

  void logout() {
    // server par bhi session band karo (purana token dobara kaam na kare)
    final t = token;
    _clear();
    if (t.isNotEmpty) {
      http
          .post(Uri.parse('$sbUrl/auth/v1/logout'), headers: {
            'apikey': sbKey,
            'Authorization': 'Bearer $t',
            'Content-Type': 'application/json'
          })
          .timeout(const Duration(seconds: 10))
          .catchError((_) => http.Response('', 500));
    }
  }

  Future<String?> deleteAccount() async {
    if (!on) return null;
    if (!await _ok()) return 'Pehle dobara login karo';
    final r = await _raw('POST', '/rest/v1/rpc/delete_my_account', body: {});
    if (r == null || r.statusCode >= 300) return _err(r);
    _clear();
    return null;
  }

  // ---------- profile ----------

  Future<void> loadMe() async {
    if (!await _ok()) return;
    final r = await _raw('GET',
        '/rest/v1/profiles?id=eq.$uid&select=name,ref_code,ref_count');
    if (r == null || r.statusCode != 200) return;
    try {
      final l = jsonDecode(r.body) as List;
      if (l.isEmpty) return;
      final m = l.first as Map<String, dynamic>;
      name = (m['name'] ?? '') as String;
      refCode = (m['ref_code'] ?? '') as String;
      refCount = ((m['ref_count'] ?? 0) as num).toInt();
      notifyListeners();
    } catch (_) {}
    _loadFlags();
  }

  // admin hai ya nahi (column na ho to chupchaap ignore)
  Future<void> _loadFlags() async {
    final r = await _raw('GET', '/rest/v1/profiles?id=eq.$uid&select=is_admin');
    if (r == null || r.statusCode != 200) return;
    try {
      final l = jsonDecode(r.body) as List;
      final v = l.isNotEmpty && l.first['is_admin'] == true;
      if (v != isAdmin) {
        isAdmin = v;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setName(String n) async {
    if (!await _ok()) return;
    final t = n.trim();
    if (t.isEmpty) return;
    await _raw('PATCH', '/rest/v1/profiles?id=eq.$uid',
        body: {'name': t.length > 20 ? t.substring(0, 20) : t},
        extra: {'Prefer': 'return=minimal'});
  }

  // ---------- announcement + admin ----------

  Future<Map<String, dynamic>?> fetchAnnouncement() async {
    if (!await _ok()) return null;
    final r = await _raw('GET',
        '/rest/v1/announcements?active=eq.true&select=id,title,body&order=id.desc&limit=1');
    if (r == null || r.statusCode != 200) return null;
    try {
      final l = jsonDecode(r.body) as List;
      if (l.isEmpty) return null;
      return Map<String, dynamic>.from(l.first as Map);
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> adminOverview() async {
    if (!await _ok()) return null;
    final r = await _raw('POST', '/rest/v1/rpc/admin_overview', body: {});
    if (r == null || r.statusCode != 200) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(r.body) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>?> adminUsers(String q) async {
    if (!await _ok()) return null;
    final r = await _raw('POST', '/rest/v1/rpc/admin_users',
        body: {'p_q': q, 'p_limit': 200});
    if (r == null || r.statusCode != 200) return null;
    try {
      return [
        for (final e in (jsonDecode(r.body) as List))
          Map<String, dynamic>.from(e as Map)
      ];
    } catch (_) {
      return null;
    }
  }

  // null = ho gaya, nahi to error text
  Future<String?> adminCall(String fn, Map<String, dynamic> body) async {
    if (!await _ok()) return 'Pehle login karo';
    final r = await _raw('POST', '/rest/v1/rpc/$fn', body: body);
    if (r == null || r.statusCode >= 300) return _err(r);
    return null;
  }

  // ---------- backup ----------

  Future<int?> pushBackup(Map<String, String> data) async {
    if (!on) return null;
    if (!await _ok()) return null;
    final r = await _raw('POST', '/rest/v1/rpc/save_backup',
        body: {'p_data': data});
    if (r == null || r.statusCode >= 300) return null;
    try {
      final v = jsonDecode(r.body);
      if (v is String) return DateTime.parse(v).millisecondsSinceEpoch;
    } catch (_) {}
    return null;
  }

  // null = network/error, {} = server par kuch nahi
  Future<Map<String, dynamic>?> pullBackup() async {
    if (!on) return null;
    if (!await _ok()) return null;
    final r = await _raw(
        'GET', '/rest/v1/account_data?user_id=eq.$uid&select=data,updated_at');
    if (r == null || r.statusCode != 200) return null;
    try {
      final l = jsonDecode(r.body) as List;
      if (l.isEmpty) return {};
      return Map<String, dynamic>.from(l.first as Map);
    } catch (_) {
      return null;
    }
  }

  // ---------- rank ----------

  Future<void> pushScore(double equity, double pct, {bool force = false}) async {
    if (!on) return;
    final n = _now;
    if (!force && (n - _lastPush < 30 || (pct - _lastPct).abs() < 0.0001)) {
      return;
    }
    if (!await _ok()) return;
    _lastPush = n;
    _lastPct = pct;
    await _raw('POST', '/rest/v1/rpc/submit_score', body: {
      'p_equity': equity.clamp(0.0, 100000000.0).toDouble(),
      'p_pnl_pct': pct.clamp(-100.0, 100000.0).toDouble(),
    });
  }

  Future<List<TopP>?> fetchTop() async {
    if (!await _ok()) return null;
    var r = await _raw('GET',
        '/rest/v1/profiles?select=id,name,equity,pnl_pct&score_at=not.is.null&banned=eq.false&order=equity.desc&limit=100');
    if (r != null && r.statusCode == 400) {
      r = await _raw('GET',
          '/rest/v1/profiles?select=id,name,equity,pnl_pct&score_at=not.is.null&order=equity.desc&limit=100');
    }
    if (r == null || r.statusCode != 200) return null;
    try {
      return [
        for (final e in (jsonDecode(r.body) as List))
          TopP(
              (e['id'] ?? '') as String,
              (e['name'] ?? 'Trader') as String,
              ((e['equity'] ?? 0) as num).toDouble(),
              ((e['pnl_pct'] ?? 0) as num).toDouble())
      ];
    } catch (_) {
      return null;
    }
  }

  // ---------- refer ----------

  Future<String> redeemReferral(String code) async {
    if (!await _ok()) return 'Pehle login karo';
    final r = await _raw('POST', '/rest/v1/rpc/redeem_referral',
        body: {'p_code': code.trim()});
    if (r == null || r.statusCode >= 300) return _err(r);
    try {
      return jsonDecode(r.body).toString();
    } catch (_) {
      return 'Kuch gadbad hui';
    }
  }

  // ---------- community ----------

  String postsErr = '';

  Future<List<CPost>?> fetchPosts() async {
    postsErr = '';
    if (!await _ok()) {
      postsErr = 'login';
      return null;
    }
    final r = await _raw('GET',
        '/rest/v1/posts?select=id,user_id,body,tag,created_at&order=created_at.desc&limit=60');
    if (r == null) {
      postsErr = 'internet';
      return null;
    }
    if (r.statusCode != 200) {
      postsErr = '${r.statusCode} ${_err(r)}';
      return null;
    }
    try {
      final rows = jsonDecode(r.body) as List;
      if (rows.isEmpty) return <CPost>[];
      final ids = [for (final e in rows) (e['id'] as num).toInt()];
      final uids = {for (final e in rows) '${e['user_id']}'}.toList();
      final names = <String, String>{};
      final likeCount = <int, int>{};
      final mine = <int>{};
      final rn = await _raw('GET',
          '/rest/v1/profiles?select=id,name&id=in.(${uids.join(',')})');
      if (rn != null && rn.statusCode == 200) {
        for (final e in (jsonDecode(rn.body) as List)) {
          names['${e['id']}'] = '${e['name'] ?? 'Trader'}';
        }
      }
      final rv = await _raw('GET',
          '/rest/v1/profiles?select=id&verified=eq.true&id=in.(${uids.join(',')})');
      if (rv != null && rv.statusCode == 200) {
        verifiedIds = {
          for (final e in (jsonDecode(rv.body) as List)) '${e['id']}'
        };
      }
      final rl = await _raw('GET',
          '/rest/v1/post_likes?select=post_id,user_id&post_id=in.(${ids.join(',')})');
      if (rl != null && rl.statusCode == 200) {
        for (final e in (jsonDecode(rl.body) as List)) {
          final pid = (e['post_id'] as num).toInt();
          likeCount[pid] = (likeCount[pid] ?? 0) + 1;
          if ('${e['user_id']}' == uid) mine.add(pid);
        }
      }
      final out = <CPost>[];
      for (final e in rows) {
        final id = (e['id'] as num).toInt();
        out.add(CPost(
            id,
            '${e['user_id'] ?? ''}',
            names['${e['user_id']}'] ?? 'Trader',
            '${e['body'] ?? ''}',
            '${e['tag'] ?? ''}',
            DateTime.parse(e['created_at'] as String).toLocal(),
            likeCount[id] ?? 0,
            mine.contains(id)));
      }
      return out;
    } catch (e) {
      postsErr = 'data ${e.runtimeType}';
      return null;
    }
  }

  Future<String?> sendPost(String body, String tag) async {
    if (!await _ok()) return 'Pehle login karo';
    final r = await _raw('POST', '/rest/v1/posts',
        body: {'body': body, 'tag': tag}, extra: {'Prefer': 'return=minimal'});
    if (r == null) return _err(r);
    if (r.statusCode >= 300) {
      if (r.body.contains('Thoda ruko')) return 'Thoda ruko, bahut jaldi post kar rahe ho';
      return _err(r);
    }
    return null;
  }

  Future<void> deletePost(int id) async {
    if (!await _ok()) return;
    await _raw('DELETE', '/rest/v1/posts?id=eq.$id');
  }

  Future<void> setLike(int id, bool like) async {
    if (!await _ok()) return;
    if (like) {
      await _raw('POST', '/rest/v1/post_likes',
          body: {'post_id': id}, extra: {'Prefer': 'return=minimal'});
    } else {
      await _raw('DELETE', '/rest/v1/post_likes?post_id=eq.$id&user_id=eq.$uid');
    }
  }
}

final cloud = Cloud();
