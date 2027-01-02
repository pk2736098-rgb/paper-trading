import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'cloud.dart';

const _bg = Color(0xFF070B14);
const _card = Color(0xFF101830);
const _line = Color(0xFF22305A);
const _blue = Color(0xFF3B82F6);

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 4,
        child: Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: _bg,
            title: const Text('Admin panel'),
            bottom: const TabBar(
              isScrollable: true,
              indicatorColor: _blue,
              tabs: [
                Tab(text: 'Reports'),
                Tab(text: 'Users'),
                Tab(text: 'Posts'),
                Tab(text: 'Announce'),
              ],
            ),
          ),
          body: const TabBarView(children: [
            _ReportsTab(),
            _UsersTab(),
            _PostsTab(),
            _AnnounceTab(),
          ]),
        ),
      );
}

void _snack(BuildContext c, String t) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

// ---------------- Reports ----------------

class _ReportsTab extends StatefulWidget {
  const _ReportsTab();
  @override
  State<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<_ReportsTab> {
  Map<String, dynamic>? ov;
  bool loading = true, failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final r = await cloud.adminOverview();
    if (!mounted) return;
    setState(() {
      ov = r;
      failed = r == null;
      loading = false;
    });
  }

  int _n(String k) => ((ov?[k] ?? 0) as num).toInt();

  Widget _stat(String t, String v, IconData i) => Container(
        width: 150,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, color: _blue, size: 22),
          const SizedBox(height: 10),
          Text(v,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          Text(t, style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
        ]),
      );

  Future<void> _export() async {
    final users = await cloud.adminUsers('');
    if (users == null) {
      if (mounted) _snack(context, 'Report nahi ban paya');
      return;
    }
    final b = StringBuffer('name,ref_code,ref_count,balance,joined,blocked,verified\n');
    for (final u in users) {
      final nm = '${u['name']}'.replaceAll(',', ' ');
      b.writeln(
          '$nm,${u['ref_code']},${u['ref_count']},${u['equity']},${'${u['created_at']}'.split('T').first},${u['banned']},${u['verified']}');
    }
    final sum =
        'Paper Trading Pro Max report\nUsers: ${_n('users')} | New today: ${_n('new_today')} | New 7d: ${_n('new_7d')}\nPosts: ${_n('posts')} | Posts today: ${_n('posts_today')} | Blocked: ${_n('banned')}\n\n';
    await Share.share('$sum$b', subject: 'Paper Trading Pro Max report');
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (failed) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Report nahi aayi. Admin SQL chalaya hai?',
            style: TextStyle(color: Colors.grey)),
        TextButton(onPressed: _load, child: const Text('Dobara try karo')),
      ]));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 12, runSpacing: 12, children: [
          _stat('Total users', '${_n('users')}', Icons.people_alt_outlined),
          _stat('New today', '${_n('new_today')}', Icons.today_outlined),
          _stat('New (7 days)', '${_n('new_7d')}', Icons.date_range_outlined),
          _stat('Via referral', '${_n('referred')}', Icons.group_add_outlined),
          _stat('Posts', '${_n('posts')}', Icons.forum_outlined),
          _stat('Posts today', '${_n('posts_today')}', Icons.chat_outlined),
          _stat('Blocked', '${_n('banned')}', Icons.block_outlined),
          _stat('Top balance', '\$${_n('top_equity')}',
              Icons.emoji_events_outlined),
        ]),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26))),
            onPressed: _export,
            icon: const Icon(Icons.download_rounded),
            label: const Text('Export report',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}

// ---------------- Users ----------------

