import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.userId});
  final String userId;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final supabase = Supabase.instance.client;
  Map<String, dynamic>? _profile;
  bool _loading = true;
  bool _following = false;
  int _followers = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await supabase.from('profiles').select('id,username,avatar_url,bio').eq('id', widget.userId).maybeSingle();
    final list = await supabase
        .from('follows')
        .select('id')
        .eq('followed_id', widget.userId);
    final me = supabase.auth.currentUser!.id;
    final isFollowing = await supabase
        .from('follows')
        .select('id')
        .eq('follower_id', me)
        .eq('followed_id', widget.userId)
        .maybeSingle();
    setState(() {
      _profile = res;
      _followers = (list as List).length;
      _following = isFollowing != null;
      _loading = false;
    });
  }

  Future<void> _toggleFollow() async {
    final me = supabase.auth.currentUser!.id;
    if (_following) {
      await supabase.from('follows').delete().match({'follower_id': me, 'followed_id': widget.userId});
      setState(() {
        _following = false;
        _followers = (_followers - 1).clamp(0, 1 << 31);
      });
    } else {
      await supabase.from('follows').upsert({'follower_id': me, 'followed_id': widget.userId});
      setState(() {
        _following = true;
        _followers += 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final me = supabase.auth.currentUser!.id;
    final isMe = me == widget.userId;
    final p = _profile;

    return Scaffold(
      appBar: AppBar(
        title: Text(p?['username'] ?? 'Profil'),
        actions: [
          if (isMe)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => supabase.auth.signOut(),
            )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundImage: p?['avatar_url'] != null ? NetworkImage(p!['avatar_url']) : null,
                  child: p?['avatar_url'] == null ? const Icon(Icons.person) : null,
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('@${p?['username'] ?? 'użytkownik'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('Obserwujący: $_followers'),
                  ],
                ),
                const Spacer(),
                if (!isMe)
                  FilledButton(
                    onPressed: _toggleFollow,
                    child: Text(_following ? 'Obserwujesz' : 'Obserwuj'),
                  )
              ],
            ),
            const SizedBox(height: 12),
            if (p?['bio'] != null) Text(p!['bio']),
            const SizedBox(height: 24),
            const Text('Artykuły', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: supabase
                    .from('articles')
                    .select('id,title,created_at')
                    .eq('author_id', widget.userId)
                    .order('created_at', ascending: false),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final items = snapshot.data!;
                  if (items.isEmpty) return const Center(child: Text('Brak artykułów'));
                  return ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final a = items[index];
                      return ListTile(
                        title: Text(a['title'] ?? ''),
                        subtitle: Text(DateTime.parse(a['created_at']).toLocal().toString()),
                      );
                    },
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}