import 'dart:async';
import 'package:dio/dio.dart';
import 'package:my_breach_app/core/network/dio_client.dart';
import 'package:my_breach_app/features/posts/models/post_entity.dart';
import 'package:my_breach_app/features/posts/models/category_entity.dart';

class PostsApi {
  final Dio _dio;
  PostsApi({Dio? dio}) : _dio = dio ?? dioClient;

  Future<List<PostEntity>> fetchPosts({int limit = 20}) async {
    try {
      final resp =
          await _dio.get('/api/blog/posts', queryParameters: {'limit': limit});
      final data = resp.data;
      List<Map<String, dynamic>> rawList = [];

      if (data is List) {
        rawList = List<Map<String, dynamic>>.from(
            data.map((e) => Map<String, dynamic>.from(e as Map)));
      } else if (data is Map) {
        if (data['data'] is List) {
          rawList = List<Map<String, dynamic>>.from((data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map)));
        } else {
          rawList = [Map<String, dynamic>.from(data)];
        }
      } else {
        return [];
      }

      return rawList.map((m) => PostEntity.fromJson(m)).toList();
    } on DioException catch (e) {
      throw e;
    } catch (e) {
      throw Exception('Failed to fetch posts: $e');
    }
  }

  Future<List<CategoryEntity>> fetchCategories() async {
    try {
      final resp = await _dio.get('/api/blog/categories');
      final data = resp.data;
      if (data is List) {
        return List<CategoryEntity>.from(
          data.map((e) =>
              CategoryEntity.fromJson(Map<String, dynamic>.from(e as Map))),
        );
      } else if (data is Map && data['data'] is List) {
        return List<CategoryEntity>.from(
          (data['data'] as List).map((e) =>
              CategoryEntity.fromJson(Map<String, dynamic>.from(e as Map))),
        );
      } else {
        return [];
      }
    } on DioException catch (e) {
      throw e;
    } catch (e) {
      throw Exception('Failed to fetch categories: $e');
    }
  }

  Future<PostEntity?> fetchPostById(String id) async {
    final reqId = id.toString();

    try {
      final resp =
          await _dio.get('/api/blog/posts', queryParameters: {'id': reqId});
      final data = resp.data;

      if (data is List) {
        final found = data.where((e) {
          if (e is Map && e['id'] != null) {
            return e['id'].toString() == reqId;
          }
          return false;
        }).toList();

        if (found.isNotEmpty) {
          return PostEntity.fromJson(
              Map<String, dynamic>.from(found.first as Map));
        }
      } else if (data is Map) {
        if (data['id'] != null && data['id'].toString() == reqId) {
          return PostEntity.fromJson(Map<String, dynamic>.from(data));
        }

        if (data['data'] is List) {
          final inner = (data['data'] as List)
              .where((e) => e is Map && e['id']?.toString() == reqId)
              .toList();
          if (inner.isNotEmpty)
            return PostEntity.fromJson(
                Map<String, dynamic>.from(inner.first as Map));
        } else if (data['data'] is Map) {
          final innerMap = Map<String, dynamic>.from(data['data'] as Map);
          if (innerMap['id']?.toString() == reqId)
            return PostEntity.fromJson(innerMap);
        }
      }

      final all = await fetchPosts(limit: 200);
      final matches = all.where((p) => p.id.toString() == reqId).toList();
      if (matches.isNotEmpty) return matches.first;

      return null;
    } on DioException catch (e) {
      throw e;
    } catch (e) {
      throw Exception('Failed to fetch post: $e');
    }
  }

  Future<List<PostEntity>> fetchPostsByInterests(int userId,
      {int limit = 40}) async {
    try {
      final interestsResp = await _dio.get('/api/users/$userId/interests');
      final interestsData = interestsResp.data;
      List<int> categoryIds = [];

      if (interestsData is List) {
        for (final it in interestsData) {
          if (it is Map &&
              it['category'] is Map &&
              it['category']['id'] != null) {
            categoryIds.add(int.parse(it['category']['id'].toString()));
          } else if (it is Map && it['categoryId'] != null) {
            categoryIds.add(int.parse(it['categoryId'].toString()));
          }
        }
      } else if (interestsData is Map && interestsData['data'] is List) {
        for (final it in interestsData['data']) {
          if (it is Map &&
              it['category'] is Map &&
              it['category']['id'] != null) {
            categoryIds.add(int.parse(it['category']['id'].toString()));
          }
        }
      }

      if (categoryIds.isEmpty) {
        return fetchPosts(limit: limit);
      }

      List<PostEntity> candidate = [];

      try {
        final resp = await _dio.get('/api/blog/posts',
            queryParameters: {'category': categoryIds.join(',')});
        if (resp.data is List) {
          candidate = List<Map<String, dynamic>>.from(
                  resp.data.map((e) => Map<String, dynamic>.from(e as Map)))
              .map((m) => PostEntity.fromJson(m))
              .toList();
        }
      } catch (_) {}

      if (candidate.isEmpty) {
        candidate = await fetchPosts(limit: limit);
      }

      final filtered = candidate.where((p) {
        final catId = p.category?.id;
        if (catId == null) return false;
        return categoryIds.contains(catId);
      }).toList();

      return filtered;
    } on DioException catch (e) {
      throw e;
    } catch (e) {
      throw Exception('Failed to fetch posts by interests: $e');
    }
  }
}
