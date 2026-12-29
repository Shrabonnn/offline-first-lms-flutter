import 'package:flutter/material.dart';
import 'package:lms_app/res/app_colors.dart';
import 'package:lms_app/utils/app_size.dart';

class CourseCard extends StatelessWidget {
  const CourseCard({
    super.key,
    required this.title,
    required this.instructor,
    required this.lessonsText,
    required this.onTap,
    this.progress,
    this.isPaid = false,
    this.isEnrolled = false,
    this.showAction = false,
    this.onActionTap,
  });

  final String title;
  final String instructor;
  final String lessonsText;
  final double? progress;
  final bool isPaid;
  final bool isEnrolled;
  final bool showAction;
  final VoidCallback onTap;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final badgeLabel =
    isEnrolled ? 'Enrolled' : (isPaid ? 'Paid course' : 'Free');
    final badgeBg =
    isEnrolled || !isPaid ? AppColors.successBg : AppColors.warningBg;
    final badgeColor =
    isEnrolled || !isPaid ? AppColors.success : AppColors.warning;

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppSizes.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(AppSizes.cardPadding),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.cardRadius),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSizes.smallPadding,
                runSpacing: AppSizes.smallGap,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badgeLabel,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: AppSizes.small,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.smallPadding + 2),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: AppSizes.buttonText,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSizes.smallGap),
              Text(
                '$instructor · $lessonsText',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: AppSizes.label,
                  color: AppColors.textSecondary,
                ),
              ),
              if (progress != null) ...[
                const SizedBox(height: AppSizes.itemGap),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppSizes.smallPadding),
                        child: LinearProgressIndicator(
                          value: progress!.clamp(0.0, 1.0),
                          minHeight: 7,
                          backgroundColor: AppColors.muted,
                          valueColor:
                          const AlwaysStoppedAnimation(AppColors.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.smallPadding + 2),
                    Text(
                      '${(progress! * 100).round()}%',
                      style: const TextStyle(
                        fontSize: AppSizes.small,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
              if (showAction && !isEnrolled) ...[
                const SizedBox(height: AppSizes.itemGap),
                Align(
                  alignment: Alignment.centerRight,
                  child: isPaid
                      ? OutlinedButton.icon(
                    onPressed: onActionTap ?? onTap,
                    icon: const Icon(
                      Icons.lock_rounded,
                      size: AppSizes.iconSmall,
                    ),
                    label: const Text(
                      'Paid course',
                      style: TextStyle(fontSize: AppSizes.label),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.warning,
                      side: const BorderSide(color: AppColors.warning),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(AppSizes.inputRadius),
                      ),
                    ),
                  )
                      : ElevatedButton(
                    onPressed: onActionTap ?? onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(AppSizes.inputRadius),
                      ),
                    ),
                    child: const Text(
                      'Enroll',
                      style: TextStyle(fontSize: AppSizes.label),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}