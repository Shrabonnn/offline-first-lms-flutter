import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_error_code.dart';

enum ApiErrorType {
  noInternet,
  timeout,
  server,
  badResponse,
  sessionExpired,
  unknown,
}

/// Only error type thrown from the network layer.
class ApiException implements Exception {
  final String message;
  final ApiErrorType type;
  final int? statusCode;
  final String? code;
  final String? requestId;
  final Map<String, String> fieldErrors;
  final int? retryAfterSeconds;

  const ApiException(
      this.message, {
        this.type = ApiErrorType.server,
        this.statusCode,
        this.code,
        this.requestId,
        this.fieldErrors = const {},
        this.retryAfterSeconds,
      });

  static const noInternet = ApiException(
    'No internet connection. Check your network and try again.',
    type: ApiErrorType.noInternet,
  );

  static const timeout = ApiException(
    'The server is taking too long. Please try again.',
    type: ApiErrorType.timeout,
  );

  static const sessionExpired = ApiException(
    'Your session has expired. Please log in again.',
    type: ApiErrorType.sessionExpired,
    statusCode: 401,
    code: ApiErrorCode.tokenInvalid,
  );

  /// Parses `{ "success": false, "error": { "code", "message", "details": [...], "requestId" } }`.
  factory ApiException.fromResponse(
      int statusCode,
      Object? body, {
        int? retryAfterSeconds,
      }) {
    String? code;
    String? message;
    String? requestId;
    final fieldErrors = <String, String>{};

    if (body is Map) {
      final rawErr = body['error'];
      if (rawErr is Map) {
        code = rawErr['code']?.toString();
        message = rawErr['message']?.toString();
        requestId = rawErr['requestId']?.toString();

        final details = rawErr['details'];
        if (details is List) {
          for (final item in details) {
            if (item is Map) {
              final field = item['field']?.toString();
              final msg = item['message']?.toString();
              if (field != null &&
                  field.isNotEmpty &&
                  msg != null &&
                  msg.isNotEmpty) {
                fieldErrors[field] = msg;
              }
            }
          }
        }
      }
    }

    final text = message?.trim();

    return ApiException(
      (text != null && text.isNotEmpty) ? text : _messageForStatus(statusCode),
      statusCode: statusCode,
      code: code,
      requestId: requestId,
      fieldErrors: fieldErrors,
      retryAfterSeconds: retryAfterSeconds,
    );
  }

  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is SocketException || error is http.ClientException) {
      return noInternet;
    }
    if (error is TimeoutException) return timeout;
    if (error is FormatException) {
      return const ApiException(
        'Unexpected response from the server.',
        type: ApiErrorType.badResponse,
      );
    }
    return const ApiException(
      'Something went wrong. Please try again.',
      type: ApiErrorType.unknown,
    );
  }

  // UI helpers
  bool get isNoInternet => type == ApiErrorType.noInternet;
  bool get isTimeout => type == ApiErrorType.timeout;
  bool get isValidation => code == ApiErrorCode.validation;
  bool get canRetry => isNoInternet || isTimeout || (statusCode ?? 0) >= 500;

  /// True only when the user must log in again (excludes INVALID_CREDENTIALS).
  bool get isSessionExpired =>
      type == ApiErrorType.sessionExpired ||
          code == ApiErrorCode.tokenMissing ||
          code == ApiErrorCode.tokenInvalid ||
          code == ApiErrorCode.sessionRevoked ||
          code == ApiErrorCode.refreshTokenInvalid ||
          code == ApiErrorCode.refreshTokenReused;

  bool hasCode(String value) => code == value;
  String? fieldError(String field) => fieldErrors[field];

  static String _messageForStatus(int status) => switch (status) {
    400 => 'Please check the request and try again.',
    401 => 'Please log in again.',
    402 => 'Payment required for this course.',
    403 => "You don't have permission to do this.",
    404 => 'Not found.',
    409 => 'This was changed recently. Please refresh.',
    422 => 'Please check your input and try again.',
    429 => 'Too many tries. Please wait a moment.',
    >= 500 => 'Server problem. Please try again in a minute.',
    _ => 'Something went wrong ($status).',
  };

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}