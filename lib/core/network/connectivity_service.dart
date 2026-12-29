import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

class ConnectivityService {
  ConnectivityService._();

  static final ConnectivityService instance = ConnectivityService._();

  final Connectivity _connectivity = Connectivity();
  final _controller = StreamController<bool>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _isOnline = true;

  bool get isOnline => _isOnline;
  Stream<bool> get onStatusChange => _controller.stream;

  Future<void> init() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _setOnline(_hasConnection(results));
    } catch (e) {
      debugPrint('[Connectivity] initial check failed: $e');
    }

    _sub ??= _connectivity.onConnectivityChanged.listen((results) {
      _setOnline(_hasConnection(results));
    });
  }

  bool _hasConnection(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  void _setOnline(bool value) {
    if (_isOnline == value) return;
    _isOnline = value;
    debugPrint('[Connectivity] online: $_isOnline');
    _controller.add(_isOnline);
  }

  void dispose() {
    _sub?.cancel();
    _sub = null;
    _controller.close();
  }
}