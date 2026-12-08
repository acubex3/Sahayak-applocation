import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../app/config/app_config.dart';
import '../errors/app_exceptions.dart';

/// Holds in-memory JWT access/refresh tokens for authenticated API calls.
/// Persist refresh tokens in secure storage (e.g. flutter_secure_storage)
/// when connecting the production backend.
class AuthTokenManager {
  String? _accessToken;
  String? _refreshToken;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  bool get isAuthenticated => _accessToken != null && _accessToken!.isNotEmpty;

  void setTokens({required String accessToken, String? refreshToken}) {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  void clear() {
    _accessToken = null;
    _refreshToken = null;
  }
}

/// Centralized HTTP client for the SAHAYAK Spring Boot REST API.
/// Handles base URL resolution, auth headers, idempotency keys, timeouts,
/// and mapping HTTP/socket failures to typed [AppException] errors.
class ApiClient {
  ApiClient({
    required this.tokenManager,
    String? baseUrl,
    http.Client? httpClient,
  }) : baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
       _http = httpClient ?? http.Client();

  final AuthTokenManager tokenManager;
  final String baseUrl;
  final http.Client _http;

  /// Called on a 401 response. Returns true when the access token was renewed
  /// and the request should be retried once.
  Future<bool> Function()? onUnauthorized;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  }) => _request('GET', path, queryParams: queryParams);

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) => _request('POST', path, body: body, idempotencyKey: idempotencyKey);

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) => _request('PUT', path, body: body);

  Future<Map<String, dynamic>> delete(String path) => _request('DELETE', path);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? queryParams,
    String? idempotencyKey,
    bool retried = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: (queryParams == null || queryParams.isEmpty)
          ? null
          : queryParams,
    );
    try {
      final req = http.Request(method, uri)
        ..headers.addAll({
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          if (tokenManager.isAuthenticated)
            'Authorization': 'Bearer ${tokenManager.accessToken}',
          if (idempotencyKey != null && idempotencyKey.isNotEmpty)
            'Idempotency-Key': idempotencyKey,
        });
      if (body != null) {
        req.body = jsonEncode(body);
      }

      final streamed = await _http
          .send(req)
          .timeout(AppConfig.receiveTimeout);
      final res = await http.Response.fromStream(streamed);
      final map = _decode(res);
      if (map != null) return map;

      if (await _canRetry(res, path, retried)) {
        return _request(
          method,
          path,
          body: body,
          queryParams: queryParams,
          idempotencyKey: idempotencyKey,
          retried: true,
        );
      }
      throw _error(res, _decodeMap(res));
    } on http.ClientException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException('Connection timed out. Please try again.');
    } on FormatException {
      throw const ServerException('Unexpected server response format.');
    }
  }

  /// Uploads a single file as multipart/form-data. [fields] are sent as text parts.
  Future<Map<String, dynamic>> postFile(
    String path, {
    required String filePath,
    String fileField = 'file',
    Map<String, String> fields = const {},
    bool retried = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    try {
      final req = http.MultipartRequest('POST', uri)
        ..headers.addAll({
          'Accept': 'application/json',
          if (tokenManager.isAuthenticated)
            'Authorization': 'Bearer ${tokenManager.accessToken}',
        })
        ..fields.addAll(fields)
        ..files.add(await http.MultipartFile.fromPath(fileField, filePath));

      final streamed = await _http
          .send(req)
          .timeout(AppConfig.receiveTimeout);
      final res = await http.Response.fromStream(streamed);
      final map = _decode(res);
      if (map != null) return map;

      if (await _canRetry(res, path, retried)) {
        return postFile(
          path,
          filePath: filePath,
          fileField: fileField,
          fields: fields,
          retried: true,
        );
      }
      throw _error(res, _decodeMap(res));
    } on http.ClientException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException('Connection timed out. Please try again.');
    } on FormatException {
      throw const ServerException('Unexpected server response format.');
    }
  }

  /// Returns the decoded body for 2xx responses, otherwise null.
  Map<String, dynamic>? _decode(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    return _decodeMap(res);
  }

  Map<String, dynamic> _decodeMap(http.Response res) {
    final raw = utf8.decode(res.bodyBytes);
    final decoded = raw.isEmpty ? <String, dynamic>{} : jsonDecode(raw);
    return decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{'data': decoded};
  }

  /// True when a 401 should trigger a token refresh and one retry.
  Future<bool> _canRetry(http.Response res, String path, bool retried) async {
    return res.statusCode == 401 &&
        !retried &&
        onUnauthorized != null &&
        !path.startsWith('/auth/') &&
        await onUnauthorized!();
  }

  AppException _error(http.Response res, Map<String, dynamic> map) {
    final msg = map['message'] as String? ?? 'Request failed';
    switch (res.statusCode) {
      case 400:
        return ValidationException(msg);
      case 401:
        return AuthException(msg);
      case 404:
        return NotFoundException(msg);
      case 409:
        return BookingException(msg);
      default:
        return ServerException(msg, res.statusCode);
    }
  }

  void close() => _http.close();
}
