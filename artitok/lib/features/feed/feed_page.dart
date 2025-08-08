import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'comments_sheet.dart';

class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  final supabase = Supabase.instance.client;
  final PageController _verticalController = PageController();
  List<Map<String, dynamic>> _articles = [];
  bool _loading = true;
  int _page = 0;
  static const int _pageSize = 10;
  bool _fetchingMore = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() => _loading = true);
    final res = await supabase
        .from('articles')
        .select('id,title,author_id,created_at,author:profiles(id,username,avatar_url),slides(id,slide_index,content)')
        .order('created_at', ascending: false)
        .range(0, _pageSize - 1);
    setState(() {
      _articles = List<Map<String, dynamic>>.from(res);
      _loading = false;
      _page = 1;
    });
  }

  Future<void> _loadMore() async {
    if (_fetchingMore) return;
    setState(() => _fetchingMore = true);
    final from = _page * _pageSize;
    final to = from + _pageSize - 1;
    final res = await supabase
        .from('articles')
        .select('id,title,author_id,created_at,author:profiles(id,username,avatar_url),slides(id,slide_index,content)')
        .order('created_at', ascending: false)
        .range(from, to);
    setState(() {
      _articles.addAll(List<Map<String, dynamic>>.from(res));
      _page += 1;
      _fetchingMore = false;
    });
  }

  @override
  void dispose() {
    _verticalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: PageView.builder(
        scrollDirection: Axis.vertical,
        controller: _verticalController,
        onPageChanged: (index) {
          if (index >= _articles.length - 3) {
            _loadMore();
          }
        },
        itemCount: _articles.length,
        itemBuilder: (context, index) {
          final article = _articles[index];
          return ArticleView(article: article);
        },
      ),
    );
  }
}

class ArticleView extends StatefulWidget {
  const ArticleView({super.key, required this.article});
  final Map<String, dynamic> article;

  @override
  State<ArticleView> createState() => _ArticleViewState();
}

class _ArticleViewState extends State<ArticleView> {
  final supabase = Supabase.instance.client;
  late final PageController _horizontalController;
  bool _liked = false;
  int _likesCount = 0;

  @override
  void initState() {
    super.initState();
    _horizontalController = PageController();
    _loadLikeState();
  }

  Future<void> _loadLikeState() async {
    final userId = supabase.auth.currentUser!.id;
    final articleId = widget.article['id'] as int;

    final list = await supabase
        .from('likes')
        .select('id')
        .eq('article_id', articleId);
    setState(() => _likesCount = (list as List).length);

    final like = await supabase
        .from('likes')
        .select('id')
        .eq('article_id', articleId)
        .eq('user_id', userId)
        .maybeSingle();
    setState(() => _liked = like != null);
  }

  Future<void> _toggleLike() async {
    final userId = supabase.auth.currentUser!.id;
    final articleId = widget.article['id'] as int;
    if (_liked) {
      await supabase.from('likes').delete().match({'article_id': articleId, 'user_id': userId});
      setState(() {
        _liked = false;
        _likesCount = (_likesCount - 1).clamp(0, 1 << 31);
      });
    } else {
      await supabase.from('likes').upsert({'article_id': articleId, 'user_id': userId});
      setState(() {
        _liked = true;
        _likesCount += 1;
      });
    }
  }

  Future<void> _openComments() async {
    final articleId = widget.article['id'] as int;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (_) => CommentsSheet(articleId: articleId),
    );
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    final slides = (article['slides'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    slides.sort((a, b) => (a['slide_index'] as int).compareTo(b['slide_index'] as int));
    final author = article['author'] as Map<String, dynamic>?;

    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: Colors.black),
        PageView.builder(
          controller: _horizontalController,
          scrollDirection: Axis.horizontal,
          itemCount: slides.length,
          itemBuilder: (context, index) {
            final slide = slides[index];
            final content = slide['content'] as String? ?? '';
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 48),
              child: SingleChildScrollView(
                child: Text(
                  content,
                  style: const TextStyle(fontSize: 18, height: 1.4),
                ),
              ),
            );
          },
        ),
        Positioned(
          left: 16,
          bottom: 24,
          right: 80,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(article['title'] ?? '', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (author != null)
                Row(
                  children: [
                    CircleAvatar(radius: 16, backgroundImage: author['avatar_url'] != null ? NetworkImage(author['avatar_url']) : null),
                    const SizedBox(width: 8),
                    Text('@${author['username'] ?? 'autor'}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Text(timeago.format(DateTime.parse(article['created_at'] as String))),
                  ],
                ),
            ],
          ),
        ),
        Positioned(
          right: 16,
          bottom: 24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: _toggleLike,
                icon: Icon(_liked ? Icons.favorite : Icons.favorite_border, color: _liked ? Colors.pinkAccent : Colors.white),
              ),
              Text('$_likesCount'),
              const SizedBox(height: 8),
              IconButton(
                onPressed: _openComments,
                icon: const Icon(Icons.comment_outlined),
              ),
              const SizedBox(height: 8),
              IconButton(
                onPressed: () {
                  // Share via system share sheet could include deep link to article
                  // Placeholder; integrate share_plus if desired.
                },
                icon: const Icon(Icons.share),
              ),
            ],
          ),
        )
      ],
    );
  }
}