import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';

/// Shared GoRouter/Navigator helpers preventing dead-end pops or missing stacks.
class MkNavigation {
  const MkNavigation._();

  static const Set<String> _primaryShellPaths = {
    '/home',
    '/journey',
    '/events',
    '/notifications',
    '/profile',
  };

  /// Safely pops the current route, falling back to [fallbackPath] when there
  /// is no back entry (e.g. cold deep-link or post-redirect arrival).
  static void popOrGo(BuildContext context, {String fallbackPath = '/home'}) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(fallbackPath);
      }
      return;
    }
    final navigator = Navigator.maybeOf(context);
    if (navigator != null && navigator.canPop()) {
      navigator.maybePop();
    }
  }

  /// Navigates to [routePath], switching tabs for shell roots and pushing
  /// nested screens or sheets so back navigation returns cleanly.
  static void openRoute(BuildContext context, String routePath) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    if (_primaryShellPaths.contains(routePath)) {
      router.go(routePath);
    } else {
      router.push(routePath);
    }
  }
}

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

  /// Platform-native page route supporting iOS interactive swipe-back and
  /// Android predictive back gestures via [ThemeData.pageTransitionsTheme].
  static Page<T> native<T>({
    required LocalKey key,
    required Widget child,
  }) =>
      MaterialPage<T>(
        key: key,
        child: child,
      );

  static Page<T> sharedAxisHorizontal<T>({
    required LocalKey key,
    required Widget child,
  }) =>
      native<T>(key: key, child: child);

  /// Platform-native pushed transition for stacked application journey steps.
  static Page<T> editorialStep<T>({
    required LocalKey key,
    required Widget child,
  }) =>
      native<T>(key: key, child: child);

  static CustomTransitionPage<T> luminousScale<T>({
    required LocalKey key,
    required Widget child,
  }) =>
      fadeThrough<T>(key: key, child: child);

  static Page<T> goldPage<T>({
    required LocalKey key,
    required Widget child,
  }) =>
      native<T>(key: key, child: child);

  /// Presents a nested/detail route as a Pastel Couture frosted modal bottom sheet
  /// above the shell navigation bar.
  static Page<T> modalSheet<T>({
    required LocalKey key,
    required Widget child,
    double heightFactor = 0.92,
    bool isDark = false,
    bool isFullBleed = false,
  }) =>
      MkModalSheetPage<T>(
        key: key,
        child: child,
        heightFactor: heightFactor,
        isDark: isDark,
        isFullBleed: isFullBleed,
      );
}

/// Custom [Page] backed by [MkPastelSheetRoute] for GoRouter sheet routes.
class MkModalSheetPage<T> extends Page<T> {
  const MkModalSheetPage({
    required this.child,
    this.heightFactor = 0.92,
    this.isDark = false,
    this.isFullBleed = false,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  final Widget child;
  final double heightFactor;
  final bool isDark;
  final bool isFullBleed;

  @override
  Route<T> createRoute(BuildContext context) {
    return MkPastelSheetRoute<T>(
      page: child,
      settings: this,
      heightFactor: heightFactor,
      isDark: isDark,
      isFullBleed: isFullBleed,
    );
  }
}

/// Modal bottom sheet [PageRoute] presenting full nested screens above the
/// shell navigation bar with a frosted barrier and rounded top corners.
class MkPastelSheetRoute<T> extends PageRoute<T> {
  MkPastelSheetRoute({
    required this.page,
    this.heightFactor = 0.92,
    this.isDark = false,
    this.isFullBleed = false,
    super.settings,
  });

  final Widget page;
  final double heightFactor;
  final bool isDark;
  final bool isFullBleed;

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => true;

  @override
  Color get barrierColor => MkColors.primaryInk.withValues(alpha: 0.44);

  @override
  String get barrierLabel => 'Dismiss';

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 360);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        widthFactor: 1.0,
        heightFactor: heightFactor,
        alignment: Alignment.bottomCenter,
        child: _MkRouteSheetShell(
          isDark: isDark,
          isFullBleed: isFullBleed,
          onDragDismiss: () => navigator?.maybePop(),
          child: page,
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    );
  }
}

class _MkRouteSheetShell extends StatelessWidget {
  const _MkRouteSheetShell({
    required this.child,
    required this.isDark,
    required this.isFullBleed,
    this.onDragDismiss,
  });

  final Widget child;
  final bool isDark;
  final bool isFullBleed;
  final VoidCallback? onDragDismiss;

  @override
  Widget build(BuildContext context) {
    final sheetColor = isDark ? MkColors.primaryInk : MkColors.canvas;
    final handle = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) > 320) {
          onDragDismiss?.call();
        }
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 6),
        child: Center(
          child: Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: isDark
                  ? MkColors.pearlLavender.withValues(alpha: 0.4)
                  : MkColors.pearlLavender,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );

    return Material(
      color: Colors.transparent,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
        child: ColoredBox(
          color: sheetColor,
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: isFullBleed
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      child,
                      Positioned(
                        top: 0,
                        left: 80,
                        right: 80,
                        child: handle,
                      ),
                    ],
                  )
                : Column(
                    children: [
                      handle,
                      Expanded(child: child),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Imperative platform-native route supporting iOS swipe-back and Android predictive back.
class MkPastelPageRoute<T> extends MaterialPageRoute<T> {
  MkPastelPageRoute({required Widget page, super.settings})
      : super(builder: (_) => page);
}
