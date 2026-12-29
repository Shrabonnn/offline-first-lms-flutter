
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDb {
  AppDb._();

  static final AppDb instance = AppDb._();

  static const String _dbName = 'lms_app.db';
  static const int _dbVersion = 6;

  Database? _db;
  Future<Database>? _databaseFuture;

  Future<Database> get database {
    if (_db != null) return Future.value(_db!);

    _databaseFuture ??= _initDb();
    return _databaseFuture!;
  }

  // ==================== TABLE CREATION ====================

  Future<void> _createLessonProgressTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS lesson_progress (
        lesson_id TEXT PRIMARY KEY,
        course_id TEXT NOT NULL,
        position_seconds INTEGER NOT NULL DEFAULT 0,
        duration_seconds INTEGER NOT NULL DEFAULT 0,
        completed INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT
      )
    ''');
  }

  Future<void> _createSyncQueueTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        mutation_id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_lessons_course_id
      ON lessons(course_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_progress_course_id
      ON lesson_progress(course_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_courses_enrolled
      ON courses(is_enrolled)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_sync_queue_created_at
      ON sync_queue(created_at)
    ''');
  }

  // ==================== DATABASE INITIALIZATION ====================

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    try {
      final db = await openDatabase(
        path,
        version: _dbVersion,

        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE courses (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              description TEXT NOT NULL DEFAULT '',
              category TEXT NOT NULL DEFAULT '',
              level TEXT NOT NULL DEFAULT 'beginner',
              status TEXT NOT NULL DEFAULT 'published',
              thumbnail_url TEXT,
              instructor_id TEXT NOT NULL DEFAULT '',
              instructor_name TEXT NOT NULL DEFAULT '',
              lesson_count INTEGER NOT NULL DEFAULT 0,
              student_count INTEGER NOT NULL DEFAULT 0,
              is_enrolled INTEGER NOT NULL DEFAULT 0,
              is_bookmarked INTEGER NOT NULL DEFAULT 0,
              price REAL NOT NULL DEFAULT 0,
              rating_average REAL NOT NULL DEFAULT 0,
              rating_count INTEGER NOT NULL DEFAULT 0,
              rev INTEGER NOT NULL DEFAULT 0,
              created_at TEXT,
              updated_at TEXT
            )
          ''');

          await db.execute('''
            CREATE TABLE app_meta (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE enrolled_courses (
              course_id TEXT PRIMARY KEY,
              enrollment_id TEXT NOT NULL DEFAULT '',
              title TEXT NOT NULL,
              instructor_name TEXT NOT NULL DEFAULT '',
              thumbnail_url TEXT,
              lesson_count INTEGER NOT NULL DEFAULT 0,
              price REAL NOT NULL DEFAULT 0,
              percent REAL NOT NULL DEFAULT 0,
              updated_at TEXT
            )
          ''');

          await db.execute('''
            CREATE TABLE lessons (
              id TEXT PRIMARY KEY,
              course_id TEXT NOT NULL,
              title TEXT NOT NULL,
              type TEXT NOT NULL DEFAULT 'video',
              content TEXT NOT NULL DEFAULT '',
              media_id TEXT,
              duration_seconds INTEGER NOT NULL DEFAULT 0,
              position INTEGER NOT NULL DEFAULT 0,
              is_preview INTEGER NOT NULL DEFAULT 0,
              is_locked INTEGER NOT NULL DEFAULT 0,
              rev INTEGER NOT NULL DEFAULT 0,
              created_at TEXT,
              updated_at TEXT
            )
          ''');

          await _createLessonProgressTable(db);
          await _createSyncQueueTable(db);
          await _createIndexes(db);
        },

        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS enrolled_courses (
                course_id TEXT PRIMARY KEY,
                enrollment_id TEXT NOT NULL DEFAULT '',
                title TEXT NOT NULL,
                instructor_name TEXT NOT NULL DEFAULT '',
                thumbnail_url TEXT,
                lesson_count INTEGER NOT NULL DEFAULT 0,
                price REAL NOT NULL DEFAULT 0,
                percent REAL NOT NULL DEFAULT 0,
                updated_at TEXT
              )
            ''');
          }

          if (oldVersion < 3) {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS lessons (
                id TEXT PRIMARY KEY,
                course_id TEXT NOT NULL,
                title TEXT NOT NULL,
                type TEXT NOT NULL DEFAULT 'video',
                content TEXT NOT NULL DEFAULT '',
                media_id TEXT,
                duration_seconds INTEGER NOT NULL DEFAULT 0,
                position INTEGER NOT NULL DEFAULT 0,
                is_preview INTEGER NOT NULL DEFAULT 0,
                is_locked INTEGER NOT NULL DEFAULT 0,
                rev INTEGER NOT NULL DEFAULT 0,
                created_at TEXT,
                updated_at TEXT
              )
            ''');
          }

          if (oldVersion < 4) {
            await _createLessonProgressTable(db);
          }

          if (oldVersion < 5) {
            await _createSyncQueueTable(db);
          }

          if (oldVersion < 6) {
            await _createIndexes(db);
          }
        },
      );

      _db = db;
      return db;
    } catch (_) {
      _databaseFuture = null;
      rethrow;
    }
  }

  // ==================== COURSES ====================

  Future<void> saveCourses(
      List<Map<String, dynamic>> rows,
      ) async {
    final db = await database;

    await db.transaction((txn) async {
      final batch = txn.batch();

      for (final row in rows) {
        batch.insert(
          'courses',
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit(noResult: true);
    });
  }

  Future<List<Map<String, dynamic>>> getAllCourses() async {
    final db = await database;

    return db.query(
      'courses',
      orderBy: 'created_at DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getEnrolledCourses() async {
    final db = await database;

    return db.query(
      'courses',
      where: 'is_enrolled = ?',
      whereArgs: [1],
      orderBy: 'updated_at DESC',
    );
  }

  Future<void> markCourseEnrolled(String courseId) async {
    final db = await database;

    await db.update(
      'courses',
      {'is_enrolled': 1},
      where: 'id = ?',
      whereArgs: [courseId],
    );
  }

  // ==================== APP META ====================

  Future<void> setMeta(String key, String value) async {
    final db = await database;

    await db.insert(
      'app_meta',
      {
        'key': key,
        'value': value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getMeta(String key) async {
    final db = await database;

    final rows = await db.query(
      'app_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return rows.first['value']?.toString();
  }

  // ==================== ENROLLED COURSES ====================

  Future<void> saveEnrolledCourses(
      List<Map<String, dynamic>> rows,
      ) async {
    final db = await database;

    await db.transaction((txn) async {
      final batch = txn.batch();

      batch.delete('enrolled_courses');

      for (final row in rows) {
        batch.insert(
          'enrolled_courses',
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit(noResult: true);
    });
  }

  Future<List<Map<String, dynamic>>> getEnrolledCoursesCache() async {
    final db = await database;

    return db.query(
      'enrolled_courses',
      orderBy: 'updated_at DESC',
    );
  }

  // ==================== COURSE DETAIL ====================

  Future<Map<String, dynamic>?> getCourseById(
      String courseId,
      ) async {
    final db = await database;

    final rows = await db.query(
      'courses',
      where: 'id = ?',
      whereArgs: [courseId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return rows.first;
  }

  // ==================== LESSONS ====================

  Future<void> saveLessons(
      String courseId,
      List<Map<String, dynamic>> rows,
      ) async {
    final db = await database;

    await db.transaction((txn) async {
      final batch = txn.batch();

      batch.delete(
        'lessons',
        where: 'course_id = ?',
        whereArgs: [courseId],
      );

      for (final row in rows) {
        batch.insert(
          'lessons',
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit(noResult: true);
    });
  }

  Future<List<Map<String, dynamic>>> getLessonsByCourse(
      String courseId,
      ) async {
    final db = await database;

    return db.query(
      'lessons',
      where: 'course_id = ?',
      whereArgs: [courseId],
      orderBy: 'position ASC',
    );
  }

  // ==================== LESSON PROGRESS ====================

  Future<void> saveLessonProgress(
      Map<String, dynamic> row,
      ) async {
    final db = await database;

    await db.insert(
      'lesson_progress',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> getLessonProgress(
      String lessonId,
      ) async {
    final db = await database;

    final rows = await db.query(
      'lesson_progress',
      where: 'lesson_id = ?',
      whereArgs: [lessonId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return rows.first;
  }

  Future<List<Map<String, dynamic>>> getProgressByCourse(
      String courseId,
      ) async {
    final db = await database;

    return db.query(
      'lesson_progress',
      where: 'course_id = ?',
      whereArgs: [courseId],
    );
  }

  // ==================== OFFLINE SYNC QUEUE ====================

  Future<void> enqueueSyncMutation({
    required String mutationId,
    required String type,
    required String payloadJson,
    required String createdAt,
  }) async {
    final db = await database;

    await db.insert(
      'sync_queue',
      {
        'mutation_id': mutationId,
        'type': type,
        'payload_json': payloadJson,
        'created_at': createdAt,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getPendingSyncMutations() async {
    final db = await database;

    return db.query(
      'sync_queue',
      orderBy: 'created_at ASC',
    );
  }

  Future<int> getPendingSyncCount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM sync_queue',
    );

    return (result.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<void> deleteSyncMutation(String mutationId) async {
    final db = await database;

    await db.delete(
      'sync_queue',
      where: 'mutation_id = ?',
      whereArgs: [mutationId],
    );
  }

  // ==================== CLEAR DATABASE ====================

  Future<void> clearAll() async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete('sync_queue');
      await txn.delete('lesson_progress');
      await txn.delete('lessons');
      await txn.delete('courses');
      await txn.delete('enrolled_courses');
      await txn.delete('app_meta');
    });
  }

  // ==================== CLOSE DATABASE ====================

  Future<void> close() async {
    final db = await database;

    await db.close();

    _db = null;
    _databaseFuture = null;
  }
}
