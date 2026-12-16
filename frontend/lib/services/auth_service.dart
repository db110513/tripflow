import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/user.dart';

class AuthResult {
  final String? token;
  final User? user;
  final String? message;

  const AuthResult({this.token, this.user, this.message});
}

class AuthService {
  final http.Client _client;

  AuthService({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> _headers({String? token}) => {
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Uri _uri([String path = '']) =>
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.authEndpoint}$path');

  Future<AuthResult> register({
    required String name,
    required String mobile,
    required String password,
  }) async {
    final res = await _client.post(
      _uri('/register'),
      headers: _headers(),
      body: jsonEncode({
        'name': name.trim(),
        'mobile': mobile.trim(),
        'password': password,
      }),
    );

    final data = _decodeBody(res.body);
    if (res.statusCode == 201) {
      return AuthResult(
        token: data['token']?.toString(),
        user: data['user'] is Map<String, dynamic>
            ? User.fromJson(data['user'] as Map<String, dynamic>)
            : null,
        message: data['message']?.toString(),
      );
    }
    throw Exception(data['message'] ?? 'Registration failed (${res.statusCode})');
  }

  Future<AuthResult> login({
    required String mobile,
    required String password,
  }) async {
    final res = await _client.post(
      _uri('/login'),
      headers: _headers(),
      body: jsonEncode({
        'mobile': mobile.trim(),
        'password': password,
      }),
    );

    final data = _decodeBody(res.body);
    if (res.statusCode == 200) {
      return AuthResult(
        token: data['token']?.toString(),
        user: data['user'] is Map<String, dynamic>
            ? User.fromJson(data['user'] as Map<String, dynamic>)
            : null,
        message: data['message']?.toString(),
      );
    }
    throw Exception(data['message'] ?? 'Login failed (${res.statusCode})');
  }

  Future<User> getMe(String token) async {
    final res = await _client.get(_uri('/me'), headers: _headers(token: token));
    final data = _decodeBody(res.body);
    if (res.statusCode == 200 && data['user'] is Map<String, dynamic>) {
      return User.fromJson(data['user'] as Map<String, dynamic>);
    }
    throw Exception(data['message'] ?? 'Failed to load profile (${res.statusCode})');
  }

  Future<List<User>> getAllUsers(String token) async {
    final res = await _client.get(_uri(), headers: _headers(token: token));
    final data = _decodeBody(res.body);
    if (res.statusCode == 200 && data['users'] is List) {
      return (data['users'] as List)
        .map((item) => User.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    }
    throw Exception(data['message'] ?? 'Failed to fetch users (${res.statusCode})');
  }

  Future<User> updateUser({
    required String token,
    required String userId,
    String? name,
    String? mobile,
    String? role,
    String? password,
  }) async {
    final payload = <String, dynamic>{
      if (name != null) 'name': name.trim(),
      if (mobile != null) 'mobile': mobile.trim(),
      if (role != null) 'role': role,
      if (password != null && password.isNotEmpty) 'password': password,
    };

    final res = await _client.put(
      _uri('/$userId'),
      headers: _headers(token: token),
      body: jsonEncode(payload),
    );
    final data = _decodeBody(res.body);
    if (res.statusCode == 200 && data['user'] is Map<String, dynamic>) {
      return User.fromJson(data['user'] as Map<String, dynamic>);
    }
    throw Exception(data['message'] ?? 'Failed to update user (${res.statusCode})');
  }

  Future<void> deleteUser({
    required String token,
    required String userId,
  }) async {
    final res =
        await _client.delete(_uri('/$userId'), headers: _headers(token: token));
    if (res.statusCode == 200) return;
    final data = _decodeBody(res.body);
    throw Exception(data['message'] ?? 'Failed to delete user (${res.statusCode})');
  }

  Map<String, dynamic> _decodeBody(String body) {
    if (body.isEmpty) return {};
    final decoded = jsonDecode(body);
    return decoded is Map<String, dynamic> ? decoded : {'data': decoded};
  }
}