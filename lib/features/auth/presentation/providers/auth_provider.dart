import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

import '../../data/auth_api.dart';
import '../../models/token_entity.dart';
import '../../../../core/storage/secure_storage.dart';

class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final int? userId;
  final Map<String, dynamic>? user;
  final String? token;
  final String? errorMessage;

  const AuthState({
    required this.isLoading,
    required this.isAuthenticated,
    this.userId,
    this.user,
    this.token,
    this.errorMessage,
  });

  factory AuthState.initial() => const AuthState(
        isLoading: false,
        isAuthenticated: false,
        userId: null,
        user: null,
        token: null,
        errorMessage: null,
      );

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    int? userId,
    Map<String, dynamic>? user,
    String? token,
    String? errorMessage,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      userId: userId ?? this.userId,
      user: user ?? this.user,
      token: token ?? this.token,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthApi _api;
  final Ref _ref;

  AuthNotifier(this._ref, {AuthApi? api})
      : _api = api ?? AuthApi(),
        super(AuthState.initial());

  Future<void> loadFromStorage() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final token = await SecureStorage.readToken();
      final userIdStr = await SecureStorage.readUserId();
      final userId = userIdStr != null ? int.tryParse(userIdStr) : null;

      if (token != null && token.isNotEmpty) {
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
          token: token,
          userId: userId,
        );
      } else {
        state = state.copyWith(isLoading: false, isAuthenticated: false);
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('Error reading token/userId: $e\n$st');
      }
      state = state.copyWith(isLoading: false, isAuthenticated: false);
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

  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final TokenEntity tokenEntity = await _api.login(email: email, password: password);

      await SecureStorage.saveToken(tokenEntity.token);
      await SecureStorage.saveUserId(tokenEntity.userId.toString());

      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        token: tokenEntity.token,
        userId: tokenEntity.userId,
        errorMessage: null,
      );
    } catch (e) {
      final msg = _extractErrorMessage(e);
      if (kDebugMode) {
        print('Login error: $e');
      }
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: false,
        errorMessage: msg,
      );
    }
  }

  Future<void> register({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final TokenEntity tokenEntity = await _api.register(email: email, password: password);

      await SecureStorage.saveToken(tokenEntity.token);
      await SecureStorage.saveUserId(tokenEntity.userId.toString());

      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        token: tokenEntity.token,
        userId: tokenEntity.userId,
        errorMessage: null,
      );
    } catch (e) {
      final msg = _extractErrorMessage(e);
      if (kDebugMode) {
        print('Register error: $e');
      }
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: false,
        errorMessage: msg,
      );
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await SecureStorage.deleteToken();
      await SecureStorage.deleteUserId();
      state = AuthState.initial();
    } catch (e, st) {
      if (kDebugMode) {
        print('Logout error: $e\n$st');
      }
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier(ref));