class _UsersTab extends StatefulWidget {
  const _UsersTab();
  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  final q = TextEditingController();
  List<Map<String, dynamic>> rows = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final r = await cloud.adminUsers(q.text.trim());
    if (!mounted) return;
    setState(() {
      rows = r ?? [];
      loading = false;
    });
  }

  Future<void> _ban(Map<String, dynamic> u) async {
    final now = u['banned'] == true;
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(now ? 'Unblock user?' : 'Block user?'),
              content: Text(now
                  ? '${u['name']} wapas post aur rank me aa sakega.'
                  : '${u['name']} post, like aur rank nahi kar payega aur leaderboard se hat jayega.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Cancel')),
                TextButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(now ? 'Unblock' : 'Block')),
              ],
            ));
    if (ok != true) return;
    final e = await cloud.adminCall(
        'admin_set_banned', {'p_id': u['id'], 'p_banned': !now});
    if (!mounted) return;
    if (e != null) _snack(context, e);
    _load();
  }

  Future<void> _verify(Map<String, dynamic> u) async {
    final e = await cloud.adminCall('admin_set_verified',
        {'p_id': u['id'], 'p_verified': u['verified'] != true});
    if (!mounted) return;
    if (e != null) _snack(context, e);
    _load();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: q,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Naam ya refer code se dhoondo',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: _card,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(
                      child: Text('Koi user nahi mila',
                          style: TextStyle(color: Colors.grey)))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                      itemCount: rows.length,
                      itemBuilder: (_, i) {
                        final u = rows[i];
                        final banned = u['banned'] == true;
                        final ver = u['verified'] == true;
                        final nm = '${u['name']}';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: _card,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _line)),
                          child: Row(children: [
                            CircleAvatar(
                                backgroundColor: const Color(0xFF3B5BDB),
                                child: Text(
                                    nm.isEmpty ? '?' : nm[0].toUpperCase())),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                              Row(children: [
                                Flexible(
                                    child: Text(nm,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700))),
                                if (ver)
                                  const Padding(
                                      padding: EdgeInsets.only(left: 5),
                                      child: Icon(Icons.verified,
                                          size: 15, color: _blue)),
                                if (banned)
                                  const Padding(
                                      padding: EdgeInsets.only(left: 6),
                                      child: Text('BLOCKED',
                                          style: TextStyle(
                                              color: Color(0xFFEF4444),
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800))),
                              ]),
                              Text(
                                  '${u['ref_code']} · \$${((u['equity'] ?? 0) as num).toStringAsFixed(0)} · ${'${u['created_at']}'.split('T').first}',
                                  style: const TextStyle(
                                      color: Colors.grey, fontSize: 12)),
                            ])),
                            IconButton(
                                tooltip: 'Verify',
                                onPressed: () => _verify(u),
                                icon: Icon(
                                    ver
                                        ? Icons.verified
                                        : Icons.verified_outlined,
                                    color: ver ? _blue : Colors.grey)),
                            IconButton(
                                tooltip: 'Block',
                                onPressed: () => _ban(u),
                                icon: Icon(Icons.block,
                                    color: banned
                                        ? const Color(0xFFEF4444)
                                        : Colors.grey)),
                          ]),
                        );
                      }),
        ),
      ]);
}

// ---------------- Posts ----------------

class _PostsTab extends StatefulWidget {
  const _PostsTab();
  @override
  State<_PostsTab> createState() => _PostsTabState();
}

class _PostsTabState extends State<_PostsTab> {
  List<CPost> posts = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final r = await cloud.fetchPosts();
    if (!mounted) return;
    setState(() {
      posts = r ?? [];
      loading = false;
    });
  }

  Future<void> _del(CPost p) async {
    final e = await cloud.adminCall('admin_delete_post', {'p_id': p.id});
    if (!mounted) return;
    if (e != null) {
      _snack(context, e);
    } else {
      setState(() => posts.remove(p));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (posts.isEmpty) {
      return const Center(
          child: Text('Koi post nahi', style: TextStyle(color: Colors.grey)));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: posts.length,
          itemBuilder: (_, i) {
            final p = posts[i];
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 12),
              decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _line)),
              child: Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                  Text(p.who,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(p.body),
                ])),
                IconButton(
                    onPressed: () => _del(p),
                    icon: const Icon(Icons.delete_outline,
                        color: Color(0xFFEF4444))),
              ]),
            );
          }),
    );
  }
}

// ---------------- Announce ----------------

class _AnnounceTab extends StatefulWidget {
  const _AnnounceTab();
  @override
  State<_AnnounceTab> createState() => _AnnounceTabState();
}

class _AnnounceTabState extends State<_AnnounceTab> {
  final t = TextEditingController(), b = TextEditingController();
  Map<String, dynamic>? cur;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    t.dispose();
    b.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final a = await cloud.fetchAnnouncement();
    if (mounted) setState(() => cur = a);
  }

  Future<void> _publish() async {
    if (t.text.trim().isEmpty || b.text.trim().isEmpty) {
      _snack(context, 'Title aur message dono likho');
      return;
    }
    setState(() => busy = true);
    final e = await cloud.adminCall(
        'admin_announce', {'p_title': t.text.trim(), 'p_body': b.text.trim()});
    if (!mounted) return;
    setState(() => busy = false);
    if (e != null) {
      _snack(context, e);
      return;
    }
    t.clear();
    b.clear();
    _snack(context, 'Announcement live ho gayi. Users ko app kholne par dikhegi.');
    _load();
  }

  Future<void> _remove() async {
    final e = await cloud.adminCall('admin_clear_announce', {});
    if (!mounted) return;
    if (e != null) _snack(context, e);
    _load();
  }

  InputDecoration _dec(String h) => InputDecoration(
      hintText: h,
      filled: true,
      fillColor: _card,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none));

  @override
  Widget build(BuildContext context) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (cur != null)
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF5C84C))),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Abhi live',
                          style: TextStyle(
                              color: Color(0xFFF5C84C),
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text('${cur!['title']}',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('${cur!['body']}'),
                      Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                              onPressed: _remove,
                              child: const Text('Hatao'))),
                    ]),
              ),
            const Text('Nayi announcement',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 10),
            TextField(controller: t, maxLength: 60, decoration: _dec('Title (jaise: New Year Offer)')),
            const SizedBox(height: 6),
            TextField(
                controller: b,
                maxLength: 300,
                maxLines: 4,
                decoration: _dec('Message')),
            const SizedBox(height: 10),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26))),
                onPressed: busy ? null : _publish,
                child: Text(busy ? 'Bhej raha hai...' : 'Publish',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
                'Naya publish karne par purani hat jati hai. Har user ko app kholne par ek baar popup dikhega.',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ]);
}
