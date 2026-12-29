import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/course_model.dart';
import '../../res/app_colors.dart';
import '../../routes/routes_name.dart';
import '../../utils/app_size.dart';
import '../../utils/snackbar.dart';
import '../../viewmodel/course_viewmodel.dart';
import '../../widgets/course_card.dart';
import '../../widgets/state_views.dart';

class CoursesView extends StatefulWidget {
  const CoursesView({super.key});

  @override
  State<CoursesView> createState() => _CoursesViewState();
}

class _CoursesViewState extends State<CoursesView> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CourseViewModel>().loadCourses();
    });
  }

  Future<void> _onRefresh() async {
    final msg = await context.read<CourseViewModel>().refreshCourses();

    if (!mounted || msg == null) return;

    SnackBarMessage.showSnackBar(context, msg, type: SnackBarType.warning);
  }

  Future<void> _onEnroll(CourseModel course) async {
    final msg = await context.read<CourseViewModel>().enrollFreeCourse(course);

    if (!mounted) return;

    if (msg == null) {
      SnackBarMessage.showSnackBar(
        context,
        'Enrolled in ${course.title}!',
        type: SnackBarType.success,
      );
    } else {
      SnackBarMessage.showSnackBar(
        context,
        msg,
        type: course.isPaid ? SnackBarType.warning : SnackBarType.error,
      );
    }
  }

  void _openDetails(CourseModel course) {
    Navigator.pushNamed(
      context,
      RoutesName.courseDetailsScreen,
      arguments: {
        'courseId': course.id,
        'title': course.title,
        'instructor': course.instructorName,
        'isEnrolled': course.isEnrolled,
        'isPaid': course.isPaid,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CourseViewModel>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Courses'),
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            labelStyle: TextStyle(
              fontSize: AppSizes.label,
              fontWeight: FontWeight.w600,
            ),
            tabs: [
              Tab(text: 'My Courses'),
              Tab(text: 'All Courses'),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              _buildList(
                courses: vm.myCourses,
                vm: vm,
                isAllTab: false,
                emptyTitle: 'No enrolled courses',
                emptySubtitle: 'Switch to All Courses to enroll in a course.',
              ),
              _buildList(
                courses: vm.allCourses,
                vm: vm,
                isAllTab: true,
                emptyTitle: 'No courses available',
                emptySubtitle: 'Pull down to refresh when you are online.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList({
    required List<CourseModel> courses,
    required CourseViewModel vm,
    required bool isAllTab,
    required String emptyTitle,
    required String emptySubtitle,
  }) {
    if (vm.loading && vm.allCourses.isEmpty) {
      return const LoadingStateView();
    }

    if (vm.errorMessage != null && vm.allCourses.isEmpty) {
      return ErrorStateView(
        title: 'Could not load courses',
        subtitle: vm.errorMessage!,
        onRetry: _onRefresh,
      );
    }

    if (courses.isEmpty) {
      return RefreshIndicator(
        onRefresh: _onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            EmptyStateView(title: emptyTitle, subtitle: emptySubtitle),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSizes.pagePadding,
        itemCount: courses.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSizes.itemGap),
        itemBuilder: (context, index) {
          final course = courses[index];

          return CourseCard(
            title: course.title,
            instructor: course.instructorName,
            lessonsText: '${course.lessonCount} lessons',
            isEnrolled: course.isEnrolled,
            isPaid: course.isPaid,
            showAction: isAllTab,
            onTap: () => _openDetails(course),
            onActionTap: () => _onEnroll(course),
          );
        },
      ),
    );
  }
}
