import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../application/data/models/application_models.dart';
import '../../data/repositories/media_repository.dart';

enum SlotUploadPhase {
  idle,
  authorizing,
  uploading,
  validating,
  completed,
  failed
}

@immutable
class SlotUploadState {
  const SlotUploadState({
    this.phase = SlotUploadPhase.idle,
    this.progress = 0,
    this.errorMessage,
    this.failureCode,
    this.previewBytes,
  });

  final SlotUploadPhase phase;
  final double progress;
  final String? errorMessage;
  final String? failureCode;
  final Uint8List? previewBytes;

  bool get isBusy =>
      phase == SlotUploadPhase.authorizing ||
      phase == SlotUploadPhase.uploading ||
      phase == SlotUploadPhase.validating;

  SlotUploadState copyWith({
    SlotUploadPhase? phase,
    double? progress,
    String? errorMessage,
    String? failureCode,
    Uint8List? previewBytes,
    bool clearError = false,
  }) {
    return SlotUploadState(
      phase: phase ?? this.phase,
      progress: progress ?? this.progress,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      failureCode: clearError ? null : (failureCode ?? this.failureCode),
      previewBytes: previewBytes ?? this.previewBytes,
    );
  }
}

/// Manages private media uploads (session -> binary stream -> complete -> bounded validation polling)
/// and in-memory private previews (never persisting identity documents to disk).
class MediaUploadViewModel
    extends StateNotifier<Map<AssetSlotType, SlotUploadState>> {
  MediaUploadViewModel(this._repo) : super(const {});

  final MediaRepository _repo;
  final Map<AssetSlotType, CancelToken> _cancelTokens = {};
  bool _disposed = false;

  SlotUploadState stateFor(AssetSlotType slot) =>
      state[slot] ?? const SlotUploadState();

  void _updateSlot(AssetSlotType slot, SlotUploadState next) {
    if (_disposed) return;
    state = {...state, slot: next};
  }

  Future<bool> uploadSlotBytes({
    required String eventId,
    required String applicationId,
    required AssetSlotType slot,
    required Uint8List bytes,
    required String mimeType,
    String? existingAssetIdForReplacement,
    bool isReplacement = false,
    VoidCallback? onValidationSettled,
    List<Duration>? pollDelays,
  }) async {
    final validationError = MediaValidationRules.validateBeforeUpload(
      slot: slot,
      byteLength: bytes.length,
      mimeType: mimeType,
    );
    if (validationError != null) {
      _updateSlot(
        slot,
        stateFor(slot).copyWith(
          phase: SlotUploadPhase.failed,
          errorMessage: validationError,
        ),
      );
      return false;
    }

    _cancelTokens[slot]?.cancel();
    final cancelToken = CancelToken();
    _cancelTokens[slot] = cancelToken;

    _updateSlot(
      slot,
      stateFor(slot).copyWith(
        phase: SlotUploadPhase.authorizing,
        progress: 0.05,
        clearError: true,
      ),
    );

    try {
      final session = isReplacement && existingAssetIdForReplacement != null
          ? await _repo.createReplacementSession(
              assetId: existingAssetIdForReplacement,
              expectedBytes: bytes.length,
              declaredMimeType: mimeType,
            )
          : await _repo.createUploadSession(
              eventId: eventId,
              applicationId: applicationId,
              slot: slot,
              expectedBytes: bytes.length,
              declaredMimeType: mimeType,
            );
      if (_disposed || cancelToken.isCancelled) return false;

      _updateSlot(
        slot,
        stateFor(slot).copyWith(
          phase: SlotUploadPhase.uploading,
          progress: 0.1,
        ),
      );

      await _repo.uploadBinaryContent(
        sessionId: session.sessionId,
        bytes: bytes,
        cancelToken: cancelToken,
        onProgress: (sent, total) {
          if (_disposed || cancelToken.isCancelled) return;
          final effectiveTotal = total > 0 ? total : bytes.length;
          final frac = (sent / effectiveTotal).clamp(0.1, 0.92);
          _updateSlot(
            slot,
            stateFor(slot).copyWith(
              phase: SlotUploadPhase.uploading,
              progress: frac,
            ),
          );
        },
      );
      if (_disposed || cancelToken.isCancelled) return false;

      _updateSlot(
        slot,
        stateFor(slot).copyWith(
          phase: SlotUploadPhase.validating,
          progress: 0.96,
        ),
      );

      final complete = await _repo.completeUploadSession(session.sessionId);
      if (_disposed || cancelToken.isCancelled) return false;

      // Bounded backoff polling for ClamAV + Sharp + AES-256-GCM worker completion
      final delays = pollDelays ??
          const [
            Duration(milliseconds: 700),
            Duration(milliseconds: 1200),
            Duration(milliseconds: 2000),
            Duration(milliseconds: 3000),
            Duration(milliseconds: 4000),
            Duration(milliseconds: 5000),
          ];
      var settled = false;
      var rejected = false;
      for (final d in delays) {
        if (_disposed || cancelToken.isCancelled) break;
        await Future<void>.delayed(d);
        if (_disposed || cancelToken.isCancelled) break;
        try {
          final meta = await _repo.getAssetMetadata(complete.assetId);
          if (_disposed || cancelToken.isCancelled) break;
          if (meta.state == 'AVAILABLE_FOR_REVIEW') {
            Uint8List? preview;
            if (slot.isPortfolioSlot) {
              try {
                preview =
                    await _repo.fetchPrivatePreviewBytes(complete.assetId);
              } catch (_) {}
            }
            if (_disposed || cancelToken.isCancelled) break;
            _updateSlot(
              slot,
              SlotUploadState(
                phase: SlotUploadPhase.completed,
                progress: 1.0,
                previewBytes: preview ?? (slot.isPortfolioSlot ? bytes : null),
              ),
            );
            settled = true;
            break;
          } else if (meta.state == 'REJECTED') {
            _updateSlot(
              slot,
              SlotUploadState(
                phase: SlotUploadPhase.failed,
                failureCode: meta.validationFailureCode,
                previewBytes: slot.isPortfolioSlot ? bytes : null,
                errorMessage: meta.displayFeedback ??
                    'File failed server security/quality validation.',
              ),
            );
            settled = true;
            rejected = true;
            break;
          }
        } catch (_) {}
      }

      if (_disposed || cancelToken.isCancelled) {
        _updateSlot(slot, const SlotUploadState(phase: SlotUploadPhase.idle));
        return false;
      }

      if (!settled) {
        _updateSlot(
          slot,
          SlotUploadState(
            phase: SlotUploadPhase.idle,
            previewBytes: slot.isPortfolioSlot ? bytes : null,
          ),
        );
      }

      onValidationSettled?.call();
      return !rejected;
    } catch (err) {
      if (_disposed ||
          cancelToken.isCancelled ||
          (err is DioException && err.type == DioExceptionType.cancel)) {
        _updateSlot(slot, const SlotUploadState(phase: SlotUploadPhase.idle));
        return false;
      }
      final apiErr = ErrorMapper.fromObject(err);
      _updateSlot(
        slot,
        stateFor(slot).copyWith(
          phase: SlotUploadPhase.failed,
          errorMessage: apiErr.message,
        ),
      );
      return false;
    }
  }

  Future<Uint8List?> loadPrivatePreviewOnDemand(
    AssetSlotType slot,
    String assetId, {
    String variant = 'preview',
  }) async {
    try {
      final bytes = await _repo.fetchPrivatePreviewBytes(
        assetId,
        variant: variant,
        purpose: slot == AssetSlotType.identityDocument
            ? 'IDENTITY_SELF_PREVIEW'
            : 'PORTFOLIO_SELF_PREVIEW',
      );
      if (slot.isPortfolioSlot) {
        _updateSlot(slot, stateFor(slot).copyWith(previewBytes: bytes));
      }
      return bytes;
    } catch (_) {
      return null;
    }
  }

  void cancelUpload(AssetSlotType slot) {
    _cancelTokens[slot]?.cancel('Cancelled by user');
    _updateSlot(slot, const SlotUploadState(phase: SlotUploadPhase.idle));
  }

  void clear() {
    for (final token in _cancelTokens.values) {
      if (!token.isCancelled) token.cancel('Session cleared');
    }
    _cancelTokens.clear();
    if (!_disposed) {
      state = const {};
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final token in _cancelTokens.values) {
      if (!token.isCancelled) token.cancel();
    }
    super.dispose();
  }
}

final mediaUploadViewModelProvider = StateNotifierProvider<MediaUploadViewModel,
    Map<AssetSlotType, SlotUploadState>>((ref) {
  return MediaUploadViewModel(ref.watch(mediaRepositoryProvider));
});
