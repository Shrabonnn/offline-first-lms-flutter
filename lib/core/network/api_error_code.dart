/// Exact error codes from LMS API 1.0.0 docs.
class ApiErrorCode {
  ApiErrorCode._();

  // Auth & Session
  static const String tokenExpired = 'TOKEN_EXPIRED';
  static const String tokenMissing = 'TOKEN_MISSING';
  static const String tokenInvalid = 'TOKEN_INVALID';
  static const String sessionRevoked = 'SESSION_REVOKED';
  static const String refreshTokenInvalid = 'REFRESH_TOKEN_INVALID';
  static const String refreshTokenReused = 'REFRESH_TOKEN_REUSED';
  static const String invalidCredentials = 'INVALID_CREDENTIALS';
  static const String accountDisabled = 'ACCOUNT_DISABLED';

  // Common
  static const String validation = 'VALIDATION_ERROR';
  static const String invalidCursor = 'INVALID_CURSOR';
  static const String rateLimited = 'RATE_LIMITED';
  static const String paymentRequired = 'PAYMENT_REQUIRED';
  static const String notEnrolled = 'NOT_ENROLLED';
  static const String notFound = 'NOT_FOUND';
  static const String forbidden = 'FORBIDDEN';
  static const String internalError = 'INTERNAL_ERROR';
}