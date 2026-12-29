import 'package:flutter/material.dart';

enum AppTransition { none, fade, slide, slideUp, scale }

class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({
    required Widget page,
    super.settings,
    AppTransition transition = AppTransition.slide,
  }) : super(
    transitionDuration: transition == AppTransition.none
        ? Duration.zero
        : const Duration(milliseconds: 240),
    reverseTransitionDuration: transition == AppTransition.none
        ? Duration.zero
        : const Duration(milliseconds: 200),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return switch (transition) {
        AppTransition.none => child,
        AppTransition.fade =>
            FadeTransition(opacity: animation, child: child),
        AppTransition.slide => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
        AppTransition.slideUp => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
        AppTransition.scale => ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(animation),
          child: child,
        ),
      };
    },
  );
}