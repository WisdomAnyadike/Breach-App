// lib/core/network/dio_client.dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_constants.dart';
import '../storage/secure_storage.dart';

final Dio dioClient = _createDio();

final Dio dio = dioClient;

Dio _createDio() {
  final options = BaseOptions(
    baseUrl: ApiConstants.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    contentType: 'application/json',
  );

  final d = Dio(options);

  if (kDebugMode) {
    d.interceptors.add(
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        requestHeader: false,
        error: true,
      ),
    );
  }

  d.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        try {
          final token = await SecureStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        } catch (e) {
          if (kDebugMode) {
            print('Error reading token for interceptor: $e');
          }
        }
        return handler.next(options);
      },
      onError: (err, handler) {
        return handler.next(err);
      },
    ),
  );

  return d;
}
