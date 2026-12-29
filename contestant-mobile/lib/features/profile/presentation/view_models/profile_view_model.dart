import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/authentication/biometric_service.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/state/async_state.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../data/models/account_models.dart';
import '../../data/repositories/account_repository.dart';

@immutable
class ProfileDashboardData {
  const ProfileDashboardData({
    required this.account,
    required this.privacyRequests,
    required this.biometricEnabled,
    required this.biometricSupported,
    this.pendingConsentTypes = const {},
  });

  final ContestantAccount account;
  final List<PrivacyRequestRecord> privacyRequests;
  final bool biometricEnabled;
  final bool biometricSupported;
  final Set<String> pendingConsentTypes;

  ProfileDashboardData copyWith({
    ContestantAccount? account,
    List<PrivacyRequestRecord>? privacyRequests,
    bool? biometricEnabled,
    Set<String>? pendingConsentTypes,
  }) {
    return ProfileDashboardData(
      account: account ?? this.account,
      privacyRequests: privacyRequests ?? this.privacyRequests,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      biometricSupported: biometricSupported,
      pendingConsentTypes: pendingConsentTypes ?? this.pendingConsentTypes,
    );
  }
}

class ProfileViewModel extends StateNotifier<ViewState<ProfileDashboardData>> {
  ProfileViewModel({
    required AccountRepository repository,
    required SecureStorageService storage,
    required BiometricService biometrics,
  })  : _repo = repository,
        _storage = storage,
        _biometrics = biometrics,
        super(const InitialState());

  final AccountRepository _repo;
  final SecureStorageService _storage;
  final BiometricService _biometrics;
  int _generation = 0;
  Future<void>? _inFlightLoad;

  void clear() {
    _generation++;
    _inFlightLoad = null;
    state = const InitialState();
  }

  Future<void> load() async {
    if (_inFlightLoad != null) {
      return _inFlightLoad!;
    }
    final gen = _generation;
    final task = _performLoad(gen);
    _inFlightLoad = task;
    try {
      await task;
    } finally {
      if (identical(_inFlightLoad, task)) {
        _inFlightLoad = null;
      }
    }
  }

