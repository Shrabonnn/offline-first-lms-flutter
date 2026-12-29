import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../res/app_colors.dart';
import '../../utils/app_size.dart';
import '../../utils/snackbar.dart';
import '../courses/courses_view.dart';
import '../profile/profile_view.dart';
import 'home_view.dart';

class NavBarView extends StatefulWidget {
  const NavBarView({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<NavBarView> createState() => _NavBarViewState();
}

class _NavBarViewState extends State<NavBarView> {
  late int _index;
  DateTime? _lastBackPressTime;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  void _switchTab(int i) {
    if (_index == i) return;
    setState(() {
      _index = i;
      _lastBackPressTime = null; // tab change korle exit timer reset
    });
  }

  void _handleBackPress() {
    // Courses (1) ba Profile (2) theke back korle Home (0)-e jabe
    if (_index != 0) {
      _switchTab(0);
      return;
    }

    // Home-e 2 second-er moddhe duibar back chaple app exit hobe
    final now = DateTime.now();
    final shouldExit = _lastBackPressTime != null &&
        now.difference(_lastBackPressTime!) <= const Duration(seconds: 2);

    if (shouldExit) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      SystemNavigator.pop();
      return;
    }

    _lastBackPressTime = now;
    SnackBarMessage.showSnackBar(
      context,
      'Press back again to exit',
      type: SnackBarType.info,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeView(onSeeAllTap: () => _switchTab(1)),
      const CoursesView(),
      const ProfileView(),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: screens),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: AppColors.card,
              indicatorColor: AppColors.primaryLight,
              surfaceTintColor: Colors.transparent,
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return TextStyle(
                  fontSize: AppSizes.caption,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                );
              }),
              iconTheme: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return IconThemeData(
                  size: AppSizes.iconNav,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                );
              }),
            ),
            child: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _switchTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book_rounded),
                  label: 'Courses',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}