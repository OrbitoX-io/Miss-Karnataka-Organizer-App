import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/authentication/auth_provider.dart';
import '../../core/authentication/auth_session.dart';
import '../../core/design_system/animations/mk_page_transitions.dart';
import '../../core/design_system/components/mk_bottom_nav.dart';
import '../../core/localization/app_strings.dart';
import '../../features/application/presentation/screens/eligibility_screen.dart';
import '../../features/application/presentation/screens/my_journey_screen.dart';
import '../../features/application/presentation/screens/registration_wizard_screen.dart';
import '../../features/authentication/presentation/screens/auth_screen.dart';
import '../../features/authentication/presentation/screens/biometric_lock_screen.dart';
import '../../features/documents/presentation/screens/documents_screen.dart';
import '../../features/events/presentation/screens/event_detail_screen.dart';
import '../../features/events/presentation/screens/events_screen.dart';
import '../../features/events/presentation/screens/ticket_viewer_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/season_hub_screen.dart';
import '../../features/identity_profile/presentation/screens/identity_profile_form_screen.dart';
import '../../features/identity_profile/presentation/screens/kyc_flow_screens.dart';
import '../../features/live/presentation/screens/live_experience_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/notifications/presentation/view_models/notifications_view_model.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/onboarding/presentation/screens/splash_screen.dart';
import '../../features/payments/presentation/screens/payments_screen.dart';
import '../../features/portfolio/presentation/screens/portfolio_studio_screen.dart';
import '../../features/profile/presentation/screens/profile_actions_screens.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import 'route_paths.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(this.ref) {
    ref.listen<AuthSession>(authProvider, (_, __) => notifyListeners());
  }
  final Ref ref;
}

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RoutePaths.splash,
    refreshListenable: refreshNotifier,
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

      if (auth.status == AuthStatus.authenticated && loc == RoutePaths.auth) {
        final from = state.uri.queryParameters['from'];
        if (from != null && from.startsWith('/')) return from;
        return RoutePaths.home;
      }

      final protectedPaths = {
        RoutePaths.eligibility,
        RoutePaths.registration,
        RoutePaths.portfolio,
        RoutePaths.documents,
        RoutePaths.payment,
        RoutePaths.profile,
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
        path: RoutePaths.biometricLock,
        pageBuilder: (context, state) => MkPageTransitions.fadeThrough(
          key: state.pageKey,
          child: const BiometricLockScreen(),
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
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.modalSheet(
                      key: state.pageKey,
                      child: const SeasonHubScreen(),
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
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.editorialStep(
                      key: state.pageKey,
                      child: const EligibilityScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'registration',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.editorialStep(
                      key: state.pageKey,
                      child: const RegistrationWizardScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'portfolio',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.editorialStep(
                      key: state.pageKey,
                      child: const PortfolioStudioScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'documents',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.editorialStep(
                      key: state.pageKey,
                      child: const DocumentsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'payment',
                    parentNavigatorKey: _rootNavigatorKey,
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
                    parentNavigatorKey: _rootNavigatorKey,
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
                    parentNavigatorKey: _rootNavigatorKey,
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
                    parentNavigatorKey: _rootNavigatorKey,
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
                path: RoutePaths.notifications,
                builder: (context, state) => const NotificationsScreen(),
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
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.sharedAxisHorizontal(
                      key: state.pageKey,
                      child: const IdentityProfileFormScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'kyc-status',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.modalSheet(
                      key: state.pageKey,
                      child: const KycStatusScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'kyc-view',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.modalSheet(
                      key: state.pageKey,
                      child: const KycViewScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'personal-details',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.sharedAxisHorizontal(
                      key: state.pageKey,
                      child: const PersonalDetailsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'security',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.sharedAxisHorizontal(
                      key: state.pageKey,
                      child: const SecurityScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'payment-history',
                    parentNavigatorKey: _rootNavigatorKey,
                    pageBuilder: (context, state) =>
                        MkPageTransitions.sharedAxisHorizontal(
                      key: state.pageKey,
                      child: const PaymentHistoryScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'settings',
                    parentNavigatorKey: _rootNavigatorKey,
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
});

class _ContestantShellScaffold extends ConsumerWidget {
  const _ContestantShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final unreadCount = ref.watch(
      notificationsViewModelProvider.select((s) => s.unreadCount),
    );

    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        extendBody: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            navigationShell,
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
                    label: strings.navAlerts,
                    icon: Icons.notifications_none_rounded,
                    selectedIcon: Icons.notifications_rounded,
                    badgeCount: unreadCount,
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
