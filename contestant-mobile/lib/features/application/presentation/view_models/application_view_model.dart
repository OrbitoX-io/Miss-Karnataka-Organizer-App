import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/api_error.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/state/async_state.dart';
import '../../data/models/application_models.dart';
import '../../data/repositories/application_repository.dart';
import '../../domain/eligibility_rules_domain.dart';

@immutable
class ApplicationDashboardData {
  const ApplicationDashboardData({
    required this.eventId,
    this.rules,
    this.application,
    this.journey,
    this.lastEligibilityResult,
    this.activeFeeTotalPaise,
    this.isAuthenticatedSession = false,
  });

  final String eventId;
  final EligibilityRules? rules;
  final ApplicationModel? application;
  final ApplicationJourney? journey;
  final EligibilityEvaluationResult? lastEligibilityResult;
  final int? activeFeeTotalPaise;
  final bool isAuthenticatedSession;

  ApplicationChecklistSummary get checklist =>
      ApplicationChecklistSummary.build(
        application,
        rules,
        activeFeeTotalPaise: activeFeeTotalPaise,
      );

  bool get isFreeEdition => activeFeeTotalPaise == 0;

  ApplicationDashboardData copyWith({
    EligibilityRules? rules,
    ApplicationModel? application,
    ApplicationJourney? journey,
    EligibilityEvaluationResult? lastEligibilityResult,
    int? activeFeeTotalPaise,
    bool? isAuthenticatedSession,
    bool clearApplication = false,
  }) {
    return ApplicationDashboardData(
      eventId: eventId,
      rules: rules ?? this.rules,
      application: clearApplication ? null : (application ?? this.application),
      journey: clearApplication ? null : (journey ?? this.journey),
      lastEligibilityResult:
          lastEligibilityResult ?? this.lastEligibilityResult,
      activeFeeTotalPaise: activeFeeTotalPaise ?? this.activeFeeTotalPaise,
      isAuthenticatedSession:
          isAuthenticatedSession ?? this.isAuthenticatedSession,
    );
  }
}

class ApplicationViewModel
    extends StateNotifier<ViewState<ApplicationDashboardData>> {
  ApplicationViewModel(this._repo) : super(const InitialState());

  final ApplicationRepository _repo;
  int _generation = 0;
  Future<void>? _inFlightLoad;
  String? _inFlightEventId;
  bool? _inFlightAuthenticated;

  Future<void> loadForEvent(
    String eventId, {
    required bool isAuthenticated,
    int? activeFeeTotalPaise,
  }) async {
    if (_inFlightLoad != null &&
        _inFlightEventId == eventId &&
        _inFlightAuthenticated == isAuthenticated) {
      return _inFlightLoad!;
    }

    final gen = _generation;
    final task = _performLoadForEvent(
      eventId,
      isAuthenticated: isAuthenticated,
      activeFeeTotalPaise: activeFeeTotalPaise,
      generation: gen,
    );
    _inFlightEventId = eventId;
    _inFlightAuthenticated = isAuthenticated;
    _inFlightLoad = task;
    try {
      await task;
    } finally {
      if (identical(_inFlightLoad, task)) {
        _inFlightLoad = null;
        _inFlightEventId = null;
        _inFlightAuthenticated = null;
      }
    }
  }

  Future<void> _performLoadForEvent(
    String eventId, {
    required bool isAuthenticated,
    int? activeFeeTotalPaise,
    required int generation,
  }) async {
    final prev = state.dataOrNull;
    final resolvedFeePaise = activeFeeTotalPaise ??
        (prev?.eventId == eventId ? prev?.activeFeeTotalPaise : null);
    if (prev == null ||
        prev.eventId != eventId ||
        (isAuthenticated && !prev.isAuthenticatedSession)) {
      state = const LoadingState(message: 'Syncing application status...');
    }

    EligibilityRules? rules;
    try {
      rules = await _repo.getEligibilityRules(eventId);
    } catch (err) {
      if (!mounted || generation != _generation) return;
      final apiErr = ErrorMapper.fromObject(err);
      if (!apiErr.isNotFound) {
        state = RecoverableErrorState(apiErr, previousData: prev);
        return;
      }
    }
    if (!mounted || generation != _generation) return;

    if (!isAuthenticated) {
      state = LoadedState(
        ApplicationDashboardData(
          eventId: eventId,
          rules: rules,
          activeFeeTotalPaise: resolvedFeePaise,
          isAuthenticatedSession: false,
        ),
      );
      return;
    }

    try {
      final app = await _repo.getMyApplication(eventId);
      if (!mounted || generation != _generation) return;
      ApplicationJourney? journey;
      try {
        journey = await _repo.getJourney(eventId, app.id);
      } catch (_) {}
      if (!mounted || generation != _generation) return;
      state = LoadedState(
        ApplicationDashboardData(
          eventId: eventId,
          rules: rules,
          application: app,
          journey: journey,
          activeFeeTotalPaise: resolvedFeePaise,
          isAuthenticatedSession: true,
        ),
      );
    } catch (err) {
      if (!mounted || generation != _generation) return;
      final apiErr = ErrorMapper.fromObject(err);
      if (apiErr.code == ApiErrorCode.notFound) {
        state = LoadedState(
          ApplicationDashboardData(
            eventId: eventId,
            rules: rules,
            activeFeeTotalPaise: resolvedFeePaise,
            isAuthenticatedSession: true,
          ),
        );
      } else {
        state = RecoverableErrorState(apiErr, previousData: prev);
      }
    }
  }

  Future<EligibilityEvaluationResult?> evaluateAndStartApplication({
    required String eventId,
    required EligibilityEvaluationInput input,
  }) async {
    final current =
        state.dataOrNull ?? ApplicationDashboardData(eventId: eventId);
    state = SubmittingState(data: current, message: 'Checking eligibility...');

    try {
      final eval = await _repo.evaluateEligibility(eventId, input);
      if (!eval.canStartApplication) {
        state = LoadedState(current.copyWith(lastEligibilityResult: eval));
        return eval;
      }

      final app = await _repo.createOrResumeApplication(
        eventId,
        eligibility: input,
      );
      ApplicationJourney? journey;
      try {
        journey = await _repo.getJourney(eventId, app.id);
      } catch (_) {}

      state = SuccessState(
        current.copyWith(
          application: app,
          journey: journey,
          lastEligibilityResult: eval,
        ),
        message: 'Application draft ready.',
      );
      return eval;
    } catch (err) {
      final apiErr = ErrorMapper.fromObject(err);
      state = RecoverableErrorState(apiErr, previousData: current);
      return null;
    }
  }

  Future<bool> saveDraft({
    required String eventId,
    required String applicationId,
    required Map<String, dynamic> patchPayload,
  }) async {
    final current =
        state.dataOrNull ?? ApplicationDashboardData(eventId: eventId);
    state = SubmittingState(data: current, message: 'Saving draft...');

    try {
      final updated = await _repo.updateDraft(
        eventId,
        applicationId,
        patchPayload,
      );
      final journey = await _repo.getJourney(eventId, updated.id);
      state = SuccessState(
        current.copyWith(application: updated, journey: journey),
        message: 'Draft saved securely.',
      );
      return true;
    } catch (err) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: current,
      );
      return false;
    }
  }

  Future<bool> attachIdentityEvidence({
    required String eventId,
    required String applicationId,
    required String identityVersionId,
    required bool confirmationAccepted,
    String policyVersion = 'v2027.1',
  }) async {
    final current =
        state.dataOrNull ?? ApplicationDashboardData(eventId: eventId);
    state = SubmittingState(
      data: current,
      message: 'Linking KYC to application...',
    );
    try {
      final updated = await _repo.attachIdentityEvidence(
        eventId: eventId,
        applicationId: applicationId,
        identityVersionId: identityVersionId,
        confirmationAccepted: confirmationAccepted,
        policyVersion: policyVersion,
      );
      ApplicationJourney? journey;
      try {
        journey = await _repo.getJourney(eventId, updated.id);
      } catch (_) {}
      state = SuccessState(
        current.copyWith(application: updated, journey: journey),
        message: 'KYC linked to application.',
      );
      return true;
    } catch (err) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: current,
      );
      return false;
    }
  }

  Future<bool> submitForPayment({
    required String eventId,
    required String applicationId,
  }) async {
    final current =
        state.dataOrNull ?? ApplicationDashboardData(eventId: eventId);
    state = SubmittingState(
      data: current,
      message: 'Validating application completeness...',
    );

    try {
      final locked = await _repo.submitForPayment(eventId, applicationId);
      final journey = await _repo.getJourney(eventId, locked.id);
      state = SuccessState(
        current.copyWith(application: locked, journey: journey),
        message: locked.applicationState == 'SUBMITTED'
            ? 'Registration fee waived! Application submitted cleanly.'
            : 'Application locked for registration fee payment.',
      );
      return true;
    } catch (err) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: current,
      );
      return false;
    }
  }

  Future<bool> requestWithdrawal({
    required String eventId,
    required String applicationId,
    String? reason,
  }) async {
    final current =
        state.dataOrNull ?? ApplicationDashboardData(eventId: eventId);
    state = SubmittingState(data: current, message: 'Submitting request...');

    try {
      final updated = await _repo.requestWithdrawal(
        eventId,
        applicationId,
        reason: reason,
      );
      final journey = await _repo.getJourney(eventId, updated.id);
      state = SuccessState(
        current.copyWith(application: updated, journey: journey),
        message: updated.applicationState == 'WITHDRAWN'
            ? 'Application withdrawn.'
            : 'Withdrawal request submitted for organizer review.',
      );
      return true;
    } catch (err) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: current,
      );
      return false;
    }
  }

  void clear() {
    _generation++;
    _inFlightLoad = null;
    _inFlightEventId = null;
    _inFlightAuthenticated = null;
    state = const InitialState();
  }
}

final applicationViewModelProvider = StateNotifierProvider<ApplicationViewModel,
    ViewState<ApplicationDashboardData>>((ref) {
  return ApplicationViewModel(ref.watch(applicationRepositoryProvider));
});
