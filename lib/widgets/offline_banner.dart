import 'package:flutter/material.dart';
import 'package:lms_app/res/app_colors.dart';
import 'package:lms_app/utils/app_size.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.cardPadding,
        vertical: AppSizes.smallPadding + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.offlineBg,
        borderRadius: BorderRadius.circular(AppSizes.inputRadius),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            color: Colors.amber,
            size: AppSizes.icon,
          ),
          const SizedBox(width: AppSizes.itemGap),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You are offline',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: AppSizes.label,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Showing saved courses. Progress syncs later.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: AppSizes.small,
                  ),
                ),
              ],
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: Colors.amber),
              child: const Text(
                'Retry',
                style: TextStyle(fontSize: AppSizes.label),
              ),
            ),
        ],
      ),
    );
  }
}