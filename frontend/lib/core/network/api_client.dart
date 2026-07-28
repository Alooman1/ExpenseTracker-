import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/api.dart';
import '../storage/secure_storage.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
  final http.Client _client = http.Client();
  bool _refreshing = false;

  Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final token = await SecureStorage.getAccessToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // Silently refresh tokens on 401. Returns true if successful.
  Future<bool> _tryRefresh() async {
    if (_refreshing) return false;
    _refreshing = true;
    try {
      final refreshToken = await SecureStorage.getRefreshToken();
      if (refreshToken == null) return false;
      final resp = await _client
          .post(
            Uri.parse('${ApiConstants.baseUrl}/auth/refresh'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': refreshToken}),
          )
          .timeout(ApiConstants.timeout);
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        await SecureStorage.saveTokens(
          data['access_token'],
          data['refresh_token'],
        );
        return true;
      }
      await SecureStorage.clearTokens();
      return false;
    } catch (_) {
      await SecureStorage.clearTokens();
      return false;
    } finally {
      _refreshing = false;
    }
  }

  Future<dynamic> get(String path, {bool auth = true}) async {
    var resp = await _client
        .get(Uri.parse('${ApiConstants.baseUrl}$path'), headers: await _headers(auth: auth))
        .timeout(ApiConstants.timeout);
    if (resp.statusCode == 401 && auth) {
      if (await _tryRefresh()) {
        resp = await _client
            .get(Uri.parse('${ApiConstants.baseUrl}$path'), headers: await _headers(auth: auth))
            .timeout(ApiConstants.timeout);
      }
    }
    return _handleResponse(resp);
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body, bool auth = true}) async {
    var resp = await _client
        .post(
          Uri.parse('${ApiConstants.baseUrl}$path'),
          headers: await _headers(auth: auth),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(ApiConstants.timeout);
    if (resp.statusCode == 401 && auth) {
      if (await _tryRefresh()) {
        resp = await _client
            .post(
              Uri.parse('${ApiConstants.baseUrl}$path'),
              headers: await _headers(auth: auth),
              body: body != null ? jsonEncode(body) : null,
            )
            .timeout(ApiConstants.timeout);
      }
    }
    return _handleResponse(resp);
  }

  Future<dynamic> put(String path, {Map<String, dynamic>? body, bool auth = true}) async {
    var resp = await _client
        .put(
          Uri.parse('${ApiConstants.baseUrl}$path'),
          headers: await _headers(auth: auth),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(ApiConstants.timeout);
    if (resp.statusCode == 401 && auth) {
      if (await _tryRefresh()) {
        resp = await _client
            .put(
              Uri.parse('${ApiConstants.baseUrl}$path'),
              headers: await _headers(auth: auth),
              body: body != null ? jsonEncode(body) : null,
            )
            .timeout(ApiConstants.timeout);
      }
    }
    return _handleResponse(resp);
  }

  Future<void> delete(String path, {bool auth = true}) async {
    var resp = await _client
        .delete(Uri.parse('${ApiConstants.baseUrl}$path'), headers: await _headers(auth: auth))
        .timeout(ApiConstants.timeout);
    if (resp.statusCode == 401 && auth) {
      if (await _tryRefresh()) {
        resp = await _client
            .delete(Uri.parse('${ApiConstants.baseUrl}$path'), headers: await _headers(auth: auth))
            .timeout(ApiConstants.timeout);
      }
    }
    if (resp.statusCode != 204) _handleResponse(resp);
  }

  /// Uploads bytes as a multipart/form-data field (e.g. an audio recording).
  Future<dynamic> postMultipart(
    String path, {
    required List<int> bytes,
    required String field,
    required String filename,
    bool auth = true,
  }) async {
    Future<http.Response> send() async {
      final req = http.MultipartRequest('POST', Uri.parse('${ApiConstants.baseUrl}$path'));
      final headers = await _headers(auth: auth);
      headers.remove('Content-Type'); // MultipartRequest sets its own boundary
      req.headers.addAll(headers);
      req.files.add(http.MultipartFile.fromBytes(field, bytes, filename: filename));
      final streamed = await _client.send(req).timeout(ApiConstants.timeout);
      return http.Response.fromStream(streamed);
    }

    var resp = await send();
    if (resp.statusCode == 401 && auth) {
      if (await _tryRefresh()) resp = await send();
    }
    return _handleResponse(resp);
  }

  dynamic _handleResponse(http.Response resp) {
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      if (resp.body.isEmpty) return null;
      return jsonDecode(resp.body);
    }
    String msg = 'Request failed';
    try {
      final body = jsonDecode(resp.body);
      msg = body['error'] ?? msg;
    } catch (_) {}
    throw ApiException(resp.statusCode, msg);
  }
}
