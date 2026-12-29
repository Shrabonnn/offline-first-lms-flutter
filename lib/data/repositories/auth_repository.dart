import '../../core/network/api_client.dart';
import '../../core/storage/token_storage.dart';
import '../../res/app_url.dart';
import '../models/auth_models.dart';
import '../models/user_model.dart';

class AuthRepository {
  final ApiClient _api;

  AuthRepository({ApiClient? apiClient})
      : _api = apiClient ?? ApiClient.instance;

  /// Extracts `data` from `{ "success": true, "data": { ... } }`.
  Map<String, dynamic> _dataFrom(dynamic response) {
    if (response is! Map || response.isEmpty) {
      throw const FormatException('Unexpected empty response.');
    }
    final inner = response['data'];
    if (inner is Map) {
      return Map<String, dynamic>.from(inner);
    }
    return Map<String, dynamic>.from(response);
  }

  /// Extracts the user object from `{ "data": { "user": {...} } }` or `{ "data": {...} }`.
  Map<String, dynamic> _userFrom(dynamic response) {
    final data = _dataFrom(response);
    final innerUser = data['user'];
    if (innerUser is Map && innerUser.isNotEmpty) {
      return Map<String, dynamic>.from(innerUser);
    }
    if (data.containsKey('email') || data.containsKey('id')) {
      return data;
    }
    throw const FormatException('Expected a user object in response.');
  }

  // 1. Login
  Future<AuthSession> login(LoginRequest request) async {
    final response = await _api.post(
      AppUrl.login,
      body: request.toJson(),
      auth: false,
    );
    final session = AuthSession.fromJson(_dataFrom(response));

    await TokenStorage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await TokenStorage.saveUserJson(session.user.toJson());

    return session;
  }

  // 2. Logout
  Future<void> logout() async {
    try {
      // TODO: Confirm in Swagger if POST /auth/logout expects a request body.
      await _api.post(AppUrl.logout);
    } catch (_) {
      // Always clear local session even if the server request fails.
    } finally {
      await TokenStorage.clear();
      // TODO: Clear SQLite tables and sync cursor here once AppDb is added.
    }
  }

  // 3. Get My Profile (GET /me)
  Future<UserModel> getMe() async {
    final response = await _api.get(AppUrl.me);
    final user = UserModel.fromJson(_userFrom(response));
    await TokenStorage.saveUserJson(user.toJson());
    return user;
  }

  // 4. Local session check (no network call)
  Future<bool> hasSavedSession() => TokenStorage.hasSession();

  // 5. Cached user for offline startup and Profile screen
  Future<UserModel?> getSavedUser() async {
    final json = await TokenStorage.getUserJson();
    if (json == null) return null;
    return UserModel.fromJson(json);
  }
}