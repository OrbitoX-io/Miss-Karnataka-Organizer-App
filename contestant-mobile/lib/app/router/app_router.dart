import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/authentication/auth_provider.dart';
import '../../core/authentication/auth_session.dart';
import '../../core/design_system/animations/mk_page_transitions.dart';
import '../../core/design_system/components/mk_bottom_nav.dart';
import '../../core/design_system/components/mk_scaffold.dart';
import '../../core/design_system/components/mk_state_views.dart';
import '../../core/errors/issues_screen.dart';
import '../../core/localization/app_strings.dart';
import '../../features/application/presentation/screens/eligibility_screen.dart';
import '../../features/application/presentation/screens/my_journey_screen.dart';
import '../../features/application/presentation/screens/registration_wizard_screen.dart';
import '../../features/authentication/presentation/screens/auth_screen.dart';
import '../../features/authentication/presentation/screens/biometric_lock_screen.dart';
import '../../features/authentication/presentation/screens/create_password_screen.dart';
import '../../features/authentication/presentation/screens/email_registration_screen.dart';
import '../../features/authentication/presentation/screens/registration_verify_screen.dart';
import '../../features/authentication/presentation/screens/social_phone_onboarding_screen.dart';
import '../../features/documents/presentation/screens/documents_screen.dart';
import '../../features/events/presentation/screens/event_detail_screen.dart';
import '../../features/events/presentation/screens/events_screen.dart';
import '../../features/events/presentation/screens/ticket_viewer_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/season_hub_screen.dart';
import '../../features/home/presentation/view_models/home_view_model.dart';
import '../../features/identity_profile/presentation/screens/identity_profile_form_screen.dart';
import '../../features/identity_profile/presentation/screens/kyc_flow_screens.dart';
import '../../features/live/presentation/screens/live_experience_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/onboarding/presentation/screens/splash_screen.dart';
import '../../features/payments/presentation/screens/payments_screen.dart';
import '../../features/portfolio/presentation/screens/portfolio_studio_screen.dart';
import '../../features/profile/presentation/screens/profile_actions_screens.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/videos/presentation/screens/video_explore_screen.dart';
import 'route_paths.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(this.ref) {
    ref.listen<AuthSession>(authProvider, (_, __) => notifyListeners());
  }
  final Ref ref;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final refreshNotifier = _RouterRefreshNotifier(ref);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: RoutePaths.splash,
    refreshListenable: refreshNotifier,
    errorBuilder: (context, state) => MkScaffold(
      body: MkEmptyState(
        title: 'Page Not Found',
        message: 'We could not open this Miss Karnataka route.',
        icon: Icons.explore_off_rounded,
        actionLabel: 'Return Home',
        onAction: () => context.go(RoutePaths.home),
      ),
    ),
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;

      if (auth.status == AuthStatus.lockedBiometric &&
          loc != RoutePaths.biometricLock) {
        return RoutePaths.biometricLock;
      }

      if (auth.status != AuthStatus.lockedBiometric &&
          loc == RoutePaths.biometricLock) {
        if (auth.isAuthenticated) {
          final from = state.uri.queryParameters['from'];
          if (from != null && from.startsWith('/')) return from;
          return RoutePaths.home;
        }
        return RoutePaths.auth;
      }

      final authRoutes = {
        RoutePaths.auth,
        RoutePaths.register,
        RoutePaths.registerVerify,
        RoutePaths.registerPassword,
      };

      if (auth.status == AuthStatus.authenticated && authRoutes.contains(loc)) {
        if (auth.needsOnboarding) {
          return RoutePaths.socialOnboarding;
        }
        final from = state.uri.queryParameters['from'];
        if (from != null && from.startsWith('/')) return from;
        return RoutePaths.home;
      }

      // Redirect authenticated social users with incomplete onboarding away from protected routes.
      if (auth.isAuthenticated &&
          auth.needsOnboarding &&
          loc != RoutePaths.socialOnboarding &&
          loc != RoutePaths.splash &&
          loc != RoutePaths.onboarding) {
        return RoutePaths.socialOnboarding;
      }

      if (auth.isAuthenticated &&
          !auth.needsOnboarding &&
          loc == RoutePaths.socialOnboarding) {
        return RoutePaths.home;
      }

      if (loc == RoutePaths.socialOnboarding && !auth.isAuthenticated) {
        return RoutePaths.auth;
      }

      final protectedPaths = {
        RoutePaths.eligibility,
        RoutePaths.registration,
        RoutePaths.portfolio,
        RoutePaths.documents,
        RoutePaths.payment,
        RoutePaths.governmentIdProfile,
        RoutePaths.kycStatus,
        RoutePaths.kycView,
        RoutePaths.personalDetails,
        RoutePaths.securitySettings,
        RoutePaths.paymentHistory,
        RoutePaths.appSettings,
      };

      if (protectedPaths.contains(loc) && !auth.isAuthenticated) {
        final encoded = Uri.encodeComponent(state.uri.toString());
        return '${RoutePaths.auth}?from=$encoded';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        pageBuilder: (context, state) => MkPageTransitions.fadeThrough(
          key: state.pageKey,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        pageBuilder: (context, state) => MkPageTransitions.fadeThrough(
          key: state.pageKey,
          child: const OnboardingScreen(),
        ),
      ),
      GoRoute(
        path: RoutePaths.auth,
        pageBuilder: (context, state) => MkPageTransitions.sharedAxisHorizontal(
          key: state.pageKey,
          child: AuthScreen(
            redirectAfterLogin: state.uri.queryParameters['from'],
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.register,
        pageBuilder: (context, state) => MkPageTransitions.editorialStep(
          key: state.pageKey,
          child: const EmailRegistrationScreen(),
        ),
      ),
      GoRoute(
        path: RoutePaths.registerVerify,
        pageBuilder: (context, state) => MkPageTransitions.editorialStep(
          key: state.pageKey,
          child: const RegistrationVerifyScreen(),
        ),
      ),
      GoRoute(
        path: RoutePaths.registerPassword,
        pageBuilder: (context, state) => MkPageTransitions.editorialStep(
          key: state.pageKey,
          child: const CreatePasswordScreen(),
        ),
      ),
      GoRoute(
        path: RoutePaths.socialOnboarding,
        pageBuilder: (context, state) => MkPageTransitions.editorialStep(
          key: state.pageKey,
          child: const SocialPhoneOnboardingScreen(),
        ),
      ),
      GoRoute(
        path: RoutePaths.biometricLock,
        pageBuilder: (context, state) => MkPageTransitions.fadeThrough(
          key: state.pageKey,
          child: const BiometricLockScreen(),
        ),
      ),
      GoRoute(
        path: RoutePaths.issues,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MkPageTransitions.modalSheet(
          key: state.pageKey,
          child: const IssuesDiagnosticsScreen(),
        ),
      ),
      GoRoute(
        path: RoutePaths.notifications,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => MkPageTransitions.sharedAxisHorizontal(
          key: state.pageKey,
          child: const NotificationsScreen(),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _ContestantShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.home,
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'season',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.modalSheet(
                      key: state.pageKey,
                      child: SeasonHubScreen(
                        initialTab: state.uri.queryParameters['tab'],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.journey,
                builder: (context, state) => const MyJourneyScreen(),
                routes: [
                  GoRoute(
                    path: 'eligibility',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.editorialStep(
                      key: state.pageKey,
                      child: const EligibilityScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'registration',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.editorialStep(
                      key: state.pageKey,
                      child: const RegistrationWizardScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'portfolio',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.editorialStep(
                      key: state.pageKey,
                      child: const PortfolioStudioScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'documents',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.editorialStep(
                      key: state.pageKey,
                      child: const DocumentsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'payment',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.editorialStep(
                      key: state.pageKey,
                      child: const PaymentsScreen(),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.events,
                builder: (context, state) => const EventsScreen(),
                routes: [
                  GoRoute(
                    path: 'detail/:scheduleId',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.modalSheet(
                      key: state.pageKey,
                      isFullBleed: true,
                      child: EventDetailScreen(
                        scheduleId: state.pathParameters['scheduleId'] ?? '',
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'ticket/:scheduleId',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.modalSheet(
                      key: state.pageKey,
                      isDark: true,
                      isFullBleed: true,
                      child: TicketViewerScreen(
                        scheduleId: state.pathParameters['scheduleId'] ?? '',
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'live',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.modalSheet(
                      key: state.pageKey,
                      isDark: true,
                      isFullBleed: true,
                      child: const LiveExperienceScreen(),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.videos,
                builder: (context, state) => const VideoExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.profile,
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'government-id',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.sharedAxisHorizontal(
                      key: state.pageKey,
                      child: const IdentityProfileFormScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'kyc-status',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.modalSheet(
                      key: state.pageKey,
                      child: const KycStatusScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'kyc-view',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.modalSheet(
                      key: state.pageKey,
                      child: const KycViewScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'personal-details',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.sharedAxisHorizontal(
                      key: state.pageKey,
                      child: const PersonalDetailsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'security',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.sharedAxisHorizontal(
                      key: state.pageKey,
                      child: const SecurityScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'payment-history',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.sharedAxisHorizontal(
                      key: state.pageKey,
                      child: const PaymentHistoryScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'settings',
                    parentNavigatorKey: rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.sharedAxisHorizontal(
                      key: state.pageKey,
                      child: const AppSettingsScreen(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    refreshNotifier.dispose();
    router.dispose();
  });

  return router;
});

class _ContestantShellScaffold extends ConsumerWidget {
  const _ContestantShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeHasLoadedContent = ref.watch(
      homeViewModelProvider.select((s) => s.dataOrNull != null),
    );
    final showBottomNav =
        navigationShell.currentIndex != 0 || homeHasLoadedContent;
    final strings = ref.watch(appStringsProvider);

    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        extendBody: showBottomNav,
        body: Stack(
          fit: StackFit.expand,
          children: [
            navigationShell,
            if (showBottomNav)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: MkFloatingBottomNav(
                  currentIndex: navigationShell.currentIndex,
                  onTap: (index) {
                    navigationShell.goBranch(
                      index,
                      initialLocation: index == navigationShell.currentIndex,
                    );
                  },
                  destinations: [
                    MkNavDestination(
                      label: strings.navHome,
                      icon: Icons.home_outlined,
                      selectedIcon: Icons.home_rounded,
                    ),
                    MkNavDestination(
                      label: strings.navJourney,
                      icon: Icons.route_outlined,
                      selectedIcon: Icons.route_rounded,
                    ),
                    MkNavDestination(
                      label: strings.navEvents,
                      icon: Icons.calendar_month_outlined,
                      selectedIcon: Icons.calendar_month_rounded,
                    ),
                    MkNavDestination(
                      label: strings.navVideos,
                      icon: Icons.smart_display_outlined,
                      selectedIcon: Icons.smart_display_rounded,
                    ),
                    MkNavDestination(
                      label: strings.navProfile,
                      icon: Icons.person_outline_rounded,
                      selectedIcon: Icons.person_rounded,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
