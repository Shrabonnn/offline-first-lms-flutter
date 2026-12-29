import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../res/app_colors.dart';
import '../../routes/routes_name.dart';
import '../../utils/app_size.dart';
import '../../utils/snackbar.dart';
import '../../viewmodel/course_viewmodel.dart';
import '../../viewmodel/home_viewmodel.dart';
import '../../viewmodel/profile_viewmodel.dart';
import '../../widgets/app_button.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfileViewModel>().loadProfile();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<ProfileViewModel>().loadProfile();
    }
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'ST';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length.clamp(1, 2))
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _syncNow() async {
    final vm = context.read<ProfileViewModel>();
    final err = await vm.syncNow();
    if (!mounted) return;

    await context.read<HomeViewModel>().loadHome();
    if (!mounted) return;

    SnackBarMessage.showSnackBar(
      context,
      err ?? 'All progress synced!',
      type: err == null ? SnackBarType.success : SnackBarType.warning,
    );
  }

  Future<void> _performLogout() async {
    final profileVm = context.read<ProfileViewModel>();
    final homeVm = context.read<HomeViewModel>();
    final courseVm = context.read<CourseViewModel>();

    await profileVm.logout();
    homeVm.clearData();
    courseVm.clearData();

    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      RoutesName.loginScreen,
          (route) => false,
    );
  }

  Future<void> _onLogoutTap() async {
    final pendingCount = context.read<ProfileViewModel>().pendingSyncCount;

    if (pendingCount == 0) {
      await _performLogout();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Unsynced data found',
          style: TextStyle(
            fontSize: AppSizes.sectionTitle,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'You have $pendingCount unsynced update(s). Logout anyway?',
          style: const TextStyle(fontSize: AppSizes.body),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: AppSizes.label),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text(
              'Logout anyway',
              style: TextStyle(fontSize: AppSizes.label),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _performLogout();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final pendingCount = vm.pendingSyncCount;
    final hasPending = pendingCount > 0;
    final displayName = vm.name.trim().isEmpty ? 'Student' : vm.name.trim();
    final displayEmail =
    vm.email.trim().isEmpty ? 'No email available' : vm.email.trim();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Profile'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: vm.loadProfile,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppSizes.pagePadding,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.cardPadding),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppSizes.cardRadius),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: AppSizes.avatarLarge,
                      height: AppSizes.avatarLarge,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _initials(displayName),
                        style: const TextStyle(
                          fontSize: AppSizes.appBarTitle,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.cardPadding),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: AppSizes.sectionTitle,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSizes.smallGap),
                          Text(
                            displayEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: AppSizes.body,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.itemGap),
              Container(
                padding: const EdgeInsets.all(AppSizes.cardPadding),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppSizes.cardRadius),
                  border: Border.all(
                    color: hasPending
                        ? AppColors.warning.withValues(alpha: 0.45)
                        : AppColors.success.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          hasPending
                              ? Icons.sync_problem_rounded
                              : Icons.cloud_done_rounded,
                          color: hasPending
                              ? AppColors.warning
                              : AppColors.success,
                          size: AppSizes.icon,
                        ),
                        const SizedBox(width: AppSizes.smallPadding),
                        Expanded(
                          child: Text(
                            hasPending
                                ? 'Pending sync: $pendingCount update(s)'
                                : 'All progress synced',
                            style: const TextStyle(
                              fontSize: AppSizes.buttonText,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.smallGap),
                    Text(
                      hasPending
                          ? 'Your app auto-syncs when online. You can also retry now.'
                          : 'Progress syncs automatically in the background.',
                      style: const TextStyle(
                        fontSize: AppSizes.label,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (hasPending) ...[
                      const SizedBox(height: AppSizes.cardPadding),
                      AppButton(
                        text: 'Sync now',
                        icon: Icons.sync_rounded,
                        isLoading: vm.syncing,
                        onPressed: vm.syncing ? null : _syncNow,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.sectionGap),
              AppButton(
                text: 'Logout',
                color: AppColors.error,
                icon: Icons.logout_rounded,
                isLoading: vm.loggingOut,
                onPressed: vm.loggingOut ? null : _onLogoutTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}