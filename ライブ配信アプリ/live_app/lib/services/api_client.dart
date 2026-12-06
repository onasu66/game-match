import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = kApiBase})
      : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  String? _token;

  void setToken(String? token) => _token = token;

  Uri _uri(String path, [Map<String, String>? query]) {
    return Uri.parse('$baseUrl$path').replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _json(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = false,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (auth && _token != null) 'Authorization': 'Bearer $_token',
    };
    late http.Response res;
    final uri = _uri(path, query);
    switch (method) {
      case 'GET':
        res = await _client.get(uri, headers: headers);
      case 'POST':
        res = await _client.post(
          uri,
          headers: headers,
          body: body == null ? null : jsonEncode(body),
        );
      case 'PATCH':
        res = await _client.patch(
          uri,
          headers: headers,
          body: body == null ? null : jsonEncode(body),
        );
      default:
        throw ApiException('unsupported method $method');
    }
    final decoded = res.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw ApiException(
        (decoded['error'] as String?) ?? 'リクエストに失敗しました (${res.statusCode})',
        statusCode: res.statusCode,
      );
    }
    return decoded;
  }

  Future<({String token, User user})> register({
    required String email,
    required String password,
    required String displayName,
    required String birthDate,
    List<String> favoriteGames = const [],
  }) async {
    final data = await _json(
      'POST',
      '/auth/register',
      body: {
        'email': email,
        'password': password,
        'displayName': displayName,
        'birthDate': birthDate,
        'favoriteGames': favoriteGames,
      },
    );
    return (
      token: data['token'] as String,
      user: User.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<({String token, User user})> login({
    required String email,
    required String password,
  }) async {
    final data = await _json(
      'POST',
      '/auth/login',
      body: {'email': email, 'password': password},
    );
    return (
      token: data['token'] as String,
      user: User.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  Future<User> me() async {
    final data = await _json('GET', '/auth/me', auth: true);
    return User.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<List<LiveStream>> listLiveStreams() async {
    final data = await _json('GET', '/live/streams', auth: true);
    return (data['streams'] as List<dynamic>? ?? [])
        .map((e) => LiveStream.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<LiveCredentials> startLiveStream({required String title}) async {
    final data = await _json(
      'POST',
      '/live/streams',
      auth: true,
      body: {'title': title},
    );
    return LiveCredentials.fromJson(data);
  }

  Future<LiveStream> getLiveStream(String id) async {
    final data = await _json('GET', '/live/streams/$id', auth: true);
    return LiveStream.fromJson(data['stream'] as Map<String, dynamic>);
  }

  Future<LiveCredentials> viewerToken(String streamId) async {
    final data = await _json(
      'POST',
      '/live/streams/$streamId/viewer-token',
      auth: true,
    );
    return LiveCredentials.fromJson(data);
  }

  Future<LiveStream> endLiveStream(String streamId) async {
    final data = await _json(
      'POST',
      '/live/streams/$streamId/end',
      auth: true,
    );
    return LiveStream.fromJson(data['stream'] as Map<String, dynamic>);
  }
}
