import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommentsSheet extends StatefulWidget {
  const CommentsSheet({super.key, required this.articleId});
  final int articleId;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final supabase = Supabase.instance.client;
  final TextEditingController _controller = TextEditingController();
  List<Map<String, dynamic>> _comments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await supabase
        .from('comments')
        .select('id,content,created_at,author:profiles(id,username,avatar_url)')
        .eq('article_id', widget.articleId)
        .order('created_at');
    setState(() {
      _comments = List<Map<String, dynamic>>.from(res);
      _loading = false;
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final userId = supabase.auth.currentUser!.id;
    await supabase.from('comments').insert({'article_id': widget.articleId, 'user_id': userId, 'content': text});
    _controller.clear();
    await _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(width: 48, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 8),
              const Text('Komentarze', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Divider(height: 16),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                        itemCount: _comments.length,
                        itemBuilder: (context, index) {
                          final c = _comments[index];
                          final author = c['author'] as Map<String, dynamic>?;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundImage: author != null && author['avatar_url'] != null
                                  ? NetworkImage(author['avatar_url'])
                                  : null,
                              child: author == null || author['avatar_url'] == null ? const Icon(Icons.person) : null,
                            ),
                            title: Text(author != null ? '@${author['username']}' : 'użytkownik'),
                            subtitle: Text(c['content'] as String? ?? ''),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        decoration: const InputDecoration(hintText: 'Dodaj komentarz...'),
                      ),
                    ),
                    IconButton(onPressed: _send, icon: const Icon(Icons.send))
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}