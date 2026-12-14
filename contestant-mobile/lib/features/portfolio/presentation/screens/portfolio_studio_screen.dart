import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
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
import '../view_models/media_upload_view_model.dart';

class PortfolioStudioScreen extends ConsumerStatefulWidget {
  const PortfolioStudioScreen({super.key});

  @override
  ConsumerState<PortfolioStudioScreen> createState() =>
      _PortfolioStudioScreenState();
}

class _PortfolioStudioScreenState extends ConsumerState<PortfolioStudioScreen> {
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _preloadPreviews());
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

  Future<void> _pickAndUpload(
    AssetSlotType slot,
    ImageSource source, {
    ApplicationAssetModel? existingAsset,
  }) async {
    final appData = ref.read(applicationViewModelProvider).dataOrNull;
    final app = appData?.application;
    if (app == null) return;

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
        if (cropped != null) {
          pathToUpload = cropped.path;
          if (cropped.path != picked.path) {
            croppedTempPath = cropped.path;
          }
        }
      } catch (_) {
        // Fall back to original picked image if cropper UI is unavailable (e.g., tests).
      }

      final bytes = await File(pathToUpload).readAsBytes();
      final lower = pathToUpload.toLowerCase();
      final mime = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';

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

      if (mounted && ok) {
        MkDialogs.showSnackBar(
          context,
          '${slot.label} uploaded and queued for validation.',
        );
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
    ApplicationAssetModel? existingAsset,
  ) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'PORTFOLIO STUDIO',
      title: slot.label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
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
              Navigator.of(context).pop();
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
              Navigator.of(context).pop();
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
                  const SizedBox(height: MkSpacing.md),
                  for (var rowStart = 0; rowStart < slots.length; rowStart += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                                        isUploaded:
                                            asset?.isReadyForSubmission ==
                                                    true ||
                                                tone == MkBadgeTone.success,
                                        isAttentionNeeded:
                                            asset?.needsReupload == true ||
                                                tone == MkBadgeTone.error,
                                        statusText: label,
                                        feedbackMessage: upload.errorMessage ??
                                            asset?.reviewFeedback,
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
                                                    slot, asset),
                                        onPreviewTap:
                                            asset?.isReadyForSubmission == true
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
