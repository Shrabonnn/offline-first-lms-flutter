import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../core/network/connectivity_service.dart';
import '../data/models/lesson_progress_model.dart';
import '../data/repositories/player_repository.dart';

class PlayerViewModel extends ChangeNotifier {
  final PlayerRepository _repo;

  PlayerViewModel({PlayerRepository? repository})
      : _repo = repository ?? PlayerRepository();

  VideoPlayerController? _controller;
  VideoPlayerController? get controller => _controller;

  String _courseId = '';
  String _lessonId = '';
  String _lessonTitle = '';
  String _courseTitle = '';
  String _videoUrl = '';

  bool _initialized = false;
  bool get initialized => _initialized;

  bool _buffering = false;
  bool get buffering => _buffering;

  bool _isOffline = false;
  bool get isOffline => _isOffline;

  bool _savingProgress = false;
  bool get savingProgress => _savingProgress;

  bool _completed = false;
  bool get completed => _completed;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _lastSavedSecond = -1;
  Timer? _periodicSaveTimer;

  String get lessonTitle => _lessonTitle;
  String get courseTitle => _courseTitle;

  Future<void> initLesson({
    required String courseId,
    required String lessonId,
    required String lessonTitle,
    required String courseTitle,
    String? content,
    String? mediaId,
  }) async {
    _disposeController();

    _courseId = courseId;
    _lessonId = lessonId;
    _lessonTitle = lessonTitle;
    _courseTitle = courseTitle;
    _videoUrl = '';
    _errorMessage = null;
    _initialized = false;
    _buffering = false;
    _completed = false;
    _lastSavedSecond = -1;

    final saved = await _repo.getLocalProgress(lessonId);
    final localResume = saved?.positionSeconds ?? 0;
    _completed = saved?.completed ?? false;
    notifyListeners();

    if (!ConnectivityService.instance.isOnline) {
      _isOffline = true;
      _errorMessage = 'Video dekhte internet lagbe';
      notifyListeners();
      return;
    }

    _isOffline = false;
    _buffering = true;
    notifyListeners();

    try {
      final playback = await _repo.getPlayback(lessonId);
      _videoUrl = playback.playableUrl;

      if (_videoUrl.isEmpty && (content ?? '').trim().startsWith('http')) {
        _videoUrl = content!.trim();
      }

      if (_videoUrl.isEmpty) {
        _buffering = false;
        _errorMessage = 'Video stream URL not available for this lesson.';
        notifyListeners();
        return;
      }

      final resumeSeconds = playback.resumeAtSeconds > localResume
          ? playback.resumeAtSeconds
          : localResume;

      await _startController(resumeSeconds: resumeSeconds);
    } catch (e) {
      debugPrint('Playback fetch error: $e');
      _buffering = false;
      _errorMessage = 'Could not load video. Please retry.';
      notifyListeners();
    }
  }

  Future<void> _startController({int resumeSeconds = 0}) async {
    _errorMessage = null;
    _initialized = false;
    _buffering = true;
    notifyListeners();

    try {
      final ctrl = VideoPlayerController.networkUrl(Uri.parse(_videoUrl));
      _controller = ctrl;

      ctrl.addListener(_onControllerTick);
      await ctrl.initialize();

      if (resumeSeconds > 0 && ctrl.value.duration.inSeconds > resumeSeconds) {
        await ctrl.seekTo(Duration(seconds: resumeSeconds));
      }

      _initialized = true;
      _buffering = false;
      await ctrl.play();

      _periodicSaveTimer?.cancel();
      _periodicSaveTimer = Timer.periodic(
        const Duration(seconds: 10),
            (_) => saveCurrentPosition(silent: true),
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Video init error: $e');
      _buffering = false;
      _errorMessage = 'Could not load video. Please retry.';
      notifyListeners();
    }
  }

  void _onControllerTick() {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;

    final val = ctrl.value;
    if (val.hasError) {
      final err = val.errorDescription ?? 'Playback error occurred.';
      debugPrint('Player error ($_videoUrl): $err');
      if (_errorMessage != err || _buffering) {
        _errorMessage = err;
        _buffering = false;
        notifyListeners();
      }
      return;
    }

    final isBuf = val.isBuffering;
    if (isBuf != _buffering) {
      _buffering = isBuf;
      notifyListeners();
    }
  }

  Future<void> togglePlayPause() async {
    final ctrl = _controller;
    if (ctrl == null || !_initialized) return;
    if (ctrl.value.isPlaying) {
      await ctrl.pause();
      await saveCurrentPosition(silent: true);
    } else {
      if (!ConnectivityService.instance.isOnline) {
        _isOffline = true;
        _errorMessage = 'Video dekhte internet lagbe';
        notifyListeners();
        return;
      }
      await ctrl.play();
    }
    notifyListeners();
  }

  Future<String?> retry() async {
    if (!ConnectivityService.instance.isOnline) {
      _isOffline = true;
      _errorMessage = 'Video dekhte internet lagbe';
      notifyListeners();
      return 'Video dekhte internet lagbe';
    }
    final saved = await _repo.getLocalProgress(_lessonId);
    await initLesson(
      courseId: _courseId,
      lessonId: _lessonId,
      lessonTitle: _lessonTitle,
      courseTitle: _courseTitle,
      mediaId: null,
    );
    if (_videoUrl.isEmpty && saved != null && saved.positionSeconds > 0) {
      await _startController(resumeSeconds: saved.positionSeconds);
    }
    return _errorMessage;
  }

  Future<void> saveCurrentPosition({bool silent = false}) async {
    final ctrl = _controller;
    if (_lessonId.isEmpty) return;

    final pos = ctrl?.value.position.inSeconds ?? 0;
    final dur = ctrl?.value.duration.inSeconds ?? 0;
    if (pos == _lastSavedSecond && dur == 0) return;

    _lastSavedSecond = pos;
    if (!silent) {
      _savingProgress = true;
      notifyListeners();
    }

    try {
      await _repo.saveProgress(
        LessonProgressModel(
          lessonId: _lessonId,
          courseId: _courseId,
          positionSeconds: pos,
          durationSeconds: dur,
          completed: _completed,
        ),
      );
    } finally {
      if (!silent) {
        _savingProgress = false;
        notifyListeners();
      }
    }
  }

  Future<String?> markComplete() async {
    if (_lessonId.isEmpty) return null;
    final ctrl = _controller;
    final pos = ctrl?.value.position.inSeconds ?? 0;
    final dur = ctrl?.value.duration.inSeconds ?? 0;

    _completed = true;
    _savingProgress = true;
    notifyListeners();

    try {
      await _repo.saveProgress(
        LessonProgressModel(
          lessonId: _lessonId,
          courseId: _courseId,
          positionSeconds: pos,
          durationSeconds: dur,
          completed: true,
        ),
      );
      return null;
    } catch (e) {
      return 'Could not save completion.';
    } finally {
      _savingProgress = false;
      notifyListeners();
    }
  }

  void _disposeController() {
    _periodicSaveTimer?.cancel();
    _periodicSaveTimer = null;
    final ctrl = _controller;
    _controller = null;
    if (ctrl != null) {
      ctrl.removeListener(_onControllerTick);
      ctrl.dispose();
    }
  }

  @override
  void dispose() {
    saveCurrentPosition(silent: true);
    _disposeController();
    super.dispose();
  }
}