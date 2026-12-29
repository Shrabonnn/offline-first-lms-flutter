class AppUrl {
  AppUrl._();

  static const String baseUrl = 'https://jobs-task-api.bornocode.com';
  static const String api = '$baseUrl/api/v1';
  static const String ws = 'wss://jobs-task-api.bornocode.com/ws';

  // Auth
  static String get _auth => '$api/auth';
  static String get login => '$_auth/login';
  static String get refresh => '$_auth/refresh';
  static String get logout => '$_auth/logout';

  // Profile
  static String get me => '$api/me';

  // Courses & Lessons
  static String get courses => '$api/courses';
  static String courseDetail(String id) => '$api/courses/$id';
  static String courseLessons(String id) => '$api/courses/$id/lessons';
  static String enrollCourse(String id) => '$api/courses/$id/enroll';

  // Learning
  static String get myCourses => '$api/me/courses';

  // Offline Sync
  static String get syncPush => '$api/sync/push';
  static String get syncPull => '$api/sync/pull';

  static String lessonPlayback(String lessonId) => '$api/lessons/$lessonId/playback';
  static String lessonProgress(String lessonId) => '$api/lessons/$lessonId/progress';



  static const String authLogout = '$api/auth/logout';
}