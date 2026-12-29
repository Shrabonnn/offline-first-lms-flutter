import 'dart:async';

enum SessionEvent { expired, accountDisabled }

/// ApiClient ekhan theke event emit korbe, AuthGate/ViewModel shune Login-e nibe.
class SessionEvents {
  SessionEvents._();

  static final _controller = StreamController<SessionEvent>.broadcast();

  static Stream<SessionEvent> get stream => _controller.stream;

  static void emit(SessionEvent event) {
    if (!_controller.isClosed) _controller.add(event);
  }
}