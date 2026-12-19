import 'package:flutter/material.dart';
import 'mk_tokens.dart';

/// Custom page transition — a subtle fade + tiny horizontal slide.
/// Use `Navigator.push(context, MKPageRoute(page: MyScreen()))`.
class MKPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  MKPageRoute({required this.page})
      : super(
          pageBuilder: (_, __, ___) => page,
          transitionDuration: MKMotion.page,
          reverseTransitionDuration: const Duration(milliseconds: 280),
          transitionsBuilder: (_, animation, __, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: MKMotion.curve,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.04, 0),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}
