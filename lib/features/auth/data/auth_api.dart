import 'package:dio/dio.dart';
import 'package:my_breach_app/features/auth/models/token_entity.dart';
import '../../../core/network/dio_client.dart';

class AuthApi {
  final Dio _dio;
  final String loginPath;
  final String registerPath;

  AuthApi({
    Dio? dio,
    this.loginPath = '/api/auth/login',
    this.registerPath = '/api/auth/register',
  }) : _dio = dio ?? dioClient;

  Future<TokenEntity> login({required String email, required String password}) async {
    final resp = await _dio.post(loginPath, data: {'email': email, 'password': password});
    final payload = _unwrapResponse(resp);
    return TokenEntity.fromJson(Map<String, dynamic>.from(payload));
  }

  Future<TokenEntity> register({required String email, required String password}) async {
    final resp = await _dio.post(registerPath, data: {'email': email, 'password': password});
    final payload = _unwrapResponse(resp);
    return TokenEntity.fromJson(Map<String, dynamic>.from(payload));
  }

  dynamic _unwrapResponse(Response response) {
    final data = response.data;
    if (data == null) {
      throw DioException(
        requestOptions: response.requestOptions,
        error: 'Empty response',
        type: DioExceptionType.badResponse,
      );
    }

    if (data is Map && (data['token'] != null || data['userId'] != null || data['user_id'] != null)) {
      return data;
    }

   
    if (data is Map && data['data'] is Map) {
      return data['data'];
    }

  
    if (data is Map && data['result'] is Map) {
      return data['result'];
    }

   
    if (data is Map) return data;

  
    throw DioException(
      requestOptions: response.requestOptions,
      error: 'Unexpected auth response shape: ${data.runtimeType}',
      type: DioExceptionType.badResponse,
    );
  }
}
