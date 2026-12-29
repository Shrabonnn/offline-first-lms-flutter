import 'package:flutter/material.dart';

import '../data/models/course_model.dart';
import 'app_page_route.dart';
import 'routes_name.dart';
import '../view/auth/login_view.dart';
import '../view/courses/course_details_view.dart';
import '../view/home/nav_bar_view.dart';
import '../view/player/player_view.dart';

class Routes {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    Route<dynamic> go(
        Widget page, [
          AppTransition t = AppTransition.slide,
        ]) =>
        AppPageRoute<dynamic>(
          page: page,
          settings: settings,
          transition: t,
        );

    final rawArgs = settings.arguments;
    final args = rawArgs is Map ? rawArgs : null;

    switch (settings.name) {
    // Auth
      case RoutesName.loginScreen:
        return go(const LoginView(), AppTransition.fade);

    // Main app (bottom nav)
      case RoutesName.homeScreen:
        return go(const NavBarView(), AppTransition.fade);

    // Courses
      case RoutesName.coursesScreen:
        return go(
          const NavBarView(initialIndex: 1),
          AppTransition.fade,
        );

      case RoutesName.courseDetailsScreen:
        final courseId = (args?['courseId'] ?? '').toString();

        final fallback = args?['course'] is CourseModel
            ? args!['course'] as CourseModel
            : CourseModel(
          id: courseId,
          title: (args?['title'] as String?) ?? 'Course Details',
          description: '',
          category: '',
          level: 'beginner',
          status: 'published',
          instructorId: '',
          instructorName: (args?['instructor'] as String?) ?? '',
          isEnrolled: args?['isEnrolled'] as bool? ?? false,
          price: (args?['isPaid'] as bool? ?? false) ? 1 : 0,
        );

        return go(
          CourseDetailsView(
            courseId: courseId,
            fallbackCourse: fallback,
          ),
        );

    // Player
      case RoutesName.playerScreen:
        return go(
          PlayerView(
            courseId: (args?['courseId'] ?? '').toString(),
            courseTitle: args?['courseTitle'] as String? ?? 'Course',
            lessonId: (args?['lessonId'] ?? '').toString(),
            lessonTitle: args?['lessonTitle'] as String? ?? 'Lesson',
            type: args?['type'] as String? ?? 'video',
            content: args?['content'] as String? ?? '',
            mediaId: args?['mediaId'] as String?,
          ),
          AppTransition.slideUp,
        );

    // Profile
      case RoutesName.profileScreen:
        return go(
          const NavBarView(initialIndex: 2),
          AppTransition.fade,
        );

      default:
        return go(
          Scaffold(
            body: Center(
              child: Text('No route: ${settings.name}'),
            ),
          ),
        );
    }
  }
}