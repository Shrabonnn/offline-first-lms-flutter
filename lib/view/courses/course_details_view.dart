import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/connectivity_service.dart';
import '../../data/models/course_model.dart';
import '../../res/app_colors.dart';
import '../../routes/routes_name.dart';
import '../../utils/app_size.dart';
import '../../utils/snackbar.dart';
import '../../viewmodel/course_viewmodel.dart';
import '../../viewmodel/home_viewmodel.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text.dart';
import '../../widgets/state_views.dart';

class CourseDetailsView extends StatefulWidget {
  const CourseDetailsView({
    super.key,
    required this.courseId,
    this.fallbackCourse,
  });

  final String courseId;
  final CourseModel? fallbackCourse;

  @override
  State<CourseDetailsView> createState() => _CourseDetailsViewState();
}

class _CourseDetailsViewState extends State<CourseDetailsView> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CourseViewModel>().loadCourseDetail(
        widget.courseId,
        fallback: widget.fallbackCourse,
      );
    });
  }

  String _formatSec(int seconds) {
    final m = (seconds ~/ 60).remainder(60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _onRefresh() async {
    final msg = await context.read<CourseViewModel>().refreshCourseDetail(
      widget.courseId,
    );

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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CourseViewModel>();
    final course = vm.selectedCourse ?? widget.fallbackCourse;
    final lessons = vm.lessons;
    final isEnrolling = vm.enrollingCourseId == widget.courseId;

    return Scaffold(
      appBar: AppBar(
        title: AppText(
          course?.title ?? 'Course Details',
          size: AppSizes.sectionTitle,
          weight: FontWeight.w600,
          maxLines: 1,
        ),
      ),
      body: SafeArea(
        child: vm.detailLoading && course == null
            ? const LoadingStateView()
            : vm.detailError != null && course == null
            ? ErrorStateView(
          title: 'Could not load course',
          subtitle: vm.detailError!,
          onRetry: () => vm.loadCourseDetail(
            widget.courseId,
            fallback: widget.fallbackCourse,
          ),
        )
            : RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppSizes.pagePadding,
            children: [
              if (course != null) ...[
                AppText(
                  course.title,
                  size: AppSizes.sectionTitle,
                  weight: FontWeight.w600,
                ),
                const SizedBox(height: AppSizes.smallGap),
                AppText(
                  '${course.instructorName} · ${course.level} · ${course.lessonCount} lessons',
                  size: AppSizes.label,
                  color: AppColors.textSecondary,
                ),
                if (course.description.isNotEmpty) ...[
                  const SizedBox(height: AppSizes.itemGap),
                  AppText(course.description, size: AppSizes.body),
                ],
                const SizedBox(height: AppSizes.itemGap),
                if (!course.isEnrolled)
                  AppButton(
                    text: course.isPaid
                        ? 'Paid course (${course.price})'
                        : 'Enroll for free',
                    isLoading: isEnrolling,
                    onPressed: course.isPaid
                        ? null
                        : () => _onEnroll(course),
                  ),
                const SizedBox(height: AppSizes.sectionGap),
              ],
              const AppText(
                'Lessons',
                size: AppSizes.sectionTitle,
                weight: FontWeight.w600,
              ),
              const SizedBox(height: AppSizes.smallPadding),
              if (vm.detailLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: LoadingStateView(),
                )
              else if (lessons.isEmpty)
                const EmptyStateView(
                  title: 'No lessons yet',
                  subtitle: 'Lessons will appear here once published.',
                )
              else
                ...lessons.map((lesson) {
                  final progress = vm.lessonProgress[lesson.id];
                  final totalSec =
                      progress?.durationSeconds ?? lesson.durationSeconds;
                  final watchedSec = progress?.positionSeconds ?? 0;
                  final isDone = progress?.completed ?? false;
                  final ratio = isDone
                      ? 1.0
                      : (totalSec > 0
                      ? (watchedSec / totalSec).clamp(0.0, 1.0)
                      : 0.0);

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      child: AppText('${lesson.position + 1}'),
                    ),
                    title: AppText(lesson.title, weight: FontWeight.w500),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            AppText(
                              lesson.type,
                              size: AppSizes.small,
                              color: AppColors.textSecondary,
                            ),
                            AppText(
                              isDone
                                  ? 'Completed'
                                  : totalSec > 0
                                  ? '${_formatSec(watchedSec)} / ${_formatSec(totalSec)}'
                                  : '${(ratio * 100).toStringAsFixed(0)}%',
                              size: AppSizes.small,
                              color: isDone
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 5,
                            backgroundColor: Colors.black12,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    trailing: Icon(
                      lesson.isLocked && !lesson.isPreview
                          ? Icons.lock_outline_rounded
                          : Icons.play_circle_outline_rounded,
                    ),
                    onTap: () async {
                      if (!ConnectivityService.instance.isOnline) {
                        SnackBarMessage.showSnackBar(
                          context,
                          'No internet connection to play this lesson.',
                          type: SnackBarType.warning,
                        );
                        return;
                      }

                      final targetCourseId = course?.id ?? widget.courseId;

                      final courseVm = context.read<CourseViewModel>();
                      final homeVm = context.read<HomeViewModel>();

                      await Navigator.pushNamed(
                        context,
                        RoutesName.playerScreen,
                        arguments: {
                          'courseId': targetCourseId,
                          'courseTitle': course?.title ?? '',
                          'lessonId': lesson.id,
                          'lessonTitle': lesson.title,
                          'type': lesson.type,
                          'content': lesson.content,
                          'mediaId': lesson.mediaId,
                        },
                      );

                      if (!mounted) return;
                      await courseVm.loadCourseDetail(
                        targetCourseId,
                        fallback: course,
                      );
                      if (!mounted) return;
                      await homeVm.syncCourseProgressFromLocal(
                        targetCourseId,
                        totalLessons: lessons.length,
                      );
                    },
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}