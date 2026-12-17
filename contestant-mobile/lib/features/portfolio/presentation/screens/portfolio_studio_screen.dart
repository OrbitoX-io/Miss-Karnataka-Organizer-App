import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart' show MkInfoBanner;
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_media_preview.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_upload_card.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../application/data/models/application_models.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../data/repositories/media_repository.dart';
import '../view_models/media_upload_view_model.dart';

class PortfolioStudioScreen extends ConsumerStatefulWidget {
  const PortfolioStudioScreen({super.key});

  @override
  ConsumerState<PortfolioStudioScreen> createState() =>
      _PortfolioStudioScreenState();
}

class _PortfolioStudioScreenState extends ConsumerState<PortfolioStudioScreen> {
  final ImagePicker _picker = ImagePicker();
  Timer? _pendingPollTimer;
  int _pendingPollCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _preloadPreviews());
  }

  @override
  void dispose() {
    _pendingPollTimer?.cancel();
    super.dispose();
  }

  void _syncPendingValidationTimer(bool hasPendingValidation) {
    if (!mounted) return;
    if (!hasPendingValidation) {
      _pendingPollTimer?.cancel();
      _pendingPollTimer = null;
      _pendingPollCount = 0;
      return;
    }
    if (_pendingPollTimer != null || _pendingPollCount >= 10) return;

    _pendingPollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) {
        _pendingPollTimer?.cancel();
        _pendingPollTimer = null;
        return;
      }
      _pendingPollCount += 1;
      final eventId = ref.read(selectedEditionIdProvider);
      if (eventId != null) {
        ref.read(applicationViewModelProvider.notifier).loadForEvent(
              eventId,
              isAuthenticated: ref.read(authProvider).isAuthenticated,
            );
      }
      if (_pendingPollCount >= 10) {
        _pendingPollTimer?.cancel();
        _pendingPollTimer = null;
      }
    });
  }

  Future<void> _preloadPreviews() async {
    final app = ref.read(applicationViewModelProvider).dataOrNull?.application;
    if (app == null) return;
    final uploader = ref.read(mediaUploadViewModelProvider.notifier);
    for (final slot in AssetSlotType.portfolioSlots) {
      final asset = app.assetForSlot(slot);
      if (asset != null &&
          asset.isReadyForSubmission &&
          uploader.stateFor(slot).previewBytes == null) {
        await uploader.loadPrivatePreviewOnDemand(slot, asset.id);
      }
    }
  }

  bool _areAllFourPortfolioUploaded(
    ApplicationModel? app,
    Map<AssetSlotType, SlotUploadState> uploads,
  ) {
    return AssetSlotType.portfolioSlots.every((s) {
      final asset = app?.assetForSlot(s);
      final upload = uploads[s];
      final uploadDone = upload?.phase == SlotUploadPhase.completed;
      final serverPresent = asset != null &&
          !asset.isRejected &&
          !asset.needsReupload &&
          (asset.isReadyForSubmission || asset.state == 'PENDING_VALIDATION');
      return uploadDone || serverPresent;
    });
  }

  Future<void> _pickAndUpload(
    AssetSlotType slot,
    ImageSource source, {
    ApplicationAssetModel? existingAsset,
  }) async {
    final appData = ref.read(applicationViewModelProvider).dataOrNull;
    final app = appData?.application;
    if (app == null) return;
    final wasAllFourUploaded = _areAllFourPortfolioUploaded(
      app,
      ref.read(mediaUploadViewModelProvider),
    );

    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 92,
    );
    if (picked == null) return;

    String pathToUpload = picked.path;
    String? croppedTempPath;
    try {
      try {
        final cropped = await ImageCropper().cropImage(
          sourcePath: picked.path,
          compressQuality: 90,
          compressFormat: ImageCompressFormat.jpg,
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Frame ${slot.label}',
              toolbarColor: MkColors.primaryInk,
              toolbarWidgetColor: MkColors.pureWhite,
            ),
            IOSUiSettings(title: 'Frame ${slot.label}'),
          ],
        );
        if (cropped == null) {
          // User tapped Cancel inside the image cropper UI; do not upload.
          return;
        }
        pathToUpload = cropped.path;
        if (cropped.path != picked.path) {
          croppedTempPath = cropped.path;
        }
      } on MissingPluginException {
        // Fall back to original picked image when cropper platform channel is unavailable (e.g., tests).
      } on UnimplementedError {
        // Fall back on platforms without native cropper support.
      }

      final bytes = await File(pathToUpload).readAsBytes();
      final mime = MediaValidationRules.detectSupportedMimeType(
        bytes,
        fileName: pathToUpload,
      );
      if (mime == null || !MediaValidationRules.portfolioMimes.contains(mime)) {
        if (mounted) {
          MkDialogs.showSnackBar(
            context,
            'Unsupported format. Please select a JPEG or PNG photo.',
            isError: true,
          );
        }
        return;
      }

      if (!mounted) return;
      final ok = await ref
          .read(mediaUploadViewModelProvider.notifier)
          .uploadSlotBytes(
            eventId: appData!.eventId,
            applicationId: app.id,
            slot: slot,
            bytes: bytes,
            mimeType: mime,
            existingAssetIdForReplacement: existingAsset?.id,
            isReplacement: existingAsset?.needsReupload == true,
            onValidationSettled: () {
              final eventId = ref.read(selectedEditionIdProvider);
              if (eventId != null) {
                ref.read(applicationViewModelProvider.notifier).loadForEvent(
                      eventId,
                      isAuthenticated: ref.read(authProvider).isAuthenticated,
                    );
              }
            },
          );

      if (mounted) {
        final uploads = ref.read(mediaUploadViewModelProvider);
        final slotState = uploads[slot];
        if (ok) {
          final latestApp =
              ref.read(applicationViewModelProvider).dataOrNull?.application ??
                  app;
          final nowAllFourUploaded =
              _areAllFourPortfolioUploaded(latestApp, uploads);
          if (!wasAllFourUploaded && nowAllFourUploaded) {
            await MkDialogs.celebrate(
              context,
              title: 'Portfolio Complete!',
              badgeLabel: '4 OF 4 FRAMES UPLOADED',
              message:
                  'All four editorial portfolio frames are securely uploaded for your Miss Karnataka application.',
              icon: Icons.photo_library_rounded,
              accentColor: MkColors.success,
              buttonLabel: 'Wonderful!',
            );
          } else {
            final isValidated = slotState?.phase == SlotUploadPhase.completed;
            MkDialogs.showSnackBar(
              context,
              isValidated
                  ? '${slot.label} uploaded and validated.'
                  : '${slot.label} uploaded and queued for validation.',
            );
          }
        } else {
          final errMsg = slotState?.errorMessage;
          if (errMsg != null && errMsg.isNotEmpty) {
            MkDialogs.showSnackBar(context, errMsg, isError: true);
          }
        }
      }
    } finally {
      if (croppedTempPath != null) {
        try {
          final file = File(croppedTempPath);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }
    }
  }

  void _showSourceSheet(
    AssetSlotType slot,
    ApplicationAssetModel? existingAsset, {
    String? feedbackMessage,
    String? failureCode,
    bool isError = false,
  }) {
    final hint = _actionableHint(failureCode);
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'PORTFOLIO STUDIO',
      title: slot.label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (feedbackMessage != null && feedbackMessage.isNotEmpty) ...[
            MkInfoBanner(
              title: isError ? 'Why This Frame Failed' : 'Organizer Feedback',
              message:
                  hint != null ? '$feedbackMessage\n\n$hint' : feedbackMessage,
              icon: isError
                  ? Icons.error_outline_rounded
                  : Icons.warning_amber_rounded,
              tintColor: isError ? MkColors.errorPale : MkColors.warningPale,
              iconColor: isError ? MkColors.error : MkColors.warning,
            ),
            const SizedBox(height: MkSpacing.md),
          ],
          Text(slot.guidance, style: MkTypography.body),
          const SizedBox(height: MkSpacing.xs),
          Text(
            'Accepted: JPEG or PNG • Maximum 10 MB • Validated via quarantine scan',
            style: MkTypography.caption,
          ),
          const SizedBox(height: MkSpacing.md),
          MkPrimaryButton(
            label: 'Choose from Gallery',
            icon: Icons.photo_library_outlined,
            onPressed: () {
              MkDialogs.dismissSheet(context);
              _pickAndUpload(
                slot,
                ImageSource.gallery,
                existingAsset: existingAsset,
              );
            },
          ),
          const SizedBox(height: MkSpacing.sm),
          MkSecondaryButton(
            label: 'Take Photo with Camera',
            icon: Icons.camera_alt_outlined,
            onPressed: () {
              MkDialogs.dismissSheet(context);
              _pickAndUpload(
                slot,
                ImageSource.camera,
                existingAsset: existingAsset,
              );
            },
          ),
        ],
      ),
    );
  }

  String? _resolveFeedback(
    ApplicationAssetModel? asset,
    SlotUploadState upload,
  ) {
    if (upload.isBusy || upload.phase == SlotUploadPhase.completed) {
      return null;
    }
    final local = upload.errorMessage?.trim();
    if (local != null && local.isNotEmpty) return local;
    return asset?.displayFeedback;
  }

  String? _actionableHint(String? failureCode) {
    switch (failureCode) {
      case 'FILE_FORMAT_UNSUPPORTED':
        return 'Tip: Pick a standard JPEG or PNG photo (avoid HEIC/WebP or crop before uploading).';
      case 'IMAGE_DIMENSIONS_INVALID':
        return 'Tip: Use a sharp photo between 200x200 px and 10000x10000 px.';
      case 'FILE_CORRUPTED':
        return 'Tip: Re-save or take a fresh photo and upload again.';
      case 'SECURITY_SCAN_TIMEOUT':
      case 'SECURITY_SCAN_UNAVAILABLE':
        return 'Tip: The server virus scanner is temporarily unavailable. Wait a moment and tap retry.';
      default:
        return null;
    }
  }

  Widget? _buildAttentionBanner(
    ApplicationModel app,
    Map<AssetSlotType, SlotUploadState> uploadStates,
  ) {
    final issues = <({
      AssetSlotType slot,
      String message,
      String? code,
      bool isError,
    })>[];

    for (final slot in AssetSlotType.portfolioSlots) {
      final asset = app.assetForSlot(slot);
      final upload = uploadStates[slot] ?? const SlotUploadState();
      if (upload.isBusy || upload.phase == SlotUploadPhase.completed) continue;
      final (_, tone) = _resolveBadge(asset, upload);
      final isErr = tone == MkBadgeTone.error;
      final isWarn = asset?.needsReupload == true;
      if (!isErr && !isWarn) continue;

      final msg = _resolveFeedback(asset, upload) ??
          'Validation failed. Tap this frame to retry.';
      issues.add((
        slot: slot,
        message: msg,
        code: upload.failureCode ?? asset?.validationFailureCode,
        isError: isErr,
      ));
    }

    if (issues.isEmpty) return null;

    final hasHardError = issues.any((i) => i.isError);
    final uniqueMessages = issues.map((i) => i.message).toSet();
    final uniqueCodes =
        issues.map((i) => i.code).whereType<String>().toSet();
    final hint =
        uniqueCodes.length == 1 ? _actionableHint(uniqueCodes.first) : null;

    final title = issues.length == 1
        ? '${issues.first.slot.label} ${hasHardError ? 'Rejected' : 'Needs Update'}'
        : '${issues.length} Frames ${hasHardError ? 'Rejected' : 'Need Update'}';

    final String body;
    if (uniqueMessages.length == 1) {
      final prefix = issues.length > 1
          ? 'All ${issues.length} frames failed with:\n'
          : '';
      body =
          '$prefix${uniqueMessages.first}${hint != null ? '\n$hint' : ''}\nTap any highlighted frame below to re-upload.';
    } else {
      final lines = issues.map((i) => '• ${i.slot.label}: ${i.message}').join('\n');
      body = '$lines\nTap any highlighted frame below to re-upload.';
    }

    return MkInfoBanner(
      title: title,
      message: body,
      icon: hasHardError
          ? Icons.error_outline_rounded
          : Icons.warning_amber_rounded,
      tintColor: hasHardError ? MkColors.errorPale : MkColors.warningPale,
      iconColor: hasHardError ? MkColors.error : MkColors.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appData = ref.watch(applicationViewModelProvider).dataOrNull;
    final app = appData?.application;
    final uploadStates = ref.watch(mediaUploadViewModelProvider);

    final slots = AssetSlotType.portfolioSlots;
    final readyCount = app == null
        ? 0
        : slots
            .where((s) => app.assetForSlot(s)?.isReadyForSubmission == true)
            .length;
    final hasPendingValidation = app != null &&
        slots.any((s) {
          final asset = app.assetForSlot(s);
          final upload = uploadStates[s] ?? const SlotUploadState();
          return !upload.isBusy && asset?.state == 'PENDING_VALIDATION';
        });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _syncPendingValidationTimer(hasPendingValidation),
    );
    final attentionBanner =
        app == null ? null : _buildAttentionBanner(app, uploadStates);

    return MkScaffold(
      appBar: const MkAppBar(
        title: 'Portfolio Studio',
        subtitle: '4 Mandatory Frames',
      ),
      safeTop: false,
      body: app == null
          ? MkEmptyState(
              title: 'Start Application First',
              message:
                  'Complete your eligibility verification to open your 4-frame contestant portfolio studio.',
              actionLabel: 'Check Eligibility',
              onAction: () => context.pushReplacement(RoutePaths.eligibility),
            )
          : MkPageScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MkPageHeader(
                    eyebrow: 'PORTFOLIO STUDIO',
                    title: 'Your 4 Portfolio Frames',
                    subtitle:
                        '$readyCount of ${slots.length} frames validated for organizer review.',
                  ),
                  const SizedBox(height: MkSpacing.md),
                  MkStaggeredEntrance(
                    index: 0,
                    child: MkInfoBanner(
                      title: 'Studio Guidelines',
                      message:
                          'Upload natural, well-lit frames without heavy filters. All 4 slots are encrypted and scanned before organizer review.',
                      icon: Icons.photo_camera_front_outlined,
                      tintColor: MkColors.softPlum,
                      iconColor: MkColors.primaryPlum,
                    ),
                  ),
                  if (attentionBanner != null) ...[
                    const SizedBox(height: MkSpacing.sm),
                    attentionBanner,
                  ],
                  const SizedBox(height: MkSpacing.md),
                  for (var rowStart = 0; rowStart < slots.length; rowStart += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var col = 0; col < 2; col++) ...[
                              if (col > 0) const SizedBox(width: 12),
                              if (rowStart + col < slots.length)
                                Expanded(
                                  child: Builder(
                                    builder: (context) {
                                      final index = rowStart + col;
                                      final slot = slots[index];
                                      final asset = app.assetForSlot(slot);
                                      final upload = uploadStates[slot] ??
                                          const SlotUploadState();
                                      final canEditSlot = app.isEditable ||
                                          asset?.needsReupload == true;
                                      final (label, tone) =
                                          _resolveBadge(asset, upload);
                                      final feedback =
                                          _resolveFeedback(asset, upload);
                                      final failureCode = upload.failureCode ??
                                          asset?.validationFailureCode;
                                      final preview =
                                          _buildPreview(upload.previewBytes);

                                      return MkStaggeredEntrance(
                                        index: index + 1,
                                        child: MkPastelUploadTile(
                                          label: slot.label,
                                          hint: slot.guidance,
                                          icon: switch (slot.index) {
                                            0 => Icons.face_retouching_natural,
                                            1 => Icons.accessibility_new_rounded,
                                            2 => Icons.person_outline_rounded,
                                            _ => Icons.auto_awesome_outlined,
                                          },
                                          isUploaded: !upload.isBusy &&
                                              (asset?.isReadyForSubmission ==
                                                      true ||
                                                  tone == MkBadgeTone.success),
                                          isAttentionNeeded:
                                              asset?.needsReupload == true ||
                                                  tone == MkBadgeTone.error,
                                          isError: tone == MkBadgeTone.error,
                                          statusText: label,
                                          feedbackMessage: feedback,
                                          uploadProgress: upload.isBusy
                                              ? upload.progress
                                              : null,
                                          previewWidget: preview,
                                          onTap: !canEditSlot
                                              ? null
                                              : upload.isBusy
                                                  ? () => ref
                                                      .read(
                                                          mediaUploadViewModelProvider
                                                              .notifier)
                                                      .cancelUpload(slot)
                                                  : () => _showSourceSheet(
                                                        slot,
                                                        asset,
                                                        feedbackMessage:
                                                            feedback,
                                                        failureCode:
                                                            failureCode,
                                                        isError: tone ==
                                                            MkBadgeTone.error,
                                                      ),
                                          onPreviewTap:
                                              asset?.isReadyForSubmission ==
                                                      true
                                                  ? () => _showFullPreview(
                                                        context,
                                                        slot,
                                                        asset!.id,
                                                        upload.previewBytes,
                                                      )
                                                  : null,
                                        ),
                                      );
                                    },
                                  ),
                                )
                              else
                                const Spacer(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: MkSpacing.md),
                  MkPrimaryButton(
                    label: 'Continue to Identity Documents',
                    icon: Icons.badge_outlined,
                    onPressed: () => context.push(RoutePaths.documents),
                  ),
                ],
              ),
            ),
    );
  }

  Widget? _buildPreview(Uint8List? bytes) {
    if (bytes == null) return null;
    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      cacheWidth: 240,
    );
  }

  (String, MkBadgeTone) _resolveBadge(
    ApplicationAssetModel? asset,
    SlotUploadState upload,
  ) {
    if (upload.phase == SlotUploadPhase.authorizing) {
      return ('AUTHORIZING', MkBadgeTone.gold);
    }
    if (upload.phase == SlotUploadPhase.uploading) {
      return ('UPLOADING', MkBadgeTone.gold);
    }
    if (upload.phase == SlotUploadPhase.validating) {
      return ('SCANNING', MkBadgeTone.plum);
    }
    if (upload.phase == SlotUploadPhase.failed) {
      if (asset?.isRejected == true) {
        return ('REJECTED', MkBadgeTone.error);
      }
      return ('UPLOAD FAILED', MkBadgeTone.error);
    }
    if (asset == null || asset.state == 'NOT_UPLOADED') {
      return ('REQUIRED', MkBadgeTone.neutral);
    }
    if (asset.needsReupload) {
      return ('REUPLOAD REQUESTED', MkBadgeTone.warning);
    }
    if (asset.reviewState == 'APPROVED') {
      return ('APPROVED', MkBadgeTone.success);
    }
    if (asset.state == 'AVAILABLE_FOR_REVIEW') {
      return ('VALIDATED', MkBadgeTone.success);
    }
    if (asset.state == 'PENDING_VALIDATION') {
      return ('VALIDATING', MkBadgeTone.plum);
    }
    if (asset.state == 'REJECTED' || asset.reviewState == 'REJECTED') {
      return ('REJECTED', MkBadgeTone.error);
    }
    return (asset.state, MkBadgeTone.neutral);
  }

  Future<void> _showFullPreview(
    BuildContext context,
    AssetSlotType slot,
    String assetId,
    Uint8List? cachedBytes,
  ) async {
    final bytes = cachedBytes ??
        await ref
            .read(mediaUploadViewModelProvider.notifier)
            .loadPrivatePreviewOnDemand(slot, assetId);
    if (!context.mounted) return;
    if (bytes == null) {
      MkDialogs.showSnackBar(
        context,
        'Could not load decrypted preview right now.',
        isError: true,
      );
      return;
    }
    await MkPastelMediaPreview.show(
      context,
      title: 'Portfolio Frame',
      eyebrow: 'STUDIO PORTFOLIO PREVIEW',
      subtitle: slot.name,
      bytes: bytes,
    );
  }
}
