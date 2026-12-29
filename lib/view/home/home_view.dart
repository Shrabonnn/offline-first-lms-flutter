import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../res/app_colors.dart';
import '../../routes/routes_name.dart';
import '../../utils/app_size.dart';
import '../../utils/snackbar.dart';
import '../../viewmodel/auth_viewmodel.dart';
import '../../viewmodel/home_viewmodel.dart';
import '../../widgets/app_text.dart';
import '../../widgets/course_card.dart';
import '../../widgets/offline_banner.dart';
import '../../widgets/state_views.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key, this.onSeeAllTap});

  final VoidCallback? onSeeAllTap;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeViewModel>().loadHome();
    });
  }

  Future<void> _onRefresh() async {
    final homeVm = context.read<HomeViewModel>();
    final msg = await homeVm.refreshHome();
    if (!mounted || msg == null) return;
    SnackBarMessage.showSnackBar(
      context,
      msg,
      type: homeVm.isOffline ? SnackBarType.warning : SnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().currentUser;
    final homeVm = context.watch<HomeViewModel>();

    final firstName = (user?.name.trim().isNotEmpty ?? false)
        ? user!.name.trim().split(' ').first
        : 'Student';

    final items = homeVm.enrolledCourses;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('Hi, $firstName'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppSizes.pagePadding,
            children: [
              if (homeVm.isOffline) ...[
                OfflineBanner(onRetry: _onRefresh),
                const SizedBox(height: AppSizes.sectionGap),
              ],
              Row(
                children: [
                  const Expanded(
                    child:  AppText('Enrolled courses', size: AppSizes.sectionTitle, weight: FontWeight.w600)
                  ),
                  if (widget.onSeeAllTap != null)
                    TextButton(
                      onPressed: widget.onSeeAllTap,
                      child: const AppText('See all', size: AppSizes.label, color: AppColors.primary)
                    ),
                ],
              ),
              const SizedBox(height: AppSizes.smallPadding),
              if (homeVm.loading && items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: LoadingStateView(),
                )
              else if (homeVm.errorMessage != null && items.isEmpty)
                ErrorStateView(
                  title: 'Could not load courses',
                  subtitle: homeVm.errorMessage!,
                  onRetry: _onRefresh,
                )
              else if (items.isEmpty)
                  const EmptyStateView(
                    title: 'No enrolled courses yet',
                    subtitle: 'Go to Courses tab to enroll in a course.',
                  )
                else
                  ...items.map((item) {
                    final course = item.course;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSizes.itemGap),
                      child: CourseCard(
                        title: course.title,
                        instructor: course.instructorName,
                        lessonsText:
                        '${course.lessonCount} lessons · ${item.percent.toStringAsFixed(0)}%',
                        progress: item.progress,
                        isEnrolled: true,
                        isPaid: course.isPaid,
                        onTap: () => Navigator.pushNamed(
                          context,
                          RoutesName.courseDetailsScreen,
                          arguments: {
                            'courseId': course.id,
                            'title': course.title,
                            'instructor': course.instructorName,
                            'isEnrolled': true,
                            'isPaid': course.isPaid,
                          },
                        ),
                      ),
                    );
                  }),
            ],
          ),
        ),
      ),
    );
  }
}