  Future<void> _performLoad(int generation) async {
    final prev = state.dataOrNull;
    if (prev == null) {
      state = const LoadingState(message: 'Loading contestant profile...');
    }

    try {
      final account = await _repo.getMe();
      final requests = await _repo.listPrivacyRequests();
      final bioSupported = await _biometrics.isSupported();
      final bioEnabled = await _storage.isBiometricEnabled();
      if (!mounted || generation != _generation) return;

      state = LoadedState(
        ProfileDashboardData(
          account: account,
          privacyRequests: requests,
          biometricEnabled: bioEnabled,
          biometricSupported: bioSupported,
        ),
      );
    } catch (err) {
      if (!mounted || generation != _generation) return;
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: prev,
      );
    }
  }

  Future<bool> updateDisplayName(String displayName) async {
    return updateProfileDetails(displayName: displayName);
  }

  Future<bool> updateProfileDetails({
    String? displayName,
    String? email,
  }) async {
    final prev = state.dataOrNull;
    if (prev == null) return false;
    state = SubmittingState(data: prev, message: 'Updating profile...');
    try {
      final updated = await _repo.updateMe(
        displayName: displayName?.trim(),
        email: email?.trim(),
      );
      state = SuccessState(
        prev.copyWith(account: updated),
        message: 'Profile updated.',
      );
      return true;
    } catch (err) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: prev,
      );
      return false;
    }
  }

  ContestantAccount _withOptimisticConsent(
    ContestantAccount account, {
    required String consentType,
    required String policyVersion,
    required bool granted,
  }) {
    final nextConsents = <UserConsentRecord>[
      UserConsentRecord(
        consentType: consentType,
        policyVersion: policyVersion,
        granted: granted,
        recordedAt: DateTime.now(),
      ),
      for (final item in account.consents)
        if (item.consentType != consentType) item,
    ];
    return ContestantAccount(
      id: account.id,
      externalAuthProvider: account.externalAuthProvider,
      displayName: account.displayName,
      phoneNumber: account.phoneNumber,
      phoneVerified: account.phoneVerified,
      email: account.email,
      emailVerified: account.emailVerified,
      accountState: account.accountState,
      consents: nextConsents,
    );
  }

  Future<bool> updateConsent({
    required String consentType,
    required bool granted,
    String policyVersion = 'v2027.1',
  }) async {
    final prev = state.dataOrNull;
    if (prev == null) return false;
    if (prev.pendingConsentTypes.contains(consentType)) {
      return false;
    }

    final gen = _generation;
    final optimisticAccount = _withOptimisticConsent(
      prev.account,
      consentType: consentType,
      policyVersion: policyVersion,
      granted: granted,
    );
    final nextPending = Set<String>.from(prev.pendingConsentTypes)
      ..add(consentType);

    // Flip toggle immediately on the next frame instead of freezing behind HTTP.
    state = LoadedState(
      prev.copyWith(
        account: optimisticAccount,
        pendingConsentTypes: nextPending,
      ),
    );

    try {
      final updated = await _repo.updateMe(
        consentType: consentType,
        policyVersion: policyVersion,
        consentGranted: granted,
      );
      if (!mounted || gen != _generation) return false;

      final latest = state.dataOrNull ?? prev;
      final remainingPending = Set<String>.from(latest.pendingConsentTypes)
        ..remove(consentType);
      // Preserve any concurrent optimistic toggles still in flight for other keys.
      var mergedAccount = updated;
      for (final otherType in remainingPending) {
        mergedAccount = _withOptimisticConsent(
          mergedAccount,
          consentType: otherType,
          policyVersion: policyVersion,
          granted: latest.account.latestConsentGranted(otherType),
        );
      }

      state = SuccessState(
        latest.copyWith(
          account: mergedAccount,
          pendingConsentTypes: remainingPending,
        ),
        message: 'Consent preference recorded.',
      );
      return true;
    } catch (err) {
      if (!mounted || gen != _generation) return false;
      final latest = state.dataOrNull ?? prev;
      final remainingPending = Set<String>.from(latest.pendingConsentTypes)
        ..remove(consentType);
      final revertedAccount = _withOptimisticConsent(
        latest.account,
        consentType: consentType,
        policyVersion: policyVersion,
        granted: prev.account.latestConsentGranted(consentType),
      );
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: latest.copyWith(
          account: revertedAccount,
          pendingConsentTypes: remainingPending,
        ),
      );
      return false;
    }
  }

  Future<bool> submitPrivacyRequest({
    required String requestType,
    String? reason,
  }) async {
    final prev = state.dataOrNull;
    if (prev == null) return false;
    state = SubmittingState(data: prev, message: 'Submitting DPDP request...');
    try {
      final created = await _repo.createPrivacyRequest(
        requestType: requestType,
        reason: reason,
      );
      state = SuccessState(
        prev.copyWith(privacyRequests: [created, ...prev.privacyRequests]),
        message: 'DPDP privacy request submitted.',
      );
      return true;
    } catch (err) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: prev,
      );
      return false;
    }
  }

  Future<void> toggleBiometrics(bool enabled) async {
    final prev = state.dataOrNull;
    if (prev == null) return;
    if (enabled) {
      final verified = await _biometrics.authenticate(
        reason: 'Enable biometric lock for Miss Karnataka',
      );
      if (!verified) return;
    }
    state = LoadedState(prev.copyWith(biometricEnabled: enabled));
    await _storage.setBiometricEnabled(enabled);
  }
}

final profileViewModelProvider =
    StateNotifierProvider<ProfileViewModel, ViewState<ProfileDashboardData>>(
        (ref) {
  return ProfileViewModel(
    repository: ref.watch(accountRepositoryProvider),
    storage: ref.watch(secureStorageProvider),
    biometrics: ref.watch(biometricServiceProvider),
  );
});
