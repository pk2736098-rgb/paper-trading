import 'dart:async';
import 'package:flutter/material.dart';
import 'common.dart';
import 'cloud.dart';
import 'watch.dart' show box;
import 'composer.dart';
import 'skeleton.dart';

String _ago(DateTime t) {
  final m = DateTime.now().difference(t).inMinutes;
  if (m < 1) return 'abhi';
  if (m < 60) return '$m min pehle';
  final h = m ~/ 60;
  if (h < 24) return '$h ghante pehle';
  return '${h ~/ 24} din pehle';
}

class SocialStore extends ChangeNotifier {
  List<CPost> posts = [];
  bool loading = false, failed = false;

  Future<void> refresh() async {
    if (!cloud.on) {
      posts = [];
      failed = false;
      notifyListeners();
      return;
    }
    loading = true;
    notifyListeners();
    final r = await cloud.fetchPosts();
    loading = false;
    if (r == null) {
      failed = true;
    } else {
      failed = false;
      posts = r;
    }
    notifyListeners();
  }

  Future<String?> send(String text, String tag) async {
    final e = await cloud.sendPost(text, tag);
    if (e == null) await refresh();
    return e;
  }

  Future<void> like(CPost p) async {
    p.liked = !p.liked;
    p.likes += p.liked ? 1 : -1;
    notifyListeners();
    await cloud.setLike(p.id, p.liked);
  }

  Future<void> remove(CPost p) async {
    posts.remove(p);
    notifyListeners();
    await cloud.deletePost(p.id);
  }
}

final social = SocialStore();

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});
  @override
  State<CommunityPage> createState() => _CommunityState();
}

class _CommunityState extends State<CommunityPage> {
  Timer? t;
  int shown = 20;

  @override
  void initState() {
    super.initState();
    social.refresh();
    t = Timer.periodic(const Duration(seconds: 30), (_) => social.refresh());
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  Widget _card(CPost p) {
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
                  p.uid == cloud.uid ? const Color(0xFF2B4FB8) : const Color(0xFF3B5BDB),
              child: Text(p.who.isEmpty ? '?' : p.who.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold))),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  Flexible(
                      child: Text(p.who,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700))),
                  if (cloud.verifiedIds.contains(p.uid))
                    const Padding(
                        padding: EdgeInsets.only(left: 5),
                        child: Icon(Icons.verified,
                            size: 16, color: Color(0xFF3B82F6))),
                ]),
                Text(_ago(p.at),
                    style: const TextStyle(color: Colors.grey, fontSize: 11.5)),
              ])),
          if (p.uid == cloud.uid)
            IconButton(
                onPressed: () => social.remove(p),
                icon: const Icon(Icons.delete_outline, size: 20, color: Colors.grey)),
        ]),
        const SizedBox(height: 10),
        Text(p.body, style: const TextStyle(fontSize: 14.5)),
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
            Icon(p.liked ? Icons.favorite : Icons.favorite_border,
                size: 18, color: p.liked ? const Color(0xFFFF5A5F) : Colors.grey),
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
          listenable: Listenable.merge([social, cloud]),
          builder: (context, _) {
            if (!cloud.on) {
              return const Center(
                  child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'Community ke liye online login zaruri hai.\nProfile me Logout karke dobara Login ya Sign up karo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 15))));
            }
            final posts = social.posts;
            return Column(children: [
              const PostComposer(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: social.refresh,
                  child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      children: [
                        if (social.failed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                                'Naya data nahi aaya (${cloud.postsErr}). Neeche kheench kar refresh karo.',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                          ),
                        if (posts.isEmpty && !social.loading && !social.failed)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 30),
                            child: Center(
                                child: Text('Abhi koi post nahi. Pehli post aap karo!',
                                    style: TextStyle(color: Colors.grey))),
                          ),
                        if (posts.isEmpty && social.loading)
                          const SizedBox(
                              height: 420,
                              child: SkeletonList(count: 4, height: 110)),
                        for (final p in posts.take(shown)) _card(p),
                        if (posts.length > shown)
                          Center(
                            child: TextButton(
                                onPressed: () => setState(() => shown += 20),
                                child: const Text('Aur dikhao')),
                          ),
                      ]),
                ),
              ),
            ]);
          },
        ),
      );
}
