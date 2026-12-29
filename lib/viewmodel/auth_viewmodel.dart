import 'package:flutter/foundation.dart';

import '../core/network/api_error_code.dart';
import '../core/network/api_exception.dart';
import '../core/storage/token_storage.dart';
import '../data/models/auth_models.dart';
import '../data/models/user_model.dart';
import '../data/repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _myRepo;

  AuthViewModel({AuthRepository? repository})
      : _myRepo = repository ?? AuthRepository();

  bool _loading = false;
  bool get loading => _loading;

  bool _isLoggedIn = false;
  bool get isLoggedIn => _isLoggedIn;

  // Keeps main.dart session listener from interrupting startup check.
  bool _isStarting = false;
  bool get isStarting => _isStarting;

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  ApiException? _lastError;
  ApiException? get lastError => _lastError;

  // Login form helpers
  bool get isOfflineError =>
      (_lastError?.isNoInternet ?? false) || (_lastError?.isTimeout ?? false);
  String? get emailError => _lastError?.fieldError('email');
  String? get passwordError => _lastError?.fieldError('password');

  // Check login status when the app starts.
  Future<bool> checkLoginStatus() async {
    _isStarting = true;
    _setLoading(true);

    try {
      final hasSession = await _myRepo.hasSavedSession();
      if (!hasSession) {
        _clearState();
        return false;
      }

      // Load saved user first so the app still opens offline.
      _isLoggedIn = true;
      _currentUser = await _myRepo.getSavedUser();
      notifyListeners();

      // Refresh profile from server when online (TOKEN_EXPIRED refreshes in ApiClient).
      _currentUser = await _myRepo.getMe();
      return true;
    } catch (e) {
      final error = ApiException.from(e);
      final sessionGone =
          error.isSessionExpired || error.hasCode(ApiErrorCode.accountDisabled);

      if (sessionGone) {
        await TokenStorage.clear();
        _clearState();
        return false;
      }

      // Offline or temporary server error: keep the user logged in.
      debugPrint('Check Login Status Error: $e');
      return _isLoggedIn;
    } finally {
      _isStarting = false;
      _setLoading(false);
    }
  }

  // Login API. Returns null on success, or an error message on failure.
  Future<String?> loginApi(LoginRequest request) async {
    _lastError = null;
    _setLoading(true);

    try {
      final session = await _myRepo.login(request);
      _currentUser = session.user;
      _isLoggedIn = true;
      return null;
    } catch (e) {
      debugPrint('Login Error: $e');
      _lastError = ApiException.from(e);
      return _parseError(_lastError);
    } finally {
      _setLoading(false);
    }
  }

  // Fetch current user profile (GET /me).
  Future<String?> fetchProfileApi() async {
    _lastError = null;
    _setLoading(true);

    try {
      _currentUser = await _myRepo.getMe();
      return null;
    } catch (e) {
      debugPrint('Fetch Profile Error: $e');
      _lastError = ApiException.from(e);
      return _parseError(_lastError);
    } finally {
      _setLoading(false);
    }
  }

  // Logout API. Local session is cleared even if the server request fails.
  Future<String?> logoutApi() async {
    String? errorMessage;
    _setLoading(true);

    try {
      await _myRepo.logout();
    } catch (e) {
      debugPrint('Logout Error: $e');
      errorMessage = _parseError(e);
    } finally {
      _clearState();
      _setLoading(false);
    }

    return errorMessage;
  }

  void clearError() {
    if (_lastError == null) return;
    _lastError = null;
    notifyListeners();
  }

  // Called when ApiClient emits a session-expired event.
  void clearSession() {
    _clearState();
    _loading = false;
    notifyListeners();
  }

  void _clearState() {
    _currentUser = null;
    _isLoggedIn = false;
    _lastError = null;
  }

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  String _parseError(dynamic error) {
    if (error is ApiException && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return 'Something went wrong. Please try again.';
  }
}