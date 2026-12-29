import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../core/network/connectivity_service.dart';
import '../data/models/enrolled_course_model.dart';
import '../data/repositories/course_repository.dart';
import '../data/repositories/player_repository.dart';

class HomeViewModel extends ChangeNotifier {
  final CourseRepository _myRepo;
  final ConnectivityService _connectivity;
  final PlayerRepository _playerRepo;

  StreamSubscription<bool>? _netSub;

  HomeViewModel({
    CourseRepository? repository,
    PlayerRepository? playerRepository,
    ConnectivityService? connectivity,
  })  : _myRepo = repository ?? CourseRepository(),
        _playerRepo = playerRepository ?? PlayerRepository(),
        _connectivity = connectivity ?? ConnectivityService.instance {
    _isOffline = !_connectivity.isOnline;
    _netSub = _connectivity.onStatusChange.listen((online) {
      _isOffline = !online;
      notifyListeners();
      if (online) refreshHome();
    });
  }

  bool _loading = false;
  bool get loading => _loading;

  bool _isOffline = false;
  bool get isOffline => _isOffline;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<EnrolledCourseModel> _enrolledCourses = [];
  List<EnrolledCourseModel> get enrolledCourses => _enrolledCourses;

  Future<void> syncCourseProgressFromLocal(
      String courseId, {
        int totalLessons = 0,
      }) async {
    final index = _enrolledCourses.indexWhere((e) => e.course.id == courseId);
    if (index == -1) return;

    final progressMap = await _playerRepo.getCourseProgress(courseId);
    final lessonCount = totalLessons > 0
        ? totalLessons
        : _enrolledCourses[index].course.lessonCount;
    if (lessonCount <= 0 || progressMap.isEmpty) return;

    double sumRatio = 0;
    for (final p in progressMap.values) {
      if (p.completed) {
        sumRatio += 1.0;
      } else if (p.durationSeconds > 0) {
        sumRatio += (p.positionSeconds / p.durationSeconds).clamp(0.0, 1.0);
      }
    }

    final newPercent = ((sumRatio / lessonCount) * 100).clamp(0.0, 100.0);
    final current = _enrolledCourses[index];

    _enrolledCourses = [
      for (int i = 0; i < _enrolledCourses.length; i++)
        if (i == index)
          EnrolledCourseModel(
            enrollmentId: current.enrollmentId,
            course: current.course,
            percent: newPercent,
            updatedAt: DateTime.now().toIso8601String(),
          )
        else
          _enrolledCourses[i],
    ];
    notifyListeners();

    if (!_isOffline) {
      try {
        _enrolledCourses = await _myRepo.fetchMyCourses(page: 1, limit: 50);
        notifyListeners();
      } catch (_) {
        // Keep local computed percent if background refresh fails.
      }
    }
  }

  Future<void> loadHome() async {
    _errorMessage = null;
    _setLoading(true);

    try {
      _enrolledCourses = await _myRepo.getLocalMyCourses();
      notifyListeners();

      if (!_isOffline) {
        _enrolledCourses = await _myRepo.fetchMyCourses(page: 1, limit: 50);
      }
    } catch (e) {
      debugPrint('Home load error: $e');
      _errorMessage = _parseError(e);
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> refreshHome() async {
    _errorMessage = null;
    if (!_connectivity.isOnline) {
      _isOffline = true;
      notifyListeners();
      return 'You are offline. Showing saved courses.';
    }

    try {
      _enrolledCourses = await _myRepo.fetchMyCourses(page: 1, limit: 50);
      _isOffline = false;
      notifyListeners();
      return null;
    } catch (e) {
      final err = ApiException.from(e);
      if (err.isNoInternet) _isOffline = true;
      _errorMessage = err.message;
      notifyListeners();
      return err.message;
    }
  }

  void clearData() {
    _enrolledCourses = [];
    _errorMessage = null;
    _loading = false;
    notifyListeners();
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

  @override
  void dispose() {
    _netSub?.cancel();
    super.dispose();
  }
}