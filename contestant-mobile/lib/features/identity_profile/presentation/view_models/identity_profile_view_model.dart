import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/state/async_state.dart';
import '../../../application/data/models/application_models.dart';
import '../../../portfolio/data/repositories/media_repository.dart';
import '../../data/models/identity_profile_models.dart';
import '../../data/repositories/identity_profile_repository.dart';

class IdentityProfileViewModel
    extends StateNotifier<ViewState<GovernmentIdProfile>> {
  IdentityProfileViewModel(this._repo) : super(const InitialState());

  final IdentityProfileRepository _repo;
  CancelToken? _activeCancelToken;
  int _generation = 0;
  Future<void>? _inFlightLoad;

  double uploadProgress = 0;
  String? uploadStepMessage;

  Future<void> load({bool silent = false}) async {
    if (_inFlightLoad != null) {
      return _inFlightLoad!;
    }
    final gen = _generation;
    final task = _performLoad(silent: silent, generation: gen);
    _inFlightLoad = task;
    try {
      await task;
    } finally {
      if (identical(_inFlightLoad, task)) {
        _inFlightLoad = null;
      }
    }
  }

  Future<void> _performLoad({
    required bool silent,
    required int generation,
  }) async {
    final prev = state.dataOrNull;
    if (!silent && prev == null) {
      state = const LoadingState(message: 'Loading My KYC details...');
    }
    try {
      final profile = await _repo.getIdentityProfile();
      if (!mounted || generation != _generation) return;
      state = LoadedState(profile);
    } catch (err) {
      if (!mounted || generation != _generation) return;
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: prev,
      );
    }
  }

  Future<bool> saveNewIdentityVersion({
    required String documentType,
    required String idNumber,
    required Uint8List frontBytes,
    required String frontMimeType,
    Uint8List? backBytes,
    String? backMimeType,
    required bool consentGranted,
    String policyVersion = 'v2027.1',
    String? expectedCurrentVersionId,
  }) async {
    final frontErr = MediaValidationRules.validateBeforeUpload(
      slot: AssetSlotType.identityDocument,
      byteLength: frontBytes.length,
      mimeType: frontMimeType,
    );
    if (frontErr != null) {
      state = RecoverableErrorState(
        ErrorMapper.fromObject(StateError(frontErr)),
        previousData: state.dataOrNull,
      );
      return false;
    }
    if (backBytes != null && backMimeType != null) {
      final backErr = MediaValidationRules.validateBeforeUpload(
        slot: AssetSlotType.identityDocument,
        byteLength: backBytes.length,
        mimeType: backMimeType,
      );
      if (backErr != null) {
        state = RecoverableErrorState(
          ErrorMapper.fromObject(StateError(backErr)),
          previousData: state.dataOrNull,
        );
        return false;
      }
    }

    _activeCancelToken?.cancel();
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    final prev = state.dataOrNull ?? GovernmentIdProfile.empty();
    uploadProgress = 0.05;
    uploadStepMessage = 'Authorizing encrypted KYC vault session...';
    state = SubmittingState(
      data: prev,
      message: 'Encrypting & submitting KYC...',
    );

    try {
      final frontSession = await _repo.createUploadSession(
        side: 'FRONT',
        expectedBytes: frontBytes.length,
        declaredMimeType: frontMimeType,
      );

      uploadProgress = 0.15;
      uploadStepMessage = 'Streaming front document to secure quarantine...';
      await _repo.uploadBinaryContent(
        sessionId: frontSession.sessionId,
        bytes: frontBytes,
        cancelToken: cancelToken,
        onProgress: (sent, total) {
          final effTotal = total > 0 ? total : frontBytes.length;
          final baseFrac = backBytes == null ? 0.65 : 0.35;
          uploadProgress =
              (0.15 + (sent / effTotal) * baseFrac).clamp(0.15, 0.8);
          state = SubmittingState(
            data: prev,
            message: uploadStepMessage,
          );
        },
      );

      String? backSessionId;
      if (backBytes != null && backMimeType != null) {
        uploadStepMessage = 'Uploading back side of document...';
        final backSession = await _repo.createUploadSession(
          side: 'BACK',
          expectedBytes: backBytes.length,
          declaredMimeType: backMimeType,
        );
        await _repo.uploadBinaryContent(
          sessionId: backSession.sessionId,
          bytes: backBytes,
          cancelToken: cancelToken,
          onProgress: (sent, total) {
            final effTotal = total > 0 ? total : backBytes.length;
            uploadProgress = (0.5 + (sent / effTotal) * 0.3).clamp(0.5, 0.85);
            state = SubmittingState(
              data: prev,
              message: uploadStepMessage,
            );
          },
        );
        backSessionId = backSession.sessionId;
      }

      uploadProgress = 0.9;
      uploadStepMessage = 'Encrypting document & creating immutable version...';
      state = SubmittingState(data: prev, message: uploadStepMessage);

      final updated = await _repo.saveIdentityVersion(
        documentType: documentType,
        idNumber: idNumber,
        frontUploadSessionId: frontSession.sessionId,
        backUploadSessionId: backSessionId,
        consentGranted: consentGranted,
        policyVersion: policyVersion,
        expectedCurrentVersionId: expectedCurrentVersionId,
      );

      uploadProgress = 1.0;
      uploadStepMessage = null;
      state = SuccessState(
        updated,
        message: updated.versions.length > 1
            ? 'KYC version v${updated.currentVersion?.versionNumber ?? updated.versions.length} submitted — Pending Review.'
            : 'KYC Submitted — Pending Review.',
      );
      return true;
    } catch (err) {
      uploadProgress = 0;
      uploadStepMessage = null;
      state = RecoverableErrorState(
        ErrorMapper.fromObject(err),
        previousData: prev,
      );
      return false;
    }
  }

  Future<Uint8List?> loadPreviewBytes({
    String? versionId,
    String side = 'FRONT',
  }) async {
    try {
      return await _repo.fetchPrivatePreviewBytes(
        versionId: versionId,
        side: side,
      );
    } catch (_) {
      return null;
    }
  }

  void clearSensitiveMemory() {
    _generation++;
    _inFlightLoad = null;
    _activeCancelToken?.cancel();
    uploadProgress = 0;
    uploadStepMessage = null;
    state = const InitialState();
  }
}

final identityProfileViewModelProvider = StateNotifierProvider<
    IdentityProfileViewModel, ViewState<GovernmentIdProfile>>((ref) {
  return IdentityProfileViewModel(
    ref.watch(identityProfileRepositoryProvider),
  );
});
