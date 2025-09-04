
import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';
import '../models/user_interest_entity.dart';

class OnboardingApi {
  final Dio _dio;
  final String userInterestsPathTemplate; 

  OnboardingApi({
    Dio? dio,
    this.userInterestsPathTemplate = '/api/users/{id}/interests',
  }) : _dio = dio ?? dioClient;

  String _pathForUser(int userId) =>
      userInterestsPathTemplate.replaceFirst('{id}', userId.toString());


  Future<List<UserInterestEntity>> fetchUserInterests(int userId) async {
    final resp = await _dio.get(_pathForUser(userId));
    final data = _unwrapList(resp);
    return data
        .map<UserInterestEntity>(
            (e) => UserInterestEntity.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

 Future<bool> submitUserInterests({
    required int userId,
    required List<int> interests,
    String? authToken, 
  }) async {
    final url = _pathForUser(userId);

    final cleaned = interests.map((e) => int.parse(e.toString())).toList();

    final body = {'interests': cleaned};


    print('Submitting interests -> url: ${_dio.options.baseUrl}$url');
    print('Submitting interests -> headers: ${_dio.options.headers}');
    print('Submitting interests -> body (Map): $body');
    print('Submitting interests -> body (JSON): ${jsonEncode(body)}');

    try {
      final resp = await _dio.post(
        url,
        data: body,
        options: Options(
          headers: {
            'Content-Type': 'application/json; charset=utf-8',
            if (authToken != null) 'Authorization': 'Bearer $authToken',
          },
          responseType: ResponseType.json,
          validateStatus: (_) => true, 
        ),
      );

      print('submitUserInterests -> status: ${resp.statusCode}');
      print('submitUserInterests -> data: ${resp.data}');

      if (resp.statusCode != null && (resp.statusCode == 201 || resp.statusCode == 200)) {
        return true;
      }


      if (resp.data is Map && resp.data['message'] != null) {
        throw Exception('Server error: ${resp.data['message']}');
      }

      throw Exception('Unexpected response: ${resp.statusCode} ${resp.data}');
    } on DioException catch (e) {
      print('DioError while submitting interests: ${e.message}');
      if (e.response != null) {
        print('DioError response status: ${e.response?.statusCode}');
        print('DioError response headers: ${e.response?.headers.map}');
        print('DioError response data: ${e.response?.data}');
      }
      rethrow;
    } catch (e) {
      print('Unknown error in submitUserInterests: $e');
      rethrow;
    }
  }

  List<dynamic> _unwrapList(Response resp) {
    final data = resp.data;
    if (data == null) return <dynamic>[];
    if (data is List) return data;
    if (data is Map && data['data'] is List) return data['data'];
    if (data is Map && data['interests'] is List) return data['interests'];
    return <dynamic>[];
  }
}
