import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../core/network/connectivity_service.dart';
import '../data/models/course_model.dart';
import '../data/models/lesson_model.dart';
import '../data/models/lesson_progress_model.dart';
import '../data/repositories/course_repository.dart';
import '../data/repositories/player_repository.dart';

class CourseViewModel extends ChangeNotifier {
  final CourseRepository _myRepo;
  final PlayerRepository _playerRepo;

  CourseViewModel({
    CourseRepository? repository,
    PlayerRepository? playerRepository,
  })  : _myRepo = repository ?? CourseRepository(),
        _playerRepo = playerRepository ?? PlayerRepository();

  bool _loading = false;
  bool get loading => _loading;

  String? _enrollingCourseId;
  String? get enrollingCourseId => _enrollingCourseId;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<CourseModel> _allCourses = [];
  List<CourseModel> get allCourses => _allCourses;

  List<CourseModel> get myCourses =>
      _allCourses.where((c) => c.isEnrolled).toList();

  // Course detail & lessons state
  bool _detailLoading = false;
  bool get detailLoading => _detailLoading;

  String? _detailError;
  String? get detailError => _detailError;

  CourseModel? _selectedCourse;
  CourseModel? get selectedCourse => _selectedCourse;

  List<LessonModel> _lessons = [];
  List<LessonModel> get lessons => _lessons;

  Map<String, LessonProgressModel> _lessonProgress = {};
  Map<String, LessonProgressModel> get lessonProgress => _lessonProgress;

  /// Local SQLite first, then remote API when online.
  Future<void> loadCourses() async {
    _errorMessage = null;
    _setLoading(true);

    try {
      _allCourses = await _myRepo.getLocalCourses();
      notifyListeners();

      if (ConnectivityService.instance.isOnline) {
        _allCourses = await _myRepo.fetchCourses(page: 1, limit: 50);
      }
    } catch (e) {
      debugPrint('Load courses error: $e');
      _errorMessage = _parseError(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Pull-to-refresh & Retry.
  Future<String?> refreshCourses() async {
    _errorMessage = null;
    if (!ConnectivityService.instance.isOnline) {
      return 'You are offline. Showing saved courses.';
    }

    try {
      _allCourses = await _myRepo.fetchCourses(page: 1, limit: 50);
      notifyListeners();
      return null;
    } catch (e) {
      final err = ApiException.from(e);
      _errorMessage = err.message;
      notifyListeners();
      return err.message;
    }
  }

  /// Load course details, ordered lessons, and local progress (SQLite first, then API).
  Future<void> loadCourseDetail(String courseId, {CourseModel? fallback}) async {
    _detailError = null;
    _selectedCourse = fallback;
    _detailLoading = true;
    notifyListeners();

    try {
      final localCourse = await _myRepo.getLocalCourseDetail(courseId);
      final localLessons = await _myRepo.getLocalLessons(courseId);
      if (localCourse != null) _selectedCourse = localCourse;
      if (localLessons.isNotEmpty) _lessons = localLessons;
      notifyListeners();
    } catch (e) {
      debugPrint('Local course detail error: $e');
    }

    try {
      _lessonProgress = await _playerRepo.getCourseProgress(courseId);
      notifyListeners();
    } catch (e) {
      debugPrint('Local progress error: $e');
    }

    try {
      if (ConnectivityService.instance.isOnline) {
        final results = await Future.wait([
          _myRepo.getCourseDetail(courseId),
          _myRepo.getCourseLessons(courseId),
        ]);
        _selectedCourse = results[0] as CourseModel;
        _lessons = results[1] as List<LessonModel>;

        try {
          _lessonProgress = await _playerRepo.getCourseProgress(courseId);
        } catch (e) {
          debugPrint('Progress refresh error: $e');
        }
      }
    } catch (e) {
      debugPrint('Course detail error: $e');
      _detailError = _parseError(e);
    } finally {
      _detailLoading = false;
      notifyListeners();
    }
  }
  /// Pull-to-refresh for Course Details.
  Future<String?> refreshCourseDetail(String courseId) async {
    _detailError = null;
    if (!ConnectivityService.instance.isOnline) {
      _lessonProgress = await _playerRepo.getCourseProgress(courseId);
      notifyListeners();
      return 'You are offline. Showing saved details.';
    }

    try {
      final results = await Future.wait([
        _myRepo.getCourseDetail(courseId),
        _myRepo.getCourseLessons(courseId),
      ]);
      _selectedCourse = results[0] as CourseModel;
      _lessons = results[1] as List<LessonModel>;
      _lessonProgress = await _playerRepo.getCourseProgress(courseId);
      notifyListeners();
      return null;
    } catch (e) {
      final err = ApiException.from(e);
      _detailError = err.message;
      notifyListeners();
      return err.message;
    }
  }

  /// Enroll in a free course. Returns null on success, or an error message.
  Future<String?> enrollFreeCourse(CourseModel course) async {
    if (course.isPaid) {
      return 'Paid course — purchase is required.';
    }
    if (!ConnectivityService.instance.isOnline) {
      return 'No internet connection. Please connect to enroll.';
    }

    _enrollingCourseId = course.id;
    notifyListeners();

    try {
      await _myRepo.enrollCourse(course.id);
      _allCourses = _allCourses
          .map((c) => c.id == course.id ? c.copyWith(isEnrolled: true) : c)
          .toList();
      if (_selectedCourse?.id == course.id) {
        _selectedCourse = _selectedCourse!.copyWith(isEnrolled: true);
      }
      return null;
    } catch (e) {
      debugPrint('Enroll error: $e');
      return _parseError(e);
    } finally {
      _enrollingCourseId = null;
      notifyListeners();
    }
  }

  void clearData() {
    _allCourses = [];
    _errorMessage = null;
    _loading = false;
    _enrollingCourseId = null;
    _selectedCourse = null;
    _lessons = [];
    _lessonProgress = {};
    _detailLoading = false;
    _detailError = null;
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
}