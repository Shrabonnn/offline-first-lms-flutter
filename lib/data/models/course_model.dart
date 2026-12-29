class CourseModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final String level;
  final String status;
  final String? thumbnailUrl;
  final String instructorId;
  final String instructorName;
  final int lessonCount;
  final int studentCount;
  final bool isEnrolled;
  final bool isBookmarked;
  final num price;
  final double ratingAverage;
  final int ratingCount;
  final int rev;
  final String? createdAt;
  final String? updatedAt;

  const CourseModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.level,
    required this.status,
    this.thumbnailUrl,
    required this.instructorId,
    required this.instructorName,
    this.lessonCount = 0,
    this.studentCount = 0,
    this.isEnrolled = false,
    this.isBookmarked = false,
    this.price = 0,
    this.ratingAverage = 0,
    this.ratingCount = 0,
    this.rev = 0,
    this.createdAt,
    this.updatedAt,
  });

  bool get isPaid => price > 0;

  CourseModel copyWith({bool? isEnrolled}) {
    return CourseModel(
      id: id,
      title: title,
      description: description,
      category: category,
      level: level,
      status: status,
      thumbnailUrl: thumbnailUrl,
      instructorId: instructorId,
      instructorName: instructorName,
      lessonCount: lessonCount,
      studentCount: studentCount,
      isEnrolled: isEnrolled ?? this.isEnrolled,
      isBookmarked: isBookmarked,
      price: price,
      ratingAverage: ratingAverage,
      ratingCount: ratingCount,
      rev: rev,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    return CourseModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      level: (json['level'] ?? 'beginner').toString(),
      status: (json['status'] ?? 'published').toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      instructorId: (json['instructorId'] ?? '').toString(),
      instructorName: (json['instructorName'] ?? '').toString(),
      lessonCount: (json['lessonCount'] as num?)?.toInt() ?? 0,
      studentCount: (json['studentCount'] as num?)?.toInt() ?? 0,
      isEnrolled: json['isEnrolled'] == true,
      isBookmarked: json['isBookmarked'] == true,
      price: (json['price'] as num?) ?? 0,
      ratingAverage: (json['ratingAverage'] as num?)?.toDouble() ?? 0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      rev: (json['rev'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  factory CourseModel.fromDb(Map<String, dynamic> row) {
    return CourseModel(
      id: (row['id'] ?? '').toString(),
      title: (row['title'] ?? '').toString(),
      description: (row['description'] ?? '').toString(),
      category: (row['category'] ?? '').toString(),
      level: (row['level'] ?? 'beginner').toString(),
      status: (row['status'] ?? 'published').toString(),
      thumbnailUrl: row['thumbnail_url']?.toString(),
      instructorId: (row['instructor_id'] ?? '').toString(),
      instructorName: (row['instructor_name'] ?? '').toString(),
      lessonCount: (row['lesson_count'] as num?)?.toInt() ?? 0,
      studentCount: (row['student_count'] as num?)?.toInt() ?? 0,
      isEnrolled: (row['is_enrolled'] as num?)?.toInt() == 1,
      isBookmarked: (row['is_bookmarked'] as num?)?.toInt() == 1,
      price: (row['price'] as num?) ?? 0,
      ratingAverage: (row['rating_average'] as num?)?.toDouble() ?? 0,
      ratingCount: (row['rating_count'] as num?)?.toInt() ?? 0,
      rev: (row['rev'] as num?)?.toInt() ?? 0,
      createdAt: row['created_at']?.toString(),
      updatedAt: row['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toDb() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'level': level,
    'status': status,
    'thumbnail_url': thumbnailUrl,
    'instructor_id': instructorId,
    'instructor_name': instructorName,
    'lesson_count': lessonCount,
    'student_count': studentCount,
    'is_enrolled': isEnrolled ? 1 : 0,
    'is_bookmarked': isBookmarked ? 1 : 0,
    'price': price.toDouble(),
    'rating_average': ratingAverage,
    'rating_count': ratingCount,
    'rev': rev,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}