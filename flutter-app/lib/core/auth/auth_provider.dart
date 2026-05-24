import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/api_client.dart';

const _storage = FlutterSecureStorage();

const _apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8080');

final dioProvider = Provider<Dio>((ref) => createApiClient(_apiBaseUrl));

class AuthState {
  final bool isAuthenticated;
  final String? userId;
  final String? role;
  final String? orgId;

  const AuthState({
    this.isAuthenticated = false,
    this.userId,
    this.role,
    this.orgId,
  });
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  static Map<String, dynamic> _parseJwtPayload(String token) {
    final parts = token.split('.');
    final normalized = base64Url.normalize(parts[1]);
    return json.decode(utf8.decode(base64Url.decode(normalized))) as Map<String, dynamic>;
  }

  Future<void> checkAuth() async {
    final token = await _storage.read(key: 'access_token');
    if (token == null) {
      state = const AuthState();
      return;
    }
    final claims = _parseJwtPayload(token);
    state = AuthState(
      isAuthenticated: true,
      userId: claims['user_id'] as String?,
      orgId: claims['org_id'] as String?,
    );
  }

  Future<void> login(String email, String password) async {
    final dio = ref.read(dioProvider);
    final resp = await dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });
    final accessToken = resp.data['access_token'] as String;
    await _storage.write(key: 'access_token', value: accessToken);
    await _storage.write(key: 'refresh_token', value: resp.data['refresh_token'] as String);
    final claims = _parseJwtPayload(accessToken);
    state = AuthState(
      isAuthenticated: true,
      userId: claims['user_id'] as String?,
      orgId: claims['org_id'] as String?,
    );
  }

  Future<void> logout() async {
    await _storage.deleteAll();
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
