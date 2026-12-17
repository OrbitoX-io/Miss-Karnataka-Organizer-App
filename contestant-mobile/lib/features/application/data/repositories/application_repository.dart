import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../models/application_models.dart';

abstract class ApplicationRepository {
  Future<EligibilityRules> getEligibilityRules(String eventId);
  Future<EligibilityEvaluationResult> evaluateEligibility(
    String eventId,
    EligibilityEvaluationInput input,
  );
  Future<ApplicationModel> createOrResumeApplication(
    String eventId, {
    EligibilityEvaluationInput? eligibility,
  });
  Future<ApplicationModel> getMyApplication(String eventId);
  Future<ApplicationModel> getApplicationById(
    String eventId,
    String applicationId,
  );
  Future<ApplicationModel> updateDraft(
    String eventId,
    String applicationId,
    Map<String, dynamic> patchPayload,
  );
  Future<ApplicationModel> attachIdentityEvidence({
    required String eventId,
    required String applicationId,
    required String identityVersionId,
    required bool confirmationAccepted,
    String policyVersion = 'v2027.1',
  });
  Future<ApplicationModel> submitForPayment(
    String eventId,
    String applicationId,
  );
  Future<ApplicationJourney> getJourney(String eventId, String applicationId);
  Future<ApplicationModel> requestWithdrawal(
    String eventId,
    String applicationId, {
    String? reason,
  });
}

class ApiApplicationRepository implements ApplicationRepository {
  ApiApplicationRepository(this._client);

  final ApiClient _client;

  @override
  Future<EligibilityRules> getEligibilityRules(String eventId) {
    return _client.get(
      '/events/$eventId/eligibility/rules',
      requiresAuth: false,
      parser: (json) => EligibilityRules.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<EligibilityEvaluationResult> evaluateEligibility(
    String eventId,
    EligibilityEvaluationInput input,
  ) {
    return _client.post(
      '/events/$eventId/eligibility-evaluations',
      data: input.toJson(),
      parser: (json) =>
          EligibilityEvaluationResult.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ApplicationModel> createOrResumeApplication(
    String eventId, {
    EligibilityEvaluationInput? eligibility,
  }) {
    return _client.post(
      '/events/$eventId/applications',
      data: eligibility != null ? {'eligibility': eligibility.toJson()} : null,
      parser: (json) => ApplicationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ApplicationModel> getMyApplication(String eventId) {
    return _client.get(
      '/events/$eventId/applications/mine',
      parser: (json) => ApplicationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ApplicationModel> getApplicationById(
    String eventId,
    String applicationId,
  ) {
    return _client.get(
      '/events/$eventId/applications/$applicationId',
      parser: (json) => ApplicationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ApplicationModel> updateDraft(
    String eventId,
    String applicationId,
    Map<String, dynamic> patchPayload,
  ) {
    return _client.patch(
      '/events/$eventId/applications/$applicationId',
      data: patchPayload,
      parser: (json) => ApplicationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ApplicationModel> attachIdentityEvidence({
    required String eventId,
    required String applicationId,
    required String identityVersionId,
    required bool confirmationAccepted,
    String policyVersion = 'v2027.1',
  }) {
    return _client.post(
      '/events/$eventId/applications/$applicationId/identity-evidence',
      idempotent: true,
      data: {
        'identityVersionId': identityVersionId,
        'confirmationAccepted': confirmationAccepted,
        'policyVersion': policyVersion,
      },
      parser: (json) => ApplicationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ApplicationModel> submitForPayment(
    String eventId,
    String applicationId,
  ) {
    return _client.post(
      '/events/$eventId/applications/$applicationId/submit',
      idempotent: true,
      parser: (json) => ApplicationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ApplicationJourney> getJourney(String eventId, String applicationId) {
    return _client.get(
      '/events/$eventId/applications/$applicationId/journey',
      parser: (json) =>
          ApplicationJourney.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ApplicationModel> requestWithdrawal(
    String eventId,
    String applicationId, {
    String? reason,
  }) {
    return _client.post(
      '/events/$eventId/applications/$applicationId/withdrawal-requests',
      idempotent: true,
      data: reason != null && reason.trim().isNotEmpty
          ? {'reason': reason.trim()}
          : null,
      parser: (json) => ApplicationModel.fromJson(json as Map<String, dynamic>),
    );
  }
}

final applicationRepositoryProvider = Provider<ApplicationRepository>((ref) {
  return ApiApplicationRepository(ref.watch(apiClientProvider));
});
