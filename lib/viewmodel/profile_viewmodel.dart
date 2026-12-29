import 'package:flutter/foundation.dart';

import '../core/database/app_db.dart';
import '../core/network/api_exception.dart';
import '../core/network/connectivity_service.dart';
import '../data/repositories/course_repository.dart';
import '../data/repositories/sync_repository.dart';

class ProfileViewModel extends ChangeNotifier {
  final CourseRepository _courseRepo;
  final SyncRepository _syncRepo;
  final AppDb _db;
  final ConnectivityService _connectivity;

  ProfileViewModel({
    CourseRepository? courseRepository,
    SyncRepository? syncRepository,
    AppDb? db,
    ConnectivityService? connectivity,
  })  : _courseRepo = courseRepository ?? CourseRepository(),
        _syncRepo = syncRepository ?? SyncRepository(),
        _db = db ?? AppDb.instance,
        _connectivity = connectivity ?? ConnectivityService.instance;

  String _name = '';
  String get name => _name;

  String _email = '';
  String get email => _email;

  int _pendingSyncCount = 0;
  int get pendingSyncCount => _pendingSyncCount;

  bool _loading = false;
  bool get loading => _loading;

  bool _syncing = false;
  bool get syncing => _syncing;

  bool _loggingOut = false;
  bool get loggingOut => _loggingOut;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> loadProfile() async {
    _loading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _pendingSyncCount = await _syncRepo.getPendingCount();

      if (_connectivity.isOnline) {
        final me = await _syncRepo.fetchMe();
        _name = (me['name'] ?? '').toString();
        _email = (me['email'] ?? '').toString();
      }
    } catch (e) {
      debugPrint('Profile load error: $e');
      _errorMessage = ApiException.from(e).message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<String?> syncNow() async {
    if (!_connectivity.isOnline) {
      return 'No internet connection. Sync will retry when online.';
    }

    _syncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _syncRepo.pushAndPullAll();
      await _courseRepo.fetchMyCourses(page: 1, limit: 50);
      await _courseRepo.fetchCourses(page: 1, limit: 50);
      _pendingSyncCount = await _syncRepo.getPendingCount();
      return null;
    } catch (e) {
      debugPrint('Sync now error: $e');
      final msg = ApiException.from(e).message;
      _errorMessage = msg;
      return msg;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _loggingOut = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_connectivity.isOnline) {
        await _syncRepo.logoutDevice();
      }
      await _db.clearAll();
      _name = '';
      _email = '';
      _pendingSyncCount = 0;
    } catch (e) {
      debugPrint('Logout error: $e');
    } finally {
      _loggingOut = false;
      notifyListeners();
    }
  }
}