import 'course_model.dart';

class EnrolledCourseModel {
  final String enrollmentId;
  final CourseModel course;
  final double percent;
  final String? updatedAt;

  const EnrolledCourseModel({
    required this.enrollmentId,
    required this.course,
    this.percent = 0,
    this.updatedAt,
  });

  double get progress => (percent / 100).clamp(0.0, 1.0);

  factory EnrolledCourseModel.fromJson(Map<String, dynamic> json) {
    final enrollment = json['enrollment'] is Map
        ? Map<String, dynamic>.from(json['enrollment'] as Map)
        : const <String, dynamic>{};
    final rawCourse = json['course'] is Map
        ? Map<String, dynamic>.from(json['course'] as Map)
        : const <String, dynamic>{};

    return EnrolledCourseModel(
      enrollmentId: (enrollment['id'] ?? '').toString(),
      course: CourseModel.fromJson(rawCourse).copyWith(isEnrolled: true),
      percent: (json['percent'] as num?)?.toDouble() ?? 0,
      updatedAt:
      (enrollment['updatedAt'] ?? rawCourse['updatedAt'])?.toString(),
    );
  }

  factory EnrolledCourseModel.fromDb(Map<String, dynamic> row) {
    final course = CourseModel(
      id: (row['course_id'] ?? '').toString(),
      title: (row['title'] ?? '').toString(),
      description: '',
      category: '',
      level: 'beginner',
      status: 'published',
      thumbnailUrl: row['thumbnail_url']?.toString(),
      instructorId: '',
      instructorName: (row['instructor_name'] ?? '').toString(),
      lessonCount: (row['lesson_count'] as num?)?.toInt() ?? 0,
      isEnrolled: true,
      price: (row['price'] as num?) ?? 0,
    );

    return EnrolledCourseModel(
      enrollmentId: (row['enrollment_id'] ?? '').toString(),
      course: course,
      percent: (row['percent'] as num?)?.toDouble() ?? 0,
      updatedAt: row['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toDb() => {
    'course_id': course.id,
    'enrollment_id': enrollmentId,
    'title': course.title,
    'instructor_name': course.instructorName,
    'thumbnail_url': course.thumbnailUrl,
    'lesson_count': course.lessonCount,
    'price': course.price.toDouble(),
    'percent': percent,
    'updated_at': updatedAt ?? course.updatedAt,
  };
}