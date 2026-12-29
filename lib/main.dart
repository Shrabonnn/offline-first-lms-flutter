import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lms_app/viewmodel/course_viewmodel.dart';
import 'package:lms_app/viewmodel/home_viewmodel.dart';
import 'package:lms_app/viewmodel/player_viewmodel.dart';
import 'package:lms_app/viewmodel/profile_viewmodel.dart';
import 'package:provider/provider.dart';

import 'core/network/connectivity_service.dart';
import 'core/network/session_events.dart';
import 'core/storage/token_storage.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/course_repository.dart';
import 'data/repositories/player_repository.dart';
import 'routes/routes.dart';
import 'routes/routes_name.dart';
import 'utils/app_theme.dart';
import 'viewmodel/auth_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ConnectivityService.instance.init();

  // Check if access/refresh token exists before building the app.
  bool hasSession = false;
  try {
    hasSession = await TokenStorage.hasSession();
  } catch (e) {
    debugPrint('Token check failed: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthViewModel(repository: AuthRepository()),
        ),

        ChangeNotifierProvider(
          create: (_) => CourseViewModel(repository: CourseRepository()),
        ),

        ChangeNotifierProvider(
          create: (_) => HomeViewModel(repository: CourseRepository()),
        ),


        ChangeNotifierProvider(
          create: (_) => PlayerViewModel(repository: PlayerRepository()),
        ),

        ChangeNotifierProvider(create: (_) => ProfileViewModel())
      ],
      child: LmsApp(hasSession: hasSession),
    ),
  );
}

class LmsApp extends StatefulWidget {
  const LmsApp({super.key, required this.hasSession});

  final bool hasSession;

  @override
  State<LmsApp> createState() => _LmsAppState();
}

class _LmsAppState extends State<LmsApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  StreamSubscription<SessionEvent>? _sessionSub;

  @override
  void initState() {
    super.initState();

    // Load cached user and verify session when starting directly on Home.
    if (widget.hasSession) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final ok = await context.read<AuthViewModel>().checkLoginStatus();
        if (!ok && mounted) {
          _navKey.currentState?.pushNamedAndRemoveUntil(
            RoutesName.loginScreen,
                (route) => false,
          );
        }
      });
    }

    // Redirect to Login if any later API call reports an ended session.
    _sessionSub = SessionEvents.stream.listen((_) {
      if (!mounted) return;
      final authVm = context.read<AuthViewModel>();
      if (authVm.isStarting || !authVm.isLoggedIn) return;

      authVm.clearSession();
      _navKey.currentState?.pushNamedAndRemoveUntil(
        RoutesName.loginScreen,
            (route) => false,
      );
    });
  }

  @override
  void dispose() {
    _sessionSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final startRoute = widget.hasSession
        ? RoutesName.homeScreen
        : RoutesName.loginScreen;

    return MaterialApp(
      navigatorKey: _navKey,
      title: 'EduReach LMS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: startRoute,
      // Pushes only the chosen start route (prevents a hidden "/" route).
      onGenerateInitialRoutes: (route) => [
        Routes.generateRoute(RouteSettings(name: route)),
      ],
      onGenerateRoute: Routes.generateRoute,
    );
  }
}