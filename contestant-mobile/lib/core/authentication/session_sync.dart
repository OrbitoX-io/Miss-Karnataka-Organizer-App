import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/application/presentation/view_models/application_view_model.dart';
import '../../features/home/presentation/view_models/home_view_model.dart';
import '../../features/identity_profile/presentation/view_models/identity_profile_view_model.dart';
import '../../features/notifications/presentation/view_models/notifications_view_model.dart';
import '../../features/payments/presentation/view_models/payments_view_model.dart';
import '../../features/portfolio/presentation/view_models/media_upload_view_model.dart';
import '../../features/profile/presentation/view_models/profile_view_model.dart';
import '../../features/videos/presentation/providers/videos_provider.dart';
import '../network/api_client.dart';
import '../notifications/fcm_push_service.dart';
import '../state/async_state.dart';
import 'auth_provider.dart';
import 'auth_session.dart';
import 'registration_repository.dart';

/// Coordinates clearing and re-hydrating user-scoped ViewModels across
/// login, logout, session expiry, biometric unlock, and edition selection.
class SessionSyncCoordinator {
  const SessionSyncCoordinator._();

  static bool didSwitchAccount(AuthSession? prev, AuthSession next) {
    if (prev == null || !prev.isAuthenticated || !next.isAuthenticated) {
      return false;
    }
    return prev.userId != next.userId ||
        prev.email != next.email ||
        prev.phoneNumber != next.phoneNumber ||
        prev.provider != next.provider;
  }

  /// Immediately clears every user-scoped ViewModel so no prior contestant state
  /// remains visible across logout, session expiry, or account switching.
  static void clearUserSessionData(WidgetRef ref) {
    ref.read(applicationViewModelProvider.notifier).clear();
    ref.read(profileViewModelProvider.notifier).clear();
    ref.read(identityProfileViewModelProvider.notifier).clearSensitiveMemory();
    ref.read(paymentsViewModelProvider.notifier).clear();
    ref.read(mediaUploadViewModelProvider.notifier).clear();
    ref.read(notificationsViewModelProvider.notifier).clear();
    ref.read(videosControllerProvider.notifier).clear();
  }

  /// Fetches authenticated contestant profile, KYC, application, journey, and
  /// notifications immediately upon sign-in, session restoration, or unlock.
  static Future<void> syncAuthenticatedSession(
    WidgetRef ref, {
    bool Function()? isMounted,
    bool registerPush = true,
    FcmDeepLinkTapCallback? onDeepLinkTap,
  }) async {
    bool active() => isMounted == null || isMounted();
    if (!active() || !ref.read(authProvider).isAuthenticated) return;

    final homeNotifier = ref.read(homeViewModelProvider.notifier);
    final homeState = ref.read(homeViewModelProvider);
    if (homeState is InitialState<HomeDashboardData> ||
        homeState is RecoverableErrorState<HomeDashboardData> ||
        homeState.dataOrNull == null) {
      await homeNotifier.load();
      if (!active() || !ref.read(authProvider).isAuthenticated) return;
    }

    final selectedEdition =
        ref.read(homeViewModelProvider).dataOrNull?.selectedEdition;
    final eventId = selectedEdition?.id;

    final profileNotifier = ref.read(profileViewModelProvider.notifier);
    final idNotifier = ref.read(identityProfileViewModelProvider.notifier);
    final notifNotifier = ref.read(notificationsViewModelProvider.notifier);
    final appNotifier = ref.read(applicationViewModelProvider.notifier);

    try {
      final status = await ref.read(registrationRepositoryProvider).getAuthStatus();
      if (!active() || !ref.read(authProvider).isAuthenticated) return;
      ref.read(authProvider.notifier).applyAuthStatus(status);
      if (!status.onboardingComplete || status.requiresPhoneVerification) {
        return;
      }
    } catch (_) {
      // Fall through if auth-status endpoint is temporarily unreachable.
    }

    if (registerPush) {
      unawaited(
        notifNotifier.registerPushIfAvailable(onDeepLinkTap: onDeepLinkTap),
      );
    }

    unawaited(
      ref
          .read(deviceTelemetryServiceProvider)
          .sendPresencePing(ref.read(apiClientProvider)),
    );

    await Future.wait([
      profileNotifier.load(),
      idNotifier.load(silent: true),
      notifNotifier.syncFromServer(),
      if (eventId != null)
        appNotifier.loadForEvent(
          eventId,
          isAuthenticated: true,
          activeFeeTotalPaise: selectedEdition?.activeFeeTotalPaise,
        ),
    ]);

    if (!active() || !ref.read(authProvider).isAuthenticated) return;
    final journey = ref.read(applicationViewModelProvider).dataOrNull?.journey;
    await notifNotifier.syncFromJourney(journey);
  }

  /// Synchronizes application rules, user application state, and journey alerts
  /// whenever the active edition changes (guest or authenticated).
  static Future<void> syncEditionScopedData(
    WidgetRef ref, {
    required String eventId,
    bool Function()? isMounted,
  }) async {
    bool active() => isMounted == null || isMounted();
    if (!active()) return;

    final auth = ref.read(authProvider);
    final edition = ref.read(homeViewModelProvider).dataOrNull?.selectedEdition;
    final appNotifier = ref.read(applicationViewModelProvider.notifier);
    final notifNotifier = ref.read(notificationsViewModelProvider.notifier);

    await appNotifier.loadForEvent(
      eventId,
      isAuthenticated: auth.isAuthenticated,
      activeFeeTotalPaise: edition?.activeFeeTotalPaise,
    );

    if (!active()) return;
    final journey = ref.read(applicationViewModelProvider).dataOrNull?.journey;
    if (auth.isAuthenticated) {
      await notifNotifier.syncFromServer();
      if (!active()) return;
    }
    await notifNotifier.syncFromJourney(journey);
  }
}
