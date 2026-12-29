import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../core/database/app_db.dart';
import '../../core/network/api_client.dart';
import '../../core/network/connectivity_service.dart';
import '../../res/app_url.dart';
import '../models/lesson_progress_model.dart';
import '../models/playback_model.dart';

class PlayerRepository {
  final ApiClient _api;
  final AppDb _db;

  PlayerRepository({ApiClient? apiClient, AppDb? db})
      : _api = apiClient ?? ApiClient.instance,
        _db = db ?? AppDb.instance;

  String _newUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant RFC 4122

    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-'
        '${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-'
        '${h.substring(20, 32)}';
  }

  Future<PlaybackModel> getPlayback(String lessonId) async {
    final response = await _api.get(AppUrl.lessonPlayback(lessonId));
    final data = (response is Map && response['data'] is Map)
        ? Map<String, dynamic>.from(response['data'] as Map)
        : const <String, dynamic>{};
    return PlaybackModel.fromJson(data);
  }

  Future<LessonProgressModel?> getLocalProgress(String lessonId) async {
    final row = await _db.getLessonProgress(lessonId);
    if (row == null) return null;
    return LessonProgressModel.fromDb(row);
  }

  Future<Map<String, LessonProgressModel>> getCourseProgress(
      String courseId,
      ) async {
    final rows = await _db.getProgressByCourse(courseId);

    final map = <String, LessonProgressModel>{};

    for (final row in rows) {
      final item = LessonProgressModel.fromDb(row);
      map[item.lessonId] = item;
    }

    return map;
  }

  Future<void> saveProgress(
      LessonProgressModel progress, {
        bool syncRemote = true,
      }) async {
    await _db.saveLessonProgress(progress.toDb());

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final mutationId = _newUuidV4();

    if (!syncRemote || !ConnectivityService.instance.isOnline) {
      await _db.enqueueSyncMutation(
        mutationId: mutationId,
        type: 'progress.upsert',
        payloadJson: jsonEncode({
          'lessonId': progress.lessonId,
          'courseId': progress.courseId,
          'positionSeconds': progress.positionSeconds,
          'completed': progress.completed,
          'clientUpdatedAt': nowIso,
        }),
        createdAt: nowIso,
      );
      return;
    }

    try {
      await _api.put(
        AppUrl.lessonProgress(progress.lessonId),
        body: {
          'positionSeconds': progress.positionSeconds,
          'completed': progress.completed,
        },
      );
    } catch (e) {
      debugPrint('Remote progress sync failed, queued: $e');
      await _db.enqueueSyncMutation(
        mutationId: mutationId,
        type: 'progress.upsert',
        payloadJson: jsonEncode({
          'lessonId': progress.lessonId,
          'courseId': progress.courseId,
          'positionSeconds': progress.positionSeconds,
          'completed': progress.completed,
          'clientUpdatedAt': nowIso,
        }),
        createdAt: nowIso,
      );
    }
  }
}