class LessonProgressModel {
  final String lessonId;
  final String courseId;
  final int positionSeconds;
  final int durationSeconds;
  final bool completed;
  final String? updatedAt;

  const LessonProgressModel({
    required this.lessonId,
    required this.courseId,
    this.positionSeconds = 0,
    this.durationSeconds = 0,
    this.completed = false,
    this.updatedAt,
  });

  LessonProgressModel copyWith({
    int? positionSeconds,
    int? durationSeconds,
    bool? completed,
    String? updatedAt,
  }) {
    return LessonProgressModel(
      lessonId: lessonId,
      courseId: courseId,
      positionSeconds: positionSeconds ?? this.positionSeconds,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      completed: completed ?? this.completed,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory LessonProgressModel.fromDb(Map<String, dynamic> row) {
    return LessonProgressModel(
      lessonId: (row['lesson_id'] ?? '').toString(),
      courseId: (row['course_id'] ?? '').toString(),
      positionSeconds: (row['position_seconds'] as num?)?.toInt() ?? 0,
      durationSeconds: (row['duration_seconds'] as num?)?.toInt() ?? 0,
      completed: (row['completed'] as num?)?.toInt() == 1,
      updatedAt: row['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toDb() => {
    'lesson_id': lessonId,
    'course_id': courseId,
    'position_seconds': positionSeconds,
    'duration_seconds': durationSeconds,
    'completed': completed ? 1 : 0,
    'updated_at': updatedAt ?? DateTime.now().toIso8601String(),
  };

  Map<String, dynamic> toApiJson() => {
    'positionSeconds': positionSeconds,
    'durationSeconds': durationSeconds,
    'completed': completed,
  };
}