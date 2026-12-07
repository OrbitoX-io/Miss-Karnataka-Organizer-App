import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_upload_card.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../application/data/models/application_models.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../../portfolio/presentation/view_models/media_upload_view_model.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  final ImagePicker _imagePicker = ImagePicker();

  Future<void> _pickPdfOrImage({
    required bool asPdfOrFile,
    ApplicationAssetModel? existingAsset,
  }) async {
    final appData = ref.read(applicationViewModelProvider).dataOrNull;
    final app = appData?.application;
    if (app == null) return;

    if (asPdfOrFile) {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final file = res.files.first;
      final bytes = file.bytes ??
          (file.path != null ? await File(file.path!).readAsBytes() : null);
      if (bytes == null) return;
      final ext = (file.extension ?? '').toLowerCase();
      final mime = ext == 'pdf'
          ? 'application/pdf'
          : ext == 'png'
              ? 'image/png'
              : 'image/jpeg';

      if (!mounted) return;
      await ref.read(mediaUploadViewModelProvider.notifier).uploadSlotBytes(
            eventId: appData!.eventId,
            applicationId: app.id,
            slot: AssetSlotType.identityDocument,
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
      return;
    }

    final picked = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 92,
    );
    if (picked == null) return;
    final bytes = await File(picked.path).readAsBytes();
    final mime =
        picked.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
    if (!mounted) return;
    await ref.read(mediaUploadViewModelProvider.notifier).uploadSlotBytes(
          eventId: appData!.eventId,
          applicationId: app.id,
          slot: AssetSlotType.identityDocument,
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
  }

  Future<void> _viewInMemoryPreview(String assetId) async {
    final bytes = await ref
        .read(mediaUploadViewModelProvider.notifier)
        .loadPrivatePreviewOnDemand(
          AssetSlotType.identityDocument,
          assetId,
          variant: 'original',
        );
    if (!mounted) return;
    if (bytes == null) {
      MkDialogs.showSnackBar(
        context,
        'Unable to stream decrypted document preview.',
        isError: true,
      );
      return;
    }
    final isPdf = bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MkColors.pearlWhite,
        title: const Text('Encrypted Identity Document'),
        content: isPdf
            ? Text(
                'PDF document verified (${(bytes.length / 1024).round()} KB). Held strictly in memory and never cached to disk.',
                style: MkTypography.body,
              )
            : Image.memory(bytes, fit: BoxFit.contain),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appData = ref.watch(applicationViewModelProvider).dataOrNull;
    final app = appData?.application;
    final rules = appData?.rules;
    final uploadStates = ref.watch(mediaUploadViewModelProvider);
    final upload =
        uploadStates[AssetSlotType.identityDocument] ?? const SlotUploadState();

    final asset = app?.assetForSlot(AssetSlotType.identityDocument);
    final canUpload =
        app != null && (app.isEditable || asset?.needsReupload == true);

    return Scaffold(
      appBar: const MkAppBar(
        title: 'Identity Vault',
        subtitle: 'AES-256-GCM Encrypted',
      ),
      body: app == null
          ? MkEmptyState(
              title: 'Start Application First',
              message:
                  'Complete eligibility verification before uploading your private identity document.',
              actionLabel: 'Check Eligibility',
              onAction: () => context.go(RoutePaths.eligibility),
            )
          : ListView(
              padding: MkSpacing.screenPadding,
              children: [
                MkRoyalCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.enhanced_encryption_outlined,
                            color: MkColors.champagneGold,
                          ),
                          const SizedBox(width: MkSpacing.xs),
                          Text(
                            'ZERO-CACHE SECURITY',
                            style: MkTypography.eyebrow.copyWith(
                              color: MkColors.champagneGold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Your identity document is envelope-encrypted with RSA-OAEP + AES-256-GCM on our private server, never stored publicly, and never cached on your device.',
                        style: MkTypography.body.copyWith(
                          color: MkColors.inkOnDarkMuted,
                        ),
                      ),
                      const SizedBox(height: MkSpacing.sm),
                      MkStatusBadge(
                        label:
                            'Verification: ${app.identityVerificationState.replaceAll('_', ' ')}',
                        tone: app.identityVerificationState == 'VERIFIED'
                            ? MkBadgeTone.success
                            : app.identityVerificationState ==
                                        'REUPLOAD_REQUESTED' ||
                                    app.identityVerificationState == 'REJECTED'
                                ? MkBadgeTone.warning
                                : MkBadgeTone.gold,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: MkSpacing.md),
                MkUploadCard(
                  title: 'Government Photo ID',
                  subtitle: rules != null && rules.requiredDocumentTypes.isNotEmpty
                      ? 'Accepted: ${rules.requiredDocumentTypes.join(', ')} (JPEG, PNG, or PDF • Max 10 MB)'
                      : 'Accepted: Aadhaar, Passport, or Voter ID (JPEG, PNG, or PDF • Max 10 MB)',
                  leadingIcon: Icons.shield_outlined,
                  statusLabel: _statusLabel(asset, upload),
                  statusTone: _statusTone(asset, upload),
                  uploadProgress: upload.isBusy ? upload.progress : null,
                  feedbackMessage: upload.errorMessage ?? asset?.reviewFeedback,
                  primaryActionLabel: !canUpload
                      ? null
                      : upload.isBusy
                          ? 'Cancel'
                          : (asset?.needsReupload == true
                              ? 'Upload Replacement'
                              : 'Select PDF or Image'),
                  onPrimaryAction: !canUpload
                      ? null
                      : upload.isBusy
                          ? () => ref
                              .read(mediaUploadViewModelProvider.notifier)
                              .cancelUpload(AssetSlotType.identityDocument)
                          : () => _pickPdfOrImage(
                                asPdfOrFile: true,
                                existingAsset: asset,
                              ),
                  secondaryActionLabel: canUpload && !upload.isBusy
                      ? 'Capture Photo'
                      : asset?.isReadyForSubmission == true
                          ? 'Secure View'
                          : null,
                  onSecondaryAction: canUpload && !upload.isBusy
                      ? () => _pickPdfOrImage(
                            asPdfOrFile: false,
                            existingAsset: asset,
                          )
                      : asset?.isReadyForSubmission == true
                          ? () => _viewInMemoryPreview(asset!.id)
                          : null,
                ),
                const SizedBox(height: MkSpacing.lg),
                MkPrimaryButton(
                  label: 'Review & Submit Application',
                  onPressed: () => context.go(RoutePaths.journey),
                ),
              ],
            ),
    );
  }

  String _statusLabel(ApplicationAssetModel? asset, SlotUploadState upload) {
    if (upload.isBusy) return 'ENCRYPTING & UPLOADING';
    if (upload.phase == SlotUploadPhase.failed) return 'FAILED';
    if (asset == null || asset.state == 'NOT_UPLOADED') return 'REQUIRED';
    if (asset.needsReupload) return 'REUPLOAD REQUESTED';
    if (asset.state == 'AVAILABLE_FOR_REVIEW') return 'VALIDATED';
    return asset.state.replaceAll('_', ' ');
  }

  MkBadgeTone _statusTone(
    ApplicationAssetModel? asset,
    SlotUploadState upload,
  ) {
    if (upload.isBusy) return MkBadgeTone.gold;
    if (upload.phase == SlotUploadPhase.failed) return MkBadgeTone.error;
    if (asset == null || asset.state == 'NOT_UPLOADED') return MkBadgeTone.neutral;
    if (asset.needsReupload) return MkBadgeTone.warning;
    if (asset.state == 'AVAILABLE_FOR_REVIEW') return MkBadgeTone.success;
    return MkBadgeTone.plum;
  }
}
