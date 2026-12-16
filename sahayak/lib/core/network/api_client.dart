import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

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
  })  : baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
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
  }) =>
      _request('GET', path, queryParams: queryParams);

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) =>
      _request('POST', path, body: body, idempotencyKey: idempotencyKey);

  Future<Map<String, dynamic>> postWithTimeout(
    String path, {
    Map<String, dynamic>? body,
    required Duration timeout,
  }) =>
      _request('POST', path, body: body, timeout: timeout);

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) =>
      _request('PUT', path, body: body);

  Future<Map<String, dynamic>> delete(String path) => _request('DELETE', path);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? queryParams,
    String? idempotencyKey,
    Duration? timeout,
    bool retried = false,
  }) async {
    final requestTimeout = timeout ?? AppConfig.receiveTimeout;
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters:
          (queryParams == null || queryParams.isEmpty) ? null : queryParams,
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

      final streamed = await _http.send(req).timeout(requestTimeout);
      final res =
          await http.Response.fromStream(streamed).timeout(requestTimeout);
      final map = _decode(res);
      if (map != null) return map;

      if (await _canRetry(res, path, retried)) {
        return _request(
          method,
          path,
          body: body,
          queryParams: queryParams,
          idempotencyKey: idempotencyKey,
          timeout: timeout,
          retried: true,
        );
      }
      throw _error(res, method);
    } on http.ClientException {
      throw NetworkException(method == 'GET'
          ? 'Could not connect. Please check your internet and try again.'
          : 'Connection lost. We could not confirm if your request completed. Please check before trying again.');
    } on TimeoutException {
      throw NetworkException(method == 'GET'
          ? 'The request took too long. Please check your connection and try again.'
          : 'The request took too long. We could not confirm if it completed. Please check before trying again.');
    } on FormatException {
      throw const ServerException(
          'We could not process the response. Please try again.');
    }
  }

  /// Downloads a binary response (e.g. a PDF invoice) with the current auth token.
  Future<List<int>> getBytes(String path) async {
    try {
      final res = await _http.get(Uri.parse('$baseUrl$path'), headers: {
        if (tokenManager.isAuthenticated)
          'Authorization': 'Bearer ${tokenManager.accessToken}',
      }).timeout(AppConfig.receiveTimeout);
      if (res.statusCode != 200) {
        throw const ServerException('This file is not available right now.');
      }
      return res.bodyBytes;
    } on http.ClientException {
      throw const NetworkException(
          'Could not connect. Please check your internet and try again.');
    } on TimeoutException {
      throw const NetworkException(
          'The request took too long. Please try again.');
    }
  }

  /// Uploads a single file as multipart/form-data. [fields] are sent as text parts.
  Future<Map<String, dynamic>> postFile(
    String path, {
    required String filePath,
    String fileField = 'file',
    Map<String, String> fields = const {},
    String? accessToken,
    bool retried = false,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final extension = filePath.split('.').last.toLowerCase();
    final contentType = switch (extension) {
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      'pdf' => MediaType('application', 'pdf'),
      'mp4' => MediaType('video', 'mp4'),
      'mov' => MediaType('video', 'quicktime'),
      '3gp' => MediaType('video', '3gpp'),
      'webm' => MediaType('video', 'webm'),
      _ => throw const ValidationException('Unsupported file type.'),
    };
    try {
      final req = http.MultipartRequest('POST', uri)
        ..headers.addAll({
          'Accept': 'application/json',
          if (accessToken != null || tokenManager.isAuthenticated)
            'Authorization':
                'Bearer ${accessToken ?? tokenManager.accessToken}',
        })
        ..fields.addAll(fields)
        ..files.add(await http.MultipartFile.fromPath(
          fileField,
          filePath,
          contentType: contentType,
        ));

      final streamed = await _http.send(req).timeout(AppConfig.receiveTimeout);
      final res = await http.Response.fromStream(streamed)
          .timeout(AppConfig.receiveTimeout);
      final map = _decode(res);
      if (map != null) return map;

      if (accessToken == null && await _canRetry(res, path, retried)) {
        return postFile(
          path,
          filePath: filePath,
          fileField: fileField,
          fields: fields,
          accessToken: accessToken,
          retried: true,
        );
      }
      throw _error(res, 'POST');
    } on http.ClientException {
      throw const NetworkException(
          'Connection lost. We could not confirm if the upload completed. Please check before trying again.');
    } on TimeoutException {
      throw const NetworkException(
          'The upload took too long. We could not confirm if it completed. Please check before trying again.');
    } on FileSystemException {
      throw const ValidationException(
          'Could not read the selected file. Please choose it again.');
    } on FormatException {
      throw const ServerException(
          'We could not process the response. Please try again.');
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

  AppException _error(http.Response res, String method) {
    String? message;
    if (res.statusCode < 500) {
      try {
        final map = _decodeMap(res);
        final candidate = map['message'];
        if (map['success'] == false &&
            candidate is String &&
            candidate.trim().isNotEmpty &&
            candidate.length <= 200 &&
            !RegExp(r'[<>\r\n]').hasMatch(candidate)) {
          message = candidate;
        }
      } on FormatException {
        // Proxies can return HTML or empty bodies instead of an API envelope.
      }
    }
    switch (res.statusCode) {
      case 400:
        return ValidationException(
            message ?? 'Please check your details and try again.');
      case 401:
        return AuthException(message ?? 'Please sign in again to continue.');
      case 403:
        return AppException(message ?? 'You do not have permission to do this.',
            statusCode: 403);
      case 404:
        return NotFoundException(
            message ?? 'We could not find what you requested.');
      case 409:
        return BookingException(message ??
            'This request could not be completed. Please refresh and try again.');
      case 429:
        return const AppException(
            'Too many requests. Please wait a moment and try again.',
            statusCode: 429);
      default:
        return ServerException(
            method == 'GET'
                ? 'Something went wrong on our end. Please try again later.'
                : 'We could not confirm if your request completed. Please check before trying again.',
            res.statusCode);
    }
  }

  void close() => _http.close();
}
