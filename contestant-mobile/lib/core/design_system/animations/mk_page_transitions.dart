import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../tokens/mk_motion.dart';

/// Luminous Royal fluid GoRouter page transitions (280–420ms, reduced-motion aware).
class MkPageTransitions {
  const MkPageTransitions._();

  static CustomTransitionPage<T> fadeThrough<T>({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<T>(
      key: key,
      transitionDuration: MkMotion.page,
      reverseTransitionDuration: MkMotion.fast,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (MediaQuery.disableAnimationsOf(context)) {
          return child;
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: MkMotion.easeLuminous,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.975, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static CustomTransitionPage<T> sharedAxisHorizontal<T>({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<T>(
      key: key,
      transitionDuration: MkMotion.page,
      reverseTransitionDuration: MkMotion.normal,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (MediaQuery.disableAnimationsOf(context)) {
          return child;
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: MkMotion.easeLuminous,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.05, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Smooth upward entrance with luminous scale settle for stacked journeys.
  static CustomTransitionPage<T> editorialStep<T>({
    required LocalKey key,
    required Widget child,
  }) {
    return CustomTransitionPage<T>(
      key: key,
      transitionDuration: MkMotion.page,
      reverseTransitionDuration: MkMotion.normal,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (MediaQuery.disableAnimationsOf(context)) {
          return child;
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: MkMotion.easeLuminous,
          reverseCurve: MkMotion.easeExit,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static CustomTransitionPage<T> luminousScale<T>({
    required LocalKey key,
    required Widget child,
  }) =>
      fadeThrough<T>(key: key, child: child);

  static CustomTransitionPage<T> goldPage<T>({
    required LocalKey key,
    required Widget child,
  }) =>
      editorialStep<T>(key: key, child: child);
}

/// Imperative Pastel Couture route transition (fade + subtle horizontal slide).
class MkPastelPageRoute<T> extends PageRouteBuilder<T> {
  MkPastelPageRoute({required Widget page})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: MkMotion.page,
          reverseTransitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (MediaQuery.disableAnimationsOf(context)) {
              return child;
            }
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.05, 0),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}
