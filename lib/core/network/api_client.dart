import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../res/app_url.dart';
import '../storage/token_storage.dart';
import 'api_error_code.dart';
import 'api_exception.dart';
import 'connectivity_service.dart';
import 'session_events.dart';

/// Single HTTP client for the whole app.
/// Repositories use this; Views and ViewModels never do.
class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  static final ApiClient instance = ApiClient();

  final http.Client _http;
  static const _timeout = Duration(seconds: 20);

  // ============================================================
  // Public HTTP methods
  // ============================================================

  Future<dynamic> get(
      String url, {
        Map<String, dynamic>? query,
        bool auth = true,
      }) {
    final uri = _uri(url, query);
    return _send(
      'GET',
      uri,
          (token) => _http.get(uri, headers: _headers(token)),
      auth: auth,
    );
  }

  Future<dynamic> post(String url, {Object? body, bool auth = true}) {
    final uri = _uri(url);
    return _send(
      'POST',
      uri,
          (token) => _http.post(
        uri,
        headers: _headers(token, json: true),
        body: _encode(body),
      ),
      auth: auth,
    );
  }

  Future<dynamic> patch(String url, {Object? body, bool auth = true}) {
    final uri = _uri(url);
    return _send(
      'PATCH',
      uri,
          (token) => _http.patch(
        uri,
        headers: _headers(token, json: true),
        body: _encode(body),
      ),
      auth: auth,
    );
  }

  Future<dynamic> put(String url, {Object? body, bool auth = true}) {
    final uri = _uri(url);
    return _send(
      'PUT',
      uri,
          (token) => _http.put(
        uri,
        headers: _headers(token, json: true),
        body: _encode(body),
      ),
      auth: auth,
    );
  }

  Future<dynamic> delete(
      String url, {
        Object? body,
        Map<String, dynamic>? query,
        bool auth = true,
      }) {
    final uri = _uri(url, query);
    return _send(
      'DELETE',
      uri,
          (token) => _http.delete(
        uri,
        headers: _headers(token, json: true),
        body: _encode(body),
      ),
      auth: auth,
    );
  }

  // ============================================================
  // Core send + TOKEN_EXPIRED single-flight refresh
  // ============================================================

  Future<dynamic> _send(
      String method,
      Uri uri,
      Future<http.Response> Function(String? token) request, {
        required bool auth,
      }) async {
    if (!ConnectivityService.instance.isOnline) throw ApiException.noInternet;

    try {
      final token = auth ? await TokenStorage.getAccessToken() : null;
      var response = await request(token).timeout(_timeout);
      _log(method, uri, response);

      // Only TOKEN_EXPIRED triggers a refresh; other 401 codes fail directly.
      if (response.statusCode == 401 && auth) {
        final err = _buildError(response);
        if (err.hasCode(ApiErrorCode.tokenExpired)) {
          final refreshed = await _refreshAfter401(token);
          if (!refreshed) {
            if (!await TokenStorage.hasSession()) {
              throw ApiException.sessionExpired;
            }
            // Refresh failed due to network/5xx: keep the user logged in.
            throw const ApiException(
              'Could not refresh session. Please try again.',
              statusCode: 503,
            );
          }

          response = await request(await TokenStorage.getAccessToken())
              .timeout(_timeout);
          _log('$method (retry)', uri, response);
        } else {
          if (err.isSessionExpired) {
            unawaited(_endSession(SessionEvent.expired));
          }
          throw err;
        }
      }

      return _parse(response, auth: auth);
    } catch (e) {
      if (e is! ApiException) debugPrint('[API] $method $uri failed: $e');
      throw ApiException.from(e);
    }
  }

  dynamic _parse(http.Response response, {required bool auth}) {
    final status = response.statusCode;
    final isSuccess = status >= 200 && status < 300;

    if (status == 204 || response.body.isEmpty) {
      if (isSuccess) return null;
      final error = _buildError(response);
      _checkSessionEnd(error, auth: auth);
      throw error;
    }

    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      if (isSuccess) rethrow;
    }

    if (isSuccess) return decoded;

    final error = _buildError(response, decoded: decoded);
    _checkSessionEnd(error, auth: auth);
    throw error;
  }

  ApiException _buildError(http.Response response, {Object? decoded}) {
    Object? body = decoded;
    if (body == null && response.body.isNotEmpty) {
      try {
        body = jsonDecode(response.body);
      } on FormatException {
        body = null;
      }
    }
    final retryAfter = int.tryParse(response.headers['retry-after'] ?? '');
    return ApiException.fromResponse(
      response.statusCode,
      body,
      retryAfterSeconds: retryAfter,
    );
  }

  void _checkSessionEnd(ApiException error, {required bool auth}) {
    if (!auth) return;
    if (error.hasCode(ApiErrorCode.accountDisabled)) {
      unawaited(_endSession(SessionEvent.accountDisabled));
    } else if (error.isSessionExpired ||
        error.hasCode(ApiErrorCode.tokenExpired)) {
      unawaited(_endSession(SessionEvent.expired));
    }
  }

  // ============================================================
  // Token refresh (single-flight)
  // ============================================================

  static Future<bool>? _refreshing;

  Future<bool> _refreshAfter401(String? usedToken) async {
    final current = await TokenStorage.getAccessToken();
    if (current != null && current.isNotEmpty && current != usedToken) {
      return true;
    }
    return _refreshing ??=
        _refreshTokens().whenComplete(() => _refreshing = null);
  }

  Future<bool> _refreshTokens() async {
    final refreshToken = await TokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _endSession(SessionEvent.expired);
      return false;
    }

    try {
      final response = await _http
          .post(
        _uri(AppUrl.refresh),
        headers: _headers(null, json: true),
        // TODO: Confirm request/response keys in expanded /auth/refresh docs.
        body: jsonEncode({'refreshToken': refreshToken}),
      )
          .timeout(_timeout);

      debugPrint('[API] REFRESH -> ${response.statusCode}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final data = decoded is Map && decoded['data'] is Map
            ? decoded['data'] as Map
            : decoded;
        final access = data is Map ? data['accessToken'] : null;
        final refresh = data is Map ? data['refreshToken'] : null;

        if (access is String && access.isNotEmpty) {
          await TokenStorage.saveTokens(
            accessToken: access,
            refreshToken: (refresh is String && refresh.isNotEmpty)
                ? refresh
                : refreshToken,
          );
          return true;
        }
        await _endSession(SessionEvent.expired);
        return false;
      }

      if (response.statusCode == 400 ||
          response.statusCode == 401 ||
          response.statusCode == 403) {
        final err = _buildError(response);
        await _endSession(
          err.hasCode(ApiErrorCode.accountDisabled)
              ? SessionEvent.accountDisabled
              : SessionEvent.expired,
        );
        return false;
      }

      // 5xx: keep session alive for next retry.
      return false;
    } catch (e) {
      debugPrint('[API] REFRESH failed: $e');
      return false;
    }
  }

  static bool _ending = false;

  Future<void> _endSession(SessionEvent event) async {
    if (_ending) return;
    _ending = true;
    try {
      await TokenStorage.clear();
      SessionEvents.emit(event);
    } finally {
      Future.delayed(const Duration(seconds: 2), () => _ending = false);
    }
  }

  // ============================================================
  // Helpers
  // ============================================================

  Uri _uri(String url, [Map<String, dynamic>? query]) {
    final uri = Uri.parse(url);
    if (query == null || query.isEmpty) return uri;

    final clean = <String, String>{
      for (final e in query.entries)
        if (e.value != null && e.value.toString().isNotEmpty)
          e.key: e.value.toString(),
    };
    return uri.replace(queryParameters: {...uri.queryParameters, ...clean});
  }

  Map<String, String> _headers(String? token, {bool json = false}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  String? _encode(Object? body) => body == null ? null : jsonEncode(body);

  void _log(String method, Uri uri, http.Response response) {
    if (!kDebugMode) return;
    debugPrint('[API] $method $uri -> ${response.statusCode}');
    // Skip logging auth payloads (passwords and tokens).
    if (!uri.path.contains('/auth')) {
      final body = response.body;
      debugPrint(
        '[API] body: ${body.length > 800 ? '${body.substring(0, 800)}...' : body}',
      );
    }
  }
}