// lib/features/posts/presentation/post_detail_page.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_breach_app/core/network/websocket_service.dart';
import 'package:my_breach_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:my_breach_app/features/posts/data/posts_api.dart';
import 'package:my_breach_app/features/posts/models/post_entity.dart';
import 'package:my_breach_app/features/posts/presentation/screens/_left_nav.dart';
import 'package:my_breach_app/features/posts/presentation/screens/_streams_panel.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';

class PostDetailPage extends ConsumerStatefulWidget {
  final String postId;
  const PostDetailPage({Key? key, required this.postId}) : super(key: key);

  @override
  ConsumerState<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends ConsumerState<PostDetailPage> {
  final PostsApi _api = PostsApi();
  final WebsocketService _ws = WebsocketService();

  late Future<PostEntity?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
    final auth = ref.read(authProvider);
    if (auth.isAuthenticated) {
      // kick off connect (non-blocking)
      _ws.connect();
    }
  }

  @override
  void didUpdateWidget(covariant PostDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.postId != widget.postId) {
      setState(() {
        _future = _load();
      });
    }
  }

  @override
  void dispose() {
    // If this page created a dedicated connection you can disconnect here.
    // If using a shared provider connection, don't disconnect.
    try {
      _ws.disconnect();
    } catch (_) {}
    super.dispose();
  }

  Future<PostEntity?> _load() async {
    // Primary: try fetch by id
    try {
      final byId = await _api.fetchPostById(widget.postId);
      return byId;
    } catch (e) {
      // fallback: fetch a batch and try to find it by id (defensive)
      try {
        final all = await _api.fetchPosts(limit: 200);
        final matches =
            all.where((x) => x.id.toString() == widget.postId).toList();
        if (matches.isNotEmpty) return matches.first;
        return null;
      } catch (_) {
        // rethrow original error if fallback fails
        rethrow;
      }
    }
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

  Widget _imageWidget(String? url) {
    if (url == null || url.isEmpty) return const SizedBox();
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(url,
          fit: BoxFit.cover,
          width: double.infinity,
          errorBuilder: (_, __, ___) => const SizedBox()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final isWide = w >= 1000;

    return Scaffold(
      appBar: isWide ? null : AppBar(title: const Text('Post')),
      drawer: isWide
          ? null
          : Drawer(
              child: LeftNav(onNavigate: (path) {
              Navigator.of(context).pop();
              context.go(path);
            }, onLogout: () async {
              await ref.read(authProvider.notifier).logout();
              Navigator.of(context).pop();
              context.go('/login');
            })),
      body: FutureBuilder<PostEntity?>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            final msg = _extractErrorMessage(snap.error!);
            return Center(child: Text('Error: $msg'));
          }
          final post = snap.data;
          if (post == null) return const Center(child: Text('Post not found'));

          final title = post.title.isNotEmpty ? post.title : 'Untitled';
          final body = post.content ?? '';

          if (isWide) {
            return Row(
              children: [
                SizedBox(
                  width: 220,
                  child: LeftNav(
                      onNavigate: (p) => context.go(p),
                      onLogout: () async {
                        await ref.read(authProvider.notifier).logout();
                        context.go('/login');
                      }),
                ),
                Expanded(
                  flex: 2,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: const TextStyle(
                                  fontSize: 28, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          _imageWidget(post.imageUrl),
                          const SizedBox(height: 12),
                          Text(body),
                        ]),
                  ),
                ),
                SizedBox(width: 320, child: StreamsPanel(ws: _ws)),
              ],
            );
          } else {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _imageWidget(post.imageUrl),
                    const SizedBox(height: 12),
                    Text(body),
                  ]),
            );
          }
        },
      ),
    );
  }
}
