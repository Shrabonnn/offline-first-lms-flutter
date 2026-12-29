import '../../core/database/app_db.dart';
import '../../core/network/api_client.dart';
import '../../res/app_url.dart';
import '../models/course_model.dart';
import '../models/enrolled_course_model.dart';
import '../models/lesson_model.dart';

class CourseRepository {
  final ApiClient _api;
  final AppDb _db;

  CourseRepository({ApiClient? apiClient, AppDb? db})
    : _api = apiClient ?? ApiClient.instance,
      _db = db ?? AppDb.instance;

  List<Map<String, dynamic>> _listFrom(dynamic response) {
    if (response is! Map) return const [];

    final raw = response['data'];
    if (raw is! List) return const [];

    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Map<String, dynamic> _dataMapFrom(dynamic response) {
    if (response is! Map || response['data'] is! Map) {
      throw const FormatException('Invalid course response.');
    }

    return Map<String, dynamic>.from(response['data'] as Map);
  }

  // Local SQLite (works offline)

  Future<List<CourseModel>> getLocalCourses() async {
    final rows = await _db.getAllCourses();
    return rows.map(CourseModel.fromDb).toList();
  }

  Future<List<EnrolledCourseModel>> getLocalMyCourses() async {
    final rows = await _db.getEnrolledCoursesCache();
    return rows.map(EnrolledCourseModel.fromDb).toList();
  }

  Future<CourseModel?> getLocalCourseDetail(String courseId) async {
    final row = await _db.getCourseById(courseId);

    if (row == null) return null;

    return CourseModel.fromDb(row);
  }

  Future<List<LessonModel>> getLocalLessons(String courseId) async {
    final rows = await _db.getLessonsByCourse(courseId);

    return rows.map((row) => LessonModel.fromDb(row)).toList();
  }

  // Remote API -> save to SQLite

  Future<List<CourseModel>> fetchCourses({
    int page = 1,
    int limit = 20,
    String? q,
    String? category,
    String? level,
    String? status,
    String? instructorId,
    String sort = 'newest',
  }) async {
    final response = await _api.get(
      AppUrl.courses,
      query: {
        'page': page,
        'limit': limit,
        'q': q,
        'category': category,
        'level': level,
        'status': status,
        'instructorId': instructorId,
        'sort': sort,
      },
    );

    final courses = _listFrom(response).map(CourseModel.fromJson).toList();

    if (courses.isNotEmpty) {
      await _db.saveCourses(courses.map((course) => course.toDb()).toList());
    }

    return courses;
  }

  Future<List<EnrolledCourseModel>> fetchMyCourses({
    int page = 1,
    int limit = 20,
    String? q,
  }) async {
    final response = await _api.get(
      AppUrl.myCourses,
      query: {'page': page, 'limit': limit, 'q': q},
    );

    final items = _listFrom(
      response,
    ).map(EnrolledCourseModel.fromJson).toList();

    await _db.saveEnrolledCourses(items.map((item) => item.toDb()).toList());

    return items;
  }

  Future<CourseModel> getCourseDetail(String courseId) async {
    final response = await _api.get(AppUrl.courseDetail(courseId));

    final course = CourseModel.fromJson(_dataMapFrom(response));

    await _db.saveCourses([course.toDb()]);

    return course;
  }

  Future<List<LessonModel>> getCourseLessons(String courseId) async {
    final response = await _api.get(AppUrl.courseLessons(courseId));

    final lessons = _listFrom(response).map(LessonModel.fromJson).toList();

    lessons.sort((a, b) => a.position.compareTo(b.position));

    await _db.saveLessons(
      courseId,
      lessons.map((lesson) => lesson.toDb()).toList(),
    );

    return lessons;
  }

  // Enrollment

  Future<void> enrollCourse(String courseId) async {
    await _api.post(AppUrl.enrollCourse(courseId));

    await _db.markCourseEnrolled(courseId);
  }
}
