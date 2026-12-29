import 'package:flutter/material.dart';
import 'package:lms_app/res/app_colors.dart';
import 'package:lms_app/utils/app_size.dart';

enum SnackBarType { success, error, warning, info }

class SnackBarMessage {
  static void showSnackBar(
      BuildContext context,
      String message, {
        Color? backgroundColor,
        SnackBarType type = SnackBarType.info,
        Duration duration = const Duration(seconds: 3),
      }) {
    IconData iconData = Icons.info_rounded;
    Color iconColor = AppColors.primary;

    if (type == SnackBarType.success || backgroundColor == Colors.green) {
      iconData = Icons.check_circle_rounded;
      iconColor = AppColors.success;
    } else if (type == SnackBarType.error || backgroundColor == Colors.red) {
      iconData = Icons.error_rounded;
      iconColor = AppColors.error;
    } else if (type == SnackBarType.warning ||
        backgroundColor == Colors.orange) {
      iconData = Icons.warning_rounded;
      iconColor = AppColors.warning;
    } else if (backgroundColor != null) {
      iconColor = backgroundColor;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        duration: duration,
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(
          horizontal: AppSizes.screenPadding,
          vertical: AppSizes.itemGap,
        ),
        padding: EdgeInsets.zero,
        content: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.cardPadding,
            vertical: AppSizes.itemGap,
          ),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppSizes.inputRadius),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.smallGap),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(iconData, color: iconColor, size: AppSizes.icon),
              ),
              const SizedBox(width: AppSizes.itemGap),
              Expanded(
                child: Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppSizes.label,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.smallPadding),
              GestureDetector(
                onTap: messenger.hideCurrentSnackBar,
                child: const Icon(
                  Icons.close,
                  color: AppColors.textSecondary,
                  size: AppSizes.iconSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}