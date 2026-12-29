import 'user_model.dart';

class LoginRequest {
  final String email;
  final String password;
  final String deviceName;

  const LoginRequest({
    required this.email,
    required this.password,
    this.deviceName = 'Flutter App',
  });

  Map<String, dynamic> toJson() => {
    'email': email.trim().toLowerCase(),
    'password': password,
    'deviceName': deviceName,
  };
}

class AuthSession {
  final UserModel user;
  final String accessToken;
  final String refreshToken;
  final String? accessTokenExpiresAt;
  final String? sessionId;

  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
    this.accessTokenExpiresAt,
    this.sessionId,
  });

  /// Parses the `data` object from `{ "success": true, "data": { ... } }`.
  factory AuthSession.fromJson(Map<String, dynamic> data) {
    final access = data['accessToken'];
    final refresh = data['refreshToken'];
    final rawUser = data['user'];

    if (access is! String ||
        access.isEmpty ||
        refresh is! String ||
        refresh.isEmpty ||
        rawUser is! Map) {
      throw const FormatException('Login response is missing tokens or user.');
    }

    return AuthSession(
      user: UserModel.fromJson(Map<String, dynamic>.from(rawUser)),
      accessToken: access,
      refreshToken: refresh,
      accessTokenExpiresAt: data['accessTokenExpiresAt']?.toString(),
      sessionId: data['sessionId']?.toString(),
    );
  }
}