class LessonModel {
  final String id;
  final String courseId;
  final String title;
  final String type;
  final String content;
  final String? mediaId;
  final int durationSeconds;
  final int position;
  final bool isPreview;
  final bool isLocked;
  final int rev;
  final String? createdAt;
  final String? updatedAt;

  const LessonModel({
    required this.id,
    required this.courseId,
    required this.title,
    required this.type,
    required this.content,
    this.mediaId,
    this.durationSeconds = 0,
    this.position = 0,
    this.isPreview = false,
    this.isLocked = false,
    this.rev = 0,
    this.createdAt,
    this.updatedAt,
  });

  factory LessonModel.fromJson(Map<String, dynamic> json) {
    return LessonModel(
      id: (json['id'] ?? '').toString(),
      courseId: (json['courseId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      type: (json['type'] ?? 'video').toString(),
      content: (json['content'] ?? '').toString(),
      mediaId: json['mediaId']?.toString(),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      position: (json['position'] as num?)?.toInt() ?? 0,
      isPreview: json['isPreview'] == true,
      isLocked: json['isLocked'] == true,
      rev: (json['rev'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  factory LessonModel.fromDb(Map<String, dynamic> row) {
    return LessonModel(
      id: (row['id'] ?? '').toString(),
      courseId: (row['course_id'] ?? '').toString(),
      title: (row['title'] ?? '').toString(),
      type: (row['type'] ?? 'video').toString(),
      content: (row['content'] ?? '').toString(),
      mediaId: row['media_id']?.toString(),
      durationSeconds: (row['duration_seconds'] as num?)?.toInt() ?? 0,
      position: (row['position'] as num?)?.toInt() ?? 0,
      isPreview: (row['is_preview'] as num?)?.toInt() == 1,
      isLocked: (row['is_locked'] as num?)?.toInt() == 1,
      rev: (row['rev'] as num?)?.toInt() ?? 0,
      createdAt: row['created_at']?.toString(),
      updatedAt: row['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toDb() => {
    'id': id,
    'course_id': courseId,
    'title': title,
    'type': type,
    'content': content,
    'media_id': mediaId,
    'duration_seconds': durationSeconds,
    'position': position,
    'is_preview': isPreview ? 1 : 0,
    'is_locked': isLocked ? 1 : 0,
    'rev': rev,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}