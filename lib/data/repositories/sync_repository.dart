
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/database/app_db.dart';
import '../../core/network/api_client.dart';
import '../../res/app_url.dart';

class SyncRepository {
  final ApiClient _api;
  final AppDb _db;

  SyncRepository({ApiClient? apiClient, AppDb? db})
      : _api = apiClient ?? ApiClient.instance,
        _db = db ?? AppDb.instance;

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Future<void>? _syncFuture;

  Future<int> getPendingCount() => _db.getPendingSyncCount();

  Future<Map<String, dynamic>> fetchMe() async {
    final res = await _api.get('${AppUrl.api}/me');

    if (res is Map && res['data'] is Map) {
      return Map<String, dynamic>.from(res['data'] as Map);
    }

    return const <String, dynamic>{};
  }

  Future<void> _upsertProgressFromRecord(Map rec) async {
    final lessonId = (rec['lessonId'] ?? rec['lesson_id'] ?? '').toString();
    final courseId = (rec['courseId'] ?? rec['course_id'] ?? '').toString();

    if (lessonId.isEmpty || courseId.isEmpty) return;

    final pos = (rec['positionSeconds'] ?? rec['position_seconds'] ?? 0);
    final dur = (rec['durationSeconds'] ?? rec['duration_seconds'] ?? 0);

    final status = (rec['status'] ?? '').toString();

    final completed = rec['completed'] == true ||
        rec['completed'] == 1 ||
        status == 'completed';

    await _db.saveLessonProgress({
      'lesson_id': lessonId,
      'course_id': courseId,
      'position_seconds': pos is num
          ? pos.toInt()
          : int.tryParse(pos.toString()) ?? 0,
      'duration_seconds': dur is num
          ? dur.toInt()
          : int.tryParse(dur.toString()) ?? 0,
      'completed': completed ? 1 : 0,
      'updated_at': (
          rec['updatedAt'] ??
              rec['updated_at'] ??
              DateTime.now().toIso8601String()
      ).toString(),
    });
  }

  Future<void> pushAndPullAll() {
    return _syncFuture ??= _runSync().whenComplete(() {
      _syncFuture = null;
    });
  }

  Future<void> _runSync() async {
    final pending = await _db.getPendingSyncMutations();

    // PUSH pending mutations
    if (pending.isNotEmpty) {
      final mutations = <Map<String, dynamic>>[];

      for (final row in pending) {
        final id = row['mutation_id'].toString();

        if (!_uuidRegex.hasMatch(id)) {
          debugPrint('Invalid mutation UUID: $id');
          continue;
        }

        try {
          final decoded = jsonDecode(
            row['payload_json'].toString(),
          );

          if (decoded is! Map) continue;

          mutations.add({
            'mutationId': id,
            'type': row['type'].toString(),
            'data': Map<String, dynamic>.from(decoded),
          });
        } catch (e) {
          debugPrint('Invalid mutation payload ($id): $e');
        }
      }

      if (mutations.isNotEmpty) {
        final res = await _api.post(
          AppUrl.syncPush,
          body: {'mutations': mutations},
        );

        final results = (res is Map && res['data'] is Map)
            ? (res['data']['results'] as List? ?? const [])
            : const [];

        for (final item in results) {
          if (item is! Map) continue;

          final id = (item['mutationId'] ?? '').toString();
          final status = (item['status'] ?? '').toString();

          if (id.isEmpty) continue;

          if (status == 'applied' ||
              status == 'conflict' ||
              status == 'rejected') {
            if ((status == 'applied' || status == 'conflict') &&
                item['record'] is Map) {
              await _upsertProgressFromRecord(item['record'] as Map);
            }

            await _db.deleteSyncMutation(id);

            if (status == 'rejected') {
              debugPrint(
                'Sync mutation rejected: ${item['error']}',
              );
            }
          }
        }
      }
    }

    // PULL remote changes
    String? cursor = await _db.getMeta('sync_cursor');
    bool hasMore = true;
    int guards = 0;

    while (hasMore && guards < 25) {
      guards++;

      final query = cursor == null || cursor.isEmpty
          ? '${AppUrl.syncPull}?limit=200'
          : '${AppUrl.syncPull}?limit=200&cursor=${Uri.encodeQueryComponent(cursor)}';

      final res = await _api.get(query);

      final data = (res is Map && res['data'] is Map)
          ? Map<String, dynamic>.from(res['data'] as Map)
          : const <String, dynamic>{};

      final changes = data['changes'] as List? ?? const [];

      for (final ch in changes) {
        if (ch is! Map) continue;

        final entity = (ch['entity'] ?? '').toString();
        final op = (ch['op'] ?? '').toString();
        final rec = ch['record'];

        if (op != 'delete' &&
            rec is Map &&
            (entity.contains('progress') || entity == 'lesson_progress')) {
          await _upsertProgressFromRecord(rec);
        }
      }

      hasMore = data['hasMore'] == true;

      final nextCursor = data['cursor']?.toString();

      if (nextCursor == null || nextCursor.isEmpty) {
        if (hasMore) {
          debugPrint('Sync stopped: missing next cursor');
        }
        break;
      }

      if (nextCursor == cursor) {
        debugPrint('Sync stopped: cursor did not change');
        break;
      }

      cursor = nextCursor;

      await _db.setMeta('sync_cursor', nextCursor);
    }

    if (hasMore && guards >= 25) {
      debugPrint('Sync stopped: pagination limit reached');
    }
  }

  Future<void> logoutDevice() async {
    try {
      await _api.post(AppUrl.authLogout);
    } catch (e) {
      debugPrint('Logout API warning: $e');
    }
  }
}
