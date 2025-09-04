import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:my_breach_app/features/posts/data/posts_api.dart';
import 'package:my_breach_app/features/posts/models/post_entity.dart';
import 'package:my_breach_app/features/posts/models/category_entity.dart';
import 'package:dio/dio.dart';

class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({Key? key}) : super(key: key);

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage>
    with SingleTickerProviderStateMixin {
  final PostsApi _api = PostsApi();
  List<PostEntity> _allPosts = [];
  List<CategoryEntity> _categories = [];
  bool _loading = true;
  String? _error;


  int _selectedCategoryId = 0; 
  late TabController _tabController;

  static const Color kAccent = Color(0xFF8310F9);

  final TextEditingController _subscribeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _subscribeController.dispose();
    super.dispose();
  }

  String _extractErrorMessage(Object e) {
    if (e is DioException) {
      final resp = e.response;
      if (resp != null && resp.data != null) {
        final data = resp.data;
        if (data is Map) {
          if (data['message'] != null) return data['message'].toString();
          if (data['error'] != null) return data['error'].toString();
        } else if (data is String) {
          return data;
        }
      }
      return e.message ?? e.toString();
    }
    return e.toString();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final posts = await _api.fetchPosts(limit: 50);
      final cats = await _api.fetchCategories();
      cats.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      setState(() {
        _allPosts = posts;
        _categories = cats;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = _extractErrorMessage(e);
      });
    }
  }

  List<PostEntity> get _recentPosts {
    final p = List<PostEntity>.from(_allPosts);
    p.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _applyCategoryFilter(p);
  }

  List<PostEntity> get _featuredPosts {
    final withSeries = _allPosts.where((p) => p.series != null).toList();
    if (withSeries.isNotEmpty) return _applyCategoryFilter(withSeries);
    return _applyCategoryFilter(_allPosts.take(6).toList());
  }

  List<PostEntity> get _popularPosts => _recentPosts; // fallback

  List<PostEntity> _applyCategoryFilter(List<PostEntity> list) {
    if (_selectedCategoryId == 0) return list;
    return list.where((p) => p.category?.id == _selectedCategoryId).toList();
  }

  Widget _imageOrPlaceholder(String? url,
      {double height = 120, double width = 160, BoxFit fit = BoxFit.cover}) {
    if (url == null || url.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: Colors.grey.shade200,
        child: const Icon(Icons.article, color: Colors.white70, size: 36),
      );
    }
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) =>
          Container(width: width, height: height, color: Colors.grey.shade200),
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          width: width,
          height: height,
          alignment: Alignment.center,
          child: const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2)),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final double logoHeight = w <= 360 ? 20 : (w <= 480 ? 24 : 28);
    final double logoWidth = logoHeight * 3.5; 

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => context.go('/home'),
              child: SizedBox(
                height: logoHeight,
                width: logoWidth,
                child: Image.asset(
                  'assets/images/logo_small.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Text(
                      'BREACH',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: const Color(0xFF6B2BFF),
                            fontWeight: FontWeight.bold,
                            fontSize: logoHeight * 0.9,
                          ),
                    );
                  },
                  semanticLabel: 'Breach logo',
                ),
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => context.go('/login'),
              style: TextButton.styleFrom(foregroundColor: Colors.black),
              child: const Text('Log in'),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => context.go('/register'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              child: const Text('Join Breach',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, double maxWidth,
      {double mascotScale = 1.0}) {
    final isNarrow = maxWidth < 700;
    final headlineStyle = Theme.of(context).textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.3,
            ) ??
        const TextStyle(fontSize: 38, fontWeight: FontWeight.w800);

    final textColumn =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // headline
      Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'Find\n'),
            TextSpan(
                text: 'Great\n',
                style: TextStyle(color: kAccent, fontWeight: FontWeight.w900)),
            const TextSpan(text: 'Ideas'),
          ],
        ),
        style: headlineStyle,
      ),
      const SizedBox(height: 12),
      const Text(
        'Subscribe to your favourite creators and thinkers. '
        'Support work that matters — long reads, small notes or research.',
        style: TextStyle(fontSize: 15, color: Colors.black87),
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          ElevatedButton(
            onPressed: () => context.go('/register'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kAccent,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text(
              'Join Breach',
              style: TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: () => context.go('/about'),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.grey.shade300),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            ),
            child: const Text('Learn more'),
          ),
        ],
      ),
      const SizedBox(height: 16),
    ]);

    final mascot = SizedBox(
      width: isNarrow ? double.infinity : 300 * mascotScale,
      height: isNarrow ? 220 * mascotScale : 300 * mascotScale,
      child: Center(
          child: Image.asset('assets/images/hero_beaver.png',
              fit: BoxFit.contain, semanticLabel: 'Breach mascot')),
    );

    if (isNarrow) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        textColumn,
        const SizedBox(height: 18),
        mascot,
      ]);
    } else {
      return Row(children: [
        Expanded(child: textColumn),
        const SizedBox(width: 20),
        mascot,
      ]);
    }
  }

  Widget _topPicksCard(BuildContext context, PostEntity? top) {
    if (top == null) {
      return Container(
        height: 180,
        decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12)),
        alignment: Alignment.center,
        child: const Text('No top pick'),
      );
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => context.go('/home/post/${top.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(builder: (context, box) {
            final narrow = box.maxWidth < 420;
            return narrow
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: _imageOrPlaceholder(top.imageUrl,
                              width: box.maxWidth, height: 160)),
                      const SizedBox(height: 12),
                      Text(top.title,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text((top.content ?? '').replaceAll('\n', ' ').trim(),
                          maxLines: 3, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Text(
                          '${top.author.name} • ${top.createdAt.day} ${_monthName(top.createdAt.month)} ${top.createdAt.year}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54)),
                    ],
                  )
                : Row(
                    children: [
                      ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: _imageOrPlaceholder(top.imageUrl,
                              width: 260, height: 150)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(top.title,
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Text(
                                  (top.content ?? '')
                                      .replaceAll('\n', ' ')
                                      .trim(),
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 12),
                              Text(
                                  '${top.author.name} • ${top.createdAt.day} ${_monthName(top.createdAt.month)} ${top.createdAt.year}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black54)),
                            ]),
                      ),
                    ],
                  );
          }),
        ),
      ),
    );
  }

  static String _monthName(int m) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[(m - 1).clamp(0, 11)];
  }

  Widget _buildPostList(List<PostEntity> posts) {
    if (posts.isEmpty) return const Center(child: Text('No posts yet.'));
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
      itemCount: posts.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 12, color: Colors.transparent),
      itemBuilder: (context, index) => _buildPostItem(posts[index]),
      shrinkWrap: true,
    );
  }

  Widget _buildPostItem(PostEntity p) {
    final title = p.title.isNotEmpty ? p.title : 'Untitled';
    final excerpt = (p.content ?? '').replaceAll('\n', ' ').trim();
    final short =
        excerpt.length > 120 ? '${excerpt.substring(0, 120)}…' : excerpt;
    return InkWell(
      onTap: () => context.go('/home/post/${p.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        child: Row(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _imageOrPlaceholder(p.imageUrl, height: 84, width: 120)),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(short,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              Row(children: [
                if (p.author.name.isNotEmpty)
                  Text(p.author.name.split(' ')[0],
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black54)),
                const Text('•', style: TextStyle(color: Colors.black26)),
                Text(
                    '${p.createdAt.day} ${_monthName(p.createdAt.month)} ${p.createdAt.year}',
                    style:
                        const TextStyle(fontSize: 12, color: Colors.black54)),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _buildCategories() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Categories',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Discover content from topics you care about',
            style: TextStyle(fontSize: 13, color: Colors.black54),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              itemCount: _categories.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final bool isAll = index == 0;
                final int catId =
                    isAll ? 0 : _categories[index - 1].id;
                final String label =
                    isAll ? 'All' : (_categories[index - 1].name ?? 'Unknown');
                final String? rawIcon =
                    isAll ? null : _categories[index - 1].icon;
                final bool selected = _selectedCategoryId == catId;

      
                Widget buildAvatar() {
                  if (isAll) {
                    return CircleAvatar(
                      radius: 16,
                      backgroundColor:
                          selected ? kAccent : Colors.grey.shade100,
                      child: Text('🌐', style: const TextStyle(fontSize: 14)),
                    );
                  }

                  if (rawIcon == null || rawIcon.trim().isEmpty) {
                    return CircleAvatar(
                      radius: 16,
                      backgroundColor: selected
                          ? kAccent.withOpacity(0.14)
                          : Colors.grey.shade100,
                      child: Icon(Icons.label,
                          size: 16,
                          color: selected ? Colors.white : Colors.black54),
                    );
                  }

                  final icon = rawIcon.trim();

     
                  if (icon.startsWith('http')) {
                    return CircleAvatar(
                      radius: 16,
                      backgroundColor: selected
                          ? kAccent.withOpacity(0.14)
                          : Colors.grey.shade100,
                      backgroundImage: NetworkImage(icon),
                    );
                  }

       
                  if (icon.contains('assets/') ||
                      icon.contains('.png') ||
                      icon.contains('.jpg') ||
                      icon.endsWith('.svg')) {
                    return CircleAvatar(
                      radius: 16,
                      backgroundColor: selected
                          ? kAccent.withOpacity(0.14)
                          : Colors.grey.shade100,
                      child: ClipOval(
                        child: Image.asset(
                          icon,
                          width: 28,
                          height: 28,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    );
                  }


                  return CircleAvatar(
                    radius: 16,
                    backgroundColor: selected
                        ? kAccent.withOpacity(0.14)
                        : Colors.grey.shade100,
                    child: Text(icon, style: const TextStyle(fontSize: 14)),
                  );
                }

                return ChoiceChip(
                  avatar: buildAvatar(),
                  label: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : Colors.black87,
                    ),
                  ),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategoryId = (selected || isAll) ? 0 : catId;
                    });
                  },
                  selectedColor: kAccent,
                  backgroundColor: Colors.white,
                  side: BorderSide(color: Colors.grey.shade300),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          if (_loading) return const Center(child: CircularProgressIndicator());
          if (_error != null) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Error: $_error', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _loadData, child: const Text('Retry'))
              ]),
            );
          }

          final maxW = constraints.maxWidth;
          final topPick = _allPosts.isNotEmpty ? _allPosts.first : null;


          final heroHeight = constraints.maxHeight;

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
        
                SizedBox(
                  height: heroHeight,
                  child: Stack(
                    children: [
           
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                kAccent.withOpacity(0.12),
                                Colors.white,
                              ],
                            ),
                          ),
                        ),
                      ),

                  
                      Positioned(
                        right: -80,
                        top: -60,
                        child: Transform.rotate(
                          angle: -pi / 12,
                          child: Container(
                            width: 260,
                            height: 260,
                            decoration: BoxDecoration(
                                color: kAccent.withOpacity(0.06),
                                borderRadius: BorderRadius.circular(36)),
                          ),
                        ),
                      ),

        
                      Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: _buildTopBar(context)),

                      Positioned.fill(
                        top: 100,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10.0),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: 1100),
                              child: Card(
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                                child: Padding(
                                  padding: const EdgeInsets.all(22.0),
                                  child: _buildHeader(context, maxW,
                                      mascotScale: 1.05),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      Positioned(
                        bottom: 16,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black12,
                                      blurRadius: 8,
                                      offset: Offset(0, 3))
                                ]),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              child: Icon(Icons.keyboard_arrow_down, size: 28),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),


                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20.0, vertical: 22),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Features',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 14),
                        LayoutBuilder(builder: (context, box) {
                          final twoCol = box.maxWidth > 760;
                          return Wrap(
                            spacing: 16,
                            runSpacing: 16,
                            children: [
                              SizedBox(
                                width: twoCol
                                    ? (box.maxWidth - 16) / 3
                                    : box.maxWidth,
                                child: _featureCard(
                                    title: 'Discover ideas',
                                    subtitle:
                                        'Curated longreads, essays, and notes from creators you’ll love.'),
                              ),
                              SizedBox(
                                width: twoCol
                                    ? (box.maxWidth - 16) / 3
                                    : box.maxWidth,
                                child: _featureCard(
                                    title: 'Subscribe & Support',
                                    subtitle:
                                        'Flexible subscriptions so you can support creators directly.'),
                              ),
                              SizedBox(
                                width: twoCol
                                    ? (box.maxWidth - 16) / 3
                                    : box.maxWidth,
                                child: _featureCard(
                                    title: 'Join the community',
                                    subtitle:
                                        'Follow creators, comment, and co-create with thinkers and builders.'),
                              ),
                            ],
                          );
                        }),
                        const SizedBox(height: 26),

            
                        const Text('Featured',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        _topPicksCard(context, topPick),
                        const SizedBox(height: 12),

       
                        TabBar(
                            controller: _tabController,
                            labelColor: Colors.black,
                            indicatorColor: kAccent,
                            tabs: const [
                              Tab(text: 'Featured'),
                              Tab(text: 'Popular'),
                              Tab(text: 'Recent'),
                            ]),
                        SizedBox(
               
                          height: min(
                              420, MediaQuery.of(context).size.height * 0.6),
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: _buildPostList(_featuredPosts)),
                              Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: _buildPostList(_popularPosts)),
                              Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: _buildPostList(_recentPosts)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        _buildCategories(),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _featureCard({required String title, required String subtitle}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Row(children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
                color: kAccent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10)),
            child:
                Center(child: Icon(Icons.lightbulb, color: kAccent, size: 26)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(subtitle, style: const TextStyle(color: Colors.black87)),
            ]),
          ),
        ]),
      ),
    );
  }
}
