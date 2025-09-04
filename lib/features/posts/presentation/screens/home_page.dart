// lib/features/posts/presentation/home_page.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:my_breach_app/core/widgets/core_bottom_nav.dart';
import 'package:my_breach_app/core/network/dio_client.dart';
import 'package:my_breach_app/core/network/websocket_service.dart';

import 'package:my_breach_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:my_breach_app/features/posts/data/posts_api.dart';
import 'package:my_breach_app/features/posts/models/category_entity.dart';
import 'package:my_breach_app/features/posts/models/post_entity.dart';
import 'package:my_breach_app/features/posts/presentation/screens/_streams_panel.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {
  final PostsApi _api = PostsApi();
  final WebsocketService _ws = WebsocketService();

  List<PostEntity> _allPosts = [];
  List<CategoryEntity> _categories = [];
  List<CategoryEntity> _userInterests = [];
  bool _loading = true;
  String? _error;

  late TabController _tabController;
  int _selectedCategoryId = 0;

  bool _showInterestsPanel = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _ws.disconnect();
    _tabController.dispose();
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

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final auth = ref.read(authProvider);
      final userId = auth.userId;

      if (auth.isAuthenticated && userId != null) {
        unawaited(_loadUserInterests(userId));

        final posts = await _api.fetchPostsByInterests(userId, limit: 40);
        final cats = await _api.fetchCategories();
        cats.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

        if (!mounted) return;
        setState(() {
          _allPosts = posts;
          _categories = cats;
          _loading = false;
        });

     
        await _ws.connect();
      } else {
     
        final posts = await _api.fetchPosts(limit: 40);
        final cats = await _api.fetchCategories();
        cats.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

        if (!mounted) return;
        setState(() {
          _allPosts = posts;
          _categories = cats;
          _loading = false;
          _userInterests = [];
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _extractErrorMessage(e);
      });
    }
  }

  
  Future<void> _loadUserInterests(int userId) async {
    try {
      final resp = await dioClient.get('/api/users/$userId/interests');
      if (resp.statusCode != null &&
          resp.statusCode! >= 200 &&
          resp.statusCode! < 300) {
        final data = resp.data;
        if (data is List) {
          final List<CategoryEntity> list = [];
          for (final item in data) {
            if (item is Map &&
                item['category'] != null &&
                item['category'] is Map) {
              list.add(CategoryEntity.fromJson(
                  Map<String, dynamic>.from(item['category'])));
            } else if (item is Map && item['categoryId'] != null) {
              final id = int.parse(item['categoryId'].toString());
              list.add(CategoryEntity(id: id, name: 'Category $id', icon: ''));
            }
          }
          if (!mounted) return;
          setState(() => _userInterests = list);
        }
      } else {

      }
    } catch (e) {

      print('Could not fetch user interests: $e');
    }
  }


  List<PostEntity> _recent() {
    final copy = List<PostEntity>.from(_allPosts);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _filterByCategory(copy);
  }

  List<PostEntity> _featured() {
    final withSeries = _allPosts.where((p) => p.series != null).toList();
    final used =
        withSeries.isNotEmpty ? withSeries : _allPosts.take(6).toList();
    return _filterByCategory(used);
  }

  List<PostEntity> _popular() {
    return _recent();
  }

  List<PostEntity> _filterByCategory(List<PostEntity> list) {
    if (_selectedCategoryId == 0) return list;
    return list.where((p) => p.category?.id == _selectedCategoryId).toList();
  }

  Widget _cachedImage(String? url, {double w = 120, double h = 84}) {
    if (url == null || url.isEmpty) {
      return Container(width: w, height: h, color: Colors.grey.shade200);
    }
    return SizedBox(
      width: w,
      height: h,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(color: Colors.grey.shade200),
          errorWidget: (_, __, ___) => Container(color: Colors.grey.shade200),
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

  Widget _topHero(PostEntity? p, double width) {
    if (p == null) {
      return SizedBox(
        height: 200,
        child: Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Center(
              child: Text('No picks yet',
                  style: TextStyle(color: Colors.black54))),
        ),
      );
    }


    final heroHeight = width > 1200 ? 320.0 : 220.0;
    final title =
        (p.title.length > 20) ? '${p.title.substring(0, 20)}....' : p.title;

    return GestureDetector(
      onTap: () => context.go('/home/post/${p.id}'),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(
          height: heroHeight,
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      bottomLeft: Radius.circular(12)),
                  child: CachedNetworkImage(
                    imageUrl: p.imageUrl ?? '',
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    placeholder: (_, __) =>
                        Container(color: Colors.grey.shade200),
                    errorWidget: (_, __, ___) =>
                        Container(color: Colors.grey.shade200),
                  ),
                ),
              ),


              Expanded(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18.0, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Text(
                          (p.content ?? '').replaceAll('\n', ' ').trim(),
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.black87),
                        ),
                      ),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () => context.go('/home/post/${p.id}'),
                            child: const Text('Read'),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _postListBuilder(List<PostEntity> posts) {
    if (posts.isEmpty) {
      return const Center(child: Text('No posts'));
    }
    return ListView.separated(
      padding: const EdgeInsets.only(top: 12),
      itemCount: posts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final p = posts[idx];
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _cachedImage(p.imageUrl, w: 96, h: 84)),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => context.go('/home/post/${p.id}'),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.title,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text((p.content ?? '').replaceAll('\n', ' ').trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.black54)),
                      const SizedBox(height: 6),
                      Row(children: [
                        Text(p.author.name,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.black54)),
                        const SizedBox(width: 8),
                        const Text('•',
                            style: TextStyle(color: Colors.black26)),
                        const SizedBox(width: 8),
                        Text(
                            '${p.createdAt.day} ${_monthName(p.createdAt.month)} ${p.createdAt.year}',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.black54)),
                      ]),
                    ]),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _rightStreams(double width) {
    return SizedBox(
      width: 320,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12),
        child: StreamsPanel(ws: _ws),
      ),
    );
  }


  Future<void> _clearInterestsAndReload() async {
    setState(() {
      _userInterests = [];
      _loading = true;
      _showInterestsPanel = false;
    });
    try {
      final posts = await _api.fetchPosts(limit: 40);
      if (!mounted) return;
      setState(() {
        _allPosts = posts;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _extractErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final isWide = w >= 1000;

    final featured = _featured();
    final popular = _popular();
    final recent = _recent();
    final topPick = _allPosts.isNotEmpty ? _allPosts.first : null;

    return Scaffold(
      appBar: isWide
          ? null
          : AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
              leadingWidth: 100,
              leading: Padding(
                padding: const EdgeInsets.only(left: 12.0),
                child: GestureDetector(
                  onTap: () => context.go('/home'),
                  child: SizedBox(
                    height: 28,
                    width: 120,
                    child: Image.asset(
                      'assets/images/logo_small.png',
                      fit: BoxFit.contain,
                      height: 28,
                      errorBuilder: (ctx, err, st) {
                        return Text('BREACH',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: const Color(0xFF6B2BFF),
                                  fontWeight: FontWeight.bold,
                                ));
                      },
                    ),
                  ),
                ),
              ),
              actions: [
                IconButton(
                  onPressed: () => setState(
                      () => _showInterestsPanel = !_showInterestsPanel),
                  icon: const Icon(Icons.filter_list),
                  tooltip: 'Filter / interests',
                ),
                const SizedBox(width: 8),
              ],
            ),
      bottomNavigationBar: const CoreBottomNav(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('Error: $_error'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                        onPressed: _loadAll, child: const Text('Retry')),
                  ]),
                )
              : Stack(
                  children: [
                    Row(
                      children: [
  
                        Expanded(
                          flex: 2,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18.0, vertical: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                      
                                const Text('Top Picks',
                                    style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                _topHero(topPick, w),
                                const SizedBox(height: 16),
                                const Text(
                                    'How to succeed at long-term investments',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
       
                                TabBar(
                                  controller: _tabController,
                                  labelColor: Colors.black,
                                  indicatorColor: const Color(0xFF6B2BFF),
                                  tabs: const [
                                    Tab(text: 'Featured'),
                                    Tab(text: 'Popular'),
                                    Tab(text: 'Recent')
                                  ],
                                ),
                                SizedBox(
                                  height: 232,
                                  child: TabBarView(
                                    controller: _tabController,
                                    children: [
                                      _postListBuilder(featured),
                                      _postListBuilder(popular),
                                      _postListBuilder(recent),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                  
                        if (isWide) _rightStreams(w),
                      ],
                    ),

  
                    if (_showInterestsPanel)
                      Positioned(
                        top: 12,
                        right: isWide ? 12 : 6,
                        child: Material(
                          elevation: 6,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: isWide
                                ? 320
                                : MediaQuery.of(context).size.width * 0.9,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.filter_list,
                                        color: Color(0xFF6B2BFF)),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                        child: Text('Showing posts for',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold))),
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => setState(
                                          () => _showInterestsPanel = false),
                                      icon: const Icon(Icons.close, size: 20),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (_userInterests.isEmpty)
                                  const Text(
                                      'No interests selected — showing general feed.',
                                      style: TextStyle(color: Colors.black54))
                                else
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: _userInterests
                                        .map((c) => Chip(
                                              label: Text(c.name,
                                                  overflow:
                                                      TextOverflow.ellipsis),
                                              avatar: (c.icon != null &&
                                                      c.icon!.isNotEmpty)
                                                  ? (c.icon!.startsWith('http')
                                                      ? CircleAvatar(
                                                          backgroundImage:
                                                              NetworkImage(
                                                                  c.icon!),
                                                          radius: 12)
                                                      : CircleAvatar(
                                                          child: Text(c.icon!,
                                                              style:
                                                                  const TextStyle(
                                                                      fontSize:
                                                                          12))))
                                                  : null,
                                            ))
                                        .toList(),
                                  ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed: () {
                                        context.go('/onboarding');
                                        setState(
                                            () => _showInterestsPanel = false);
                                      },
                                      child: const Text('Edit'),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: _clearInterestsAndReload,
                                      style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF6B2BFF)),
                                      child: const Text(
                                        'Show all',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    )
                                  ],
                                )
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}
