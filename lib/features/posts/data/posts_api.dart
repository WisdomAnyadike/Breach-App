import 'dart:math';

import 'package:dio/dio.dart';
import 'package:my_breach_app/core/network/dio_client.dart'; 
import '../models/post_entity.dart';
import '../models/category_entity.dart';

class PostsApi {
  final Dio _dio;

  PostsApi({Dio? dio}) : _dio = dio ?? dioClient;

  static const String _postsPath = '/api/blog/posts';
  static const String _categoriesPath = '/api/blog/categories';



  Future<List<CategoryEntity>> fetchCategories() async {
    final resp = await _dio.get(_categoriesPath);
    if (resp.statusCode != null &&
        resp.statusCode! >= 200 &&
        resp.statusCode! < 300) {
      final data = resp.data;
      if (data is List) {
        return data
            .map((e) => CategoryEntity.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    }
    throw DioException(
      requestOptions: resp.requestOptions,
      response: resp,
      error: 'Failed to fetch categories: ${resp.statusCode}',
    );
  }


  Future<List<PostEntity>> fetchPosts({
    int limit = 20,
    int? categoryId,
    List<int>? categoryIds,
  }) async {

    if (categoryIds != null && categoryIds.isNotEmpty) {
      final csv = categoryIds.map((e) => e.toString()).join(',');
    
      final tries = [
        {'categories': csv, 'limit': limit.toString()},
        {'categoryIds': csv, 'limit': limit.toString()},
        {'category': csv, 'limit': limit.toString()},
      ];

      for (final q in tries) {
        try {
          print(
              'PostsApi.fetchPosts: trying GET $_postsPath?${q.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&')}');
          final resp = await _dio.get(_postsPath, queryParameters: q);
          if (resp.statusCode != null &&
              resp.statusCode! >= 200 &&
              resp.statusCode! < 300) {
            final body = resp.data;
            if (body is List) {
              return body
                  .map((e) => PostEntity.fromJson(Map<String, dynamic>.from(e)))
                  .toList();
            }
        
          } else {
           
          }
        } catch (e) {

          print('PostsApi.fetchPosts: attempt with query ${q.keys} failed: $e');
        }
      }

  
      try {
        final futures =
            categoryIds.map((cid) => fetchPosts(limit: limit, categoryId: cid));
        final lists = await Future.wait(futures);
       
        final Map<String, PostEntity> byId = {};
        for (final l in lists) {
          for (final p in l) {
            byId[p.id.toString()] = p;
          }
        }
        return byId.values.take(limit).toList();
      } catch (e) {
        print('PostsApi.fetchPosts: fallback per-category failed: $e');
       
      }

   
      final all = await fetchPosts(limit: 200);
      return all
          .where(
              (p) => p.category != null && categoryIds.contains(p.category!.id))
          .take(limit)
          .toList();
    }

   
    if (categoryId != null) {
      final tryParams = {
        'category': categoryId.toString(),
        'limit': limit.toString()
      };
      try {
        final resp = await _dio.get(_postsPath, queryParameters: tryParams);
        if (resp.statusCode != null &&
            resp.statusCode! >= 200 &&
            resp.statusCode! < 300 &&
            resp.data is List) {
          return (resp.data as List)
              .map((e) => PostEntity.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (e) {
        print('PostsApi.fetchPosts: single-category request failed: $e');
      }

  
      final all = await fetchPosts(limit: max(limit, 200));
      return all
          .where((p) => p.category?.id == categoryId)
          .take(limit)
          .toList();
    }


    final defaultParams = {'limit': limit.toString()};
    final resp = await _dio.get(_postsPath, queryParameters: defaultParams);
    if (resp.statusCode != null &&
        resp.statusCode! >= 200 &&
        resp.statusCode! < 300) {
      final data = resp.data;
      if (data is List) {
        return data
            .map((e) => PostEntity.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        if (data is Map && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => PostEntity.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      }
    }

    throw DioException(
      requestOptions: resp.requestOptions,
      response: resp,
      error: 'Failed to fetch posts: ${resp.statusCode}',
    );
  }

  
  Future<List<PostEntity>> fetchPostsByInterests(int userId,
      {int limit = 40}) async {
    final path = '/api/users/$userId/interests';
    print('PostsApi.fetchPostsByInterests -> GET $path');
    final resp = await _dio.get(path);
    if (resp.statusCode == null ||
        resp.statusCode! < 200 ||
        resp.statusCode! >= 300) {
      print(
          'PostsApi.fetchPostsByInterests -> could not load interests, status ${resp.statusCode}');
      return fetchPosts(limit: limit);
    }

    final data = resp.data;
    if (data is! List || data.isEmpty) {
      return fetchPosts(limit: limit);
    }

    final ids = <int>{};
    for (final item in data) {
      try {
        if (item is Map) {
          final cat = item['category'];
          if (cat is Map && cat['id'] != null) {
            ids.add(int.parse(cat['id'].toString()));
            continue;
          }
          if (item['categoryId'] != null) {
            ids.add(int.parse(item['categoryId'].toString()));
            continue;
          }
          if (item['category_id'] != null) {
            ids.add(int.parse(item['category_id'].toString()));
            continue;
          }
        }
      } catch (e) {
       
      }
    }

    if (ids.isEmpty) {
      return fetchPosts(limit: limit);
    }

    
    try {
      final csv = ids.map((e) => e.toString()).join(',');
      final tryParams = {'categories': csv, 'limit': limit.toString()};
      final serverResp = await _dio.get(_postsPath, queryParameters: tryParams);
      if (serverResp.statusCode != null &&
          serverResp.statusCode! >= 200 &&
          serverResp.statusCode! < 300) {
        final body = serverResp.data;
        List<PostEntity> posts = [];
        if (body is List) {
          posts = body
              .map((e) => PostEntity.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        } else if (body is Map && body['data'] is List) {
          posts = (body['data'] as List)
              .map((e) => PostEntity.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }

      
        final filtered = posts
            .where((p) => p.category != null && ids.contains(p.category!.id))
            .toList();
        return filtered.take(limit).toList();
      }
    } catch (e) {
      print('Server-side filtered request failed: $e');
    }

   
    final all = await fetchPosts(limit: max(limit, 200));
    final filtered = all
        .where((p) => p.category != null && ids.contains(p.category!.id))
        .toList();
    return filtered.take(limit).toList();
  }

  Future<PostEntity?> fetchPostById(dynamic id) async {
    final idStr = id.toString();

    
    try {
      final r = await _dio.get('$_postsPath/$idStr');
      if (r.statusCode != null && r.statusCode! >= 200 && r.statusCode! < 300) {
        final body = r.data;
        if (body is Map)
          return PostEntity.fromJson(Map<String, dynamic>.from(body));
        if (body is List && body.isNotEmpty) {
          return PostEntity.fromJson(Map<String, dynamic>.from(body.first));
        }
      }
    } catch (_) {
  
    }


    final tries = [
      {'id': idStr},
      {'postId': idStr},
      {'slug': idStr}, 
    ];
    for (final q in tries) {
      try {
        final r = await _dio.get(_postsPath, queryParameters: q);
        if (r.statusCode != null &&
            r.statusCode! >= 200 &&
            r.statusCode! < 300) {
          final body = r.data;
          if (body is List && body.isNotEmpty) {
            return PostEntity.fromJson(Map<String, dynamic>.from(body.first));
          }
          if (body is Map &&
              body['data'] is List &&
              (body['data'] as List).isNotEmpty) {
            return PostEntity.fromJson(
                Map<String, dynamic>.from((body['data'] as List).first));
          }
        }
      } catch (_) {
        
      }
    }

   
    try {
      final all = await fetchPosts(limit: 200);
      for (final p in all) {
        if (p.id.toString() == idStr) return p;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
