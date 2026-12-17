import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_media_preview.dart';
import '../../../../core/design_system/components/mk_progress_bar.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/state/async_state.dart';
import '../../../application/data/models/application_models.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../../identity_profile/data/models/identity_profile_models.dart';
import '../../../identity_profile/presentation/view_models/identity_profile_view_model.dart';
import '../../../identity_profile/presentation/widgets/kyc_components.dart';
import '../../../portfolio/data/repositories/media_repository.dart';
import '../../../portfolio/presentation/view_models/media_upload_view_model.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _reuseConfirmed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authProvider).isAuthenticated) {
        ref.read(identityProfileViewModelProvider.notifier).load(silent: true);
      }
    });
  }

  Future<void> _pickDocumentFromFiles({
    ApplicationAssetModel? existingAsset,
  }) async {
    try {
      // Use FileType.any so iOS Files / Android DocumentProviders never gray out PDFs
      // due to strict UTI/EXTRA_MIME_TYPES filtering; magic bytes are verified below.
      final res = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;

      final file = res.files.first;
      Uint8List? bytes = file.bytes;
      if (bytes == null && file.path != null) {
        bytes = await File(file.path!).readAsBytes();
      }
      if (bytes == null && file.readStream != null) {
        final builder = BytesBuilder(copy: false);
        await for (final chunk in file.readStream!) {
          builder.add(chunk);
        }
        bytes = builder.takeBytes();
      }

      if (bytes == null || bytes.isEmpty) {
        if (mounted) {
          MkDialogs.showSnackBar(
            context,
            'Could not read the selected file. Please try copying it locally first.',
            isError: true,
          );
        }
        return;
      }

      final mime = MediaValidationRules.detectSupportedMimeType(
        bytes,
        fileName: file.name,
      );
      if (mime == null) {
        if (mounted) {
          MkDialogs.showSnackBar(
            context,
            'Unsupported file format (${file.name}). Please select a PDF, JPEG, or PNG document.',
            isError: true,
          );
        }
        return;
      }

      await _uploadDocumentBytes(
        bytes: bytes,
        mimeType: mime,
        existingAsset: existingAsset,
      );
    } catch (err) {
      if (mounted) {
        MkDialogs.showSnackBar(
          context,
          'Could not select document: $err',
          isError: true,
        );
      }
    }
  }

  Future<void> _pickImage(
    ImageSource source, {
    ApplicationAssetModel? existingAsset,
  }) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 92,
      );
      if (picked == null) return;
      final bytes = await File(picked.path).readAsBytes();
      final mime = MediaValidationRules.detectSupportedMimeType(
            bytes,
            fileName: picked.name,
          ) ??
          'image/jpeg';

      await _uploadDocumentBytes(
        bytes: bytes,
        mimeType: mime,
        existingAsset: existingAsset,
      );
    } catch (err) {
      if (mounted) {
        MkDialogs.showSnackBar(
          context,
          'Could not select image: $err',
          isError: true,
        );
      }
    }
  }

  Future<void> _uploadDocumentBytes({
    required Uint8List bytes,
    required String mimeType,
    ApplicationAssetModel? existingAsset,
  }) async {
    final appData = ref.read(applicationViewModelProvider).dataOrNull;
    final app = appData?.application;
    if (app == null || !mounted) return;

    final ok =
        await ref.read(mediaUploadViewModelProvider.notifier).uploadSlotBytes(
              eventId: appData!.eventId,
              applicationId: app.id,
              slot: AssetSlotType.identityDocument,
              bytes: bytes,
              mimeType: mimeType,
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
      if (ok) {
        await MkDialogs.celebrate(
          context,
          title: 'KYC Uploaded!',
          badgeLabel: 'ENCRYPTED VAULT',
          message:
              'Your identity document has been encrypted and queued for organizer verification.',
          icon: Icons.verified_user_rounded,
          accentColor: MkColors.success,
          buttonLabel: 'Continue',
        );
      } else {
        final errMsg = ref
            .read(mediaUploadViewModelProvider)[AssetSlotType.identityDocument]
            ?.errorMessage;
        if (errMsg != null) {
          MkDialogs.showSnackBar(context, errMsg, isError: true);
        }
      }
    }
  }

  void _showUploadSourceSheet(ApplicationAssetModel? existingAsset) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: 'MY KYC VAULT',
      title: 'Upload KYC Document',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'KYC (identity document verification): Select a PDF, JPEG, or PNG copy of your Aadhaar, Passport, Voter ID, or Driving License (max 10 MB).',
            style: MkTypography.body,
          ),
          const SizedBox(height: MkSpacing.md),
          MkPrimaryButton(
            label: 'Browse PDF / Document',
            icon: Icons.picture_as_pdf_outlined,
            onPressed: () {
              MkDialogs.dismissSheet(context);
              _pickDocumentFromFiles(existingAsset: existingAsset);
            },
          ),
          const SizedBox(height: MkSpacing.sm),
          MkSecondaryButton(
            label: 'Choose Image from Gallery',
            icon: Icons.photo_library_outlined,
            onPressed: () {
              MkDialogs.dismissSheet(context);
              _pickImage(
                ImageSource.gallery,
                existingAsset: existingAsset,
              );
            },
          ),
          const SizedBox(height: MkSpacing.sm),
          MkSecondaryButton(
            label: 'Capture Photo with Camera',
            icon: Icons.camera_alt_outlined,
            onPressed: () {
              MkDialogs.dismissSheet(context);
              _pickImage(
                ImageSource.camera,
                existingAsset: existingAsset,
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showMemoryPreviewDialog(
    BuildContext context, {
    required String title,
    required Uint8List bytes,
  }) {
    return MkPastelMediaPreview.show(
      context,
      title: title,
      eyebrow: 'ENCRYPTED KYC VAULT',
      bytes: bytes,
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
    await _showMemoryPreviewDialog(
      context,
      title: 'Encrypted KYC Document',
      bytes: bytes,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(applicationViewModelProvider);
    final appData = appState.dataOrNull;
    final app = appData?.application;
    final rules = appData?.rules;
    final idProfileState = ref.watch(identityProfileViewModelProvider);
    final idProfile = idProfileState.dataOrNull ?? GovernmentIdProfile.empty();
    final uploadStates = ref.watch(mediaUploadViewModelProvider);
    final upload =
        uploadStates[AssetSlotType.identityDocument] ?? const SlotUploadState();

    final asset = app?.assetForSlot(AssetSlotType.identityDocument);
    final canUpload =
        app != null && (app.isEditable || asset?.needsReupload == true);

    final appCanonicalKyc = app != null
        ? parseCanonicalKycStatus(
            app.identityVerificationState,
            exists: asset != null && asset.state != 'NOT_UPLOADED',
            hasIncompleteDetails: asset != null &&
                asset.state != 'NOT_UPLOADED' &&
                asset.state != 'DELETED' &&
                (app.privateDetails?.maskedIdNumber == null ||
                    app.privateDetails?.idDocumentType == null),
          )
        : CanonicalKycStatus.notStarted;

    return MkScaffold(
      safeTop: false,
      appBar: const MkAppBar(
        title: 'My KYC Vault',
        subtitle: 'KYC (identity document verification)',
      ),
      body: app == null
          ? MkEmptyState(
              title: 'Start Application First',
              message:
                  'Complete eligibility verification before attaching your KYC details.',
              actionLabel: 'Check Eligibility',
              onAction: () => context.go(RoutePaths.eligibility),
            )
          : MkPageScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MkStaggeredEntrance(
                    index: 0,
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            MkColors.deepRoyalPlum,
                            MkColors.primaryInk,
                          ],
                        ),
                        borderRadius: MkRadii.organicTopLeft,
                        boxShadow: MkShadows.pastelLifted,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.enhanced_encryption_outlined,
                                color: MkColors.champagne,
                              ),
                              const SizedBox(width: MkSpacing.xs),
                              Text(
                                'MY KYC · ZERO-CACHE SECURITY',
                                style: MkTypography.eyebrow.copyWith(
                                  color: MkColors.champagne,
                                  letterSpacing: 1.3,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'KYC (identity document verification): Your document number and copy are envelope-encrypted with RSA-OAEP + AES-256-GCM privately, never stored publicly, and reviewed by authorized Miss Karnataka officers.',
                            style: MkTypography.body.copyWith(
                              color: MkColors.inkOnDarkMuted,
                            ),
                          ),
                          const SizedBox(height: MkSpacing.sm),
                          KycStatusBadge(
                            status: appCanonicalKyc,
                            showFullMessage: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: MkSpacing.md),
                  MkStaggeredEntrance(
                    index: 1,
                    child: _buildProfileIdentityIntegrationCard(
                      context,
                      appData: appData!,
                      app: app,
                      idProfile: idProfile,
                      asset: asset,
                      isSubmitting: appState.isSubmitting,
                      canModify: canUpload,
                    ),
                  ),
                  const SizedBox(height: MkSpacing.md),
                  if (asset != null && asset.state != 'NOT_UPLOADED')
                    MkStaggeredEntrance(
                      index: 2,
                      child: _PastelDocumentActionCard(
                        icon: Icons.shield_outlined,
                        title: 'Application KYC Evidence',
                        subtitle: app.privateDetails?.maskedIdNumber != null
                            ? '${app.privateDetails?.idDocumentType ?? 'KYC'} • ${app.privateDetails!.maskedIdNumber!}'
                            : 'Direct edition KYC document',
                        statusLabel: _statusLabel(asset, upload),
                        statusTone: _statusTone(asset, upload),
                        uploadProgress: upload.isBusy ? upload.progress : null,
                        feedbackMessage: upload.isBusy ||
                                upload.phase == SlotUploadPhase.completed
                            ? null
                            : (upload.errorMessage ?? asset.displayFeedback),
                        primaryLabel: !canUpload
                            ? null
                            : upload.isBusy
                                ? 'Cancel'
                                : (asset.needsReupload
                                    ? 'Upload Replacement'
                                    : 'Upload Alternate File'),
                        onPrimary: !canUpload
                            ? null
                            : upload.isBusy
                                ? () => ref
                                    .read(mediaUploadViewModelProvider.notifier)
                                    .cancelUpload(
                                      AssetSlotType.identityDocument,
                                    )
                                : () => _showUploadSourceSheet(asset),
                        secondaryLabel:
                            asset.isReadyForSubmission ? 'Secure View' : null,
                        onSecondary: asset.isReadyForSubmission
                            ? () => _viewInMemoryPreview(asset.id)
                            : null,
                      ),
                    ),
                  if ((asset == null || asset.state == 'NOT_UPLOADED') &&
                      canUpload &&
                      !idProfile.exists) ...[
                    const SizedBox(height: MkSpacing.sm),
                    MkStaggeredEntrance(
                      index: 2,
                      child: _PastelDocumentActionCard(
                        icon: Icons.upload_file_outlined,
                        title: 'Or Upload Directly for This Edition Only',
                        subtitle: rules != null &&
                                rules.requiredDocumentTypes.isNotEmpty
                            ? 'Accepted: ${rules.requiredDocumentTypes.join(', ')} (PDF, JPEG, or PNG)'
                            : 'Accepted: Aadhaar, Passport, Voter ID, Driving License',
                        statusLabel: _statusLabel(asset, upload),
                        statusTone: _statusTone(asset, upload),
                        uploadProgress: upload.isBusy ? upload.progress : null,
                        feedbackMessage: upload.errorMessage,
                        primaryLabel:
                            upload.isBusy ? 'Cancel' : 'Select PDF or Image',
                        onPrimary: upload.isBusy
                            ? () => ref
                                .read(mediaUploadViewModelProvider.notifier)
                                .cancelUpload(AssetSlotType.identityDocument)
                            : () => _showUploadSourceSheet(asset),
                      ),
                    ),
                  ],
                  const SizedBox(height: MkSpacing.lg),
                  MkPrimaryButton(
                    label: 'Review & Submit Application',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => context.go(RoutePaths.journey),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileIdentityIntegrationCard(
    BuildContext context, {
    required ApplicationDashboardData appData,
    required ApplicationModel app,
    required GovernmentIdProfile idProfile,
    required ApplicationAssetModel? asset,
    required bool isSubmitting,
    required bool canModify,
  }) {
    final alreadyLinkedCurrentVersion = idProfile.exists &&
        idProfile.currentVersionId != null &&
        app.privateDetails?.identityProfileVersionId ==
            idProfile.currentVersionId &&
        asset?.state == 'AVAILABLE_FOR_REVIEW';

    // Case A: No KYC saved in Contestant Profile yet
    if (!idProfile.exists || idProfile.currentVersion == null) {
      return MkGlassSurface(
        variant: MkGlassVariant.pastelFrosted,
        enableBlur: true,
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('MY KYC', style: MkTypography.eyebrow)),
                KycStatusBadge(
                  status: idProfile.isIncomplete
                      ? CanonicalKycStatus.incomplete
                      : CanonicalKycStatus.notStarted,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              idProfile.isIncomplete
                  ? 'Your KYC details are incomplete'
                  : 'Complete your KYC',
              style: MkTypography.cardTitle,
            ),
            const SizedBox(height: 6),
            Text(
              'KYC (identity document verification): Save your Aadhaar, Passport, Voter ID, or Driving License once in My KYC so you can verify details and link it to this edition.',
              style: MkTypography.body.copyWith(fontSize: 13),
            ),
            const SizedBox(height: MkSpacing.md),
            MkPrimaryButton(
              label: idProfile.isIncomplete ? 'Update KYC' : 'Add KYC',
              icon: Icons.add_moderator_outlined,
              onPressed: canModify
                  ? () async {
                      final added = await context
                          .push<bool>(RoutePaths.governmentIdProfile);
                      if (added == true && mounted) {
                        await ref
                            .read(identityProfileViewModelProvider.notifier)
                            .load(silent: true);
                      }
                    }
                  : null,
            ),
          ],
        ),
      );
    }

    final current = idProfile.currentVersion!;
    final profileCanonical = parseCanonicalKycStatus(
      idProfile.effectiveKycStatus,
      exists: idProfile.exists,
      hasIncompleteDetails: idProfile.isIncomplete,
    );

    // Already linked to this exact Profile KYC version
    if (alreadyLinkedCurrentVersion) {
      return MkGlassSurface(
        variant: MkGlassVariant.pastelFrosted,
        enableBlur: true,
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'APPLICATION KYC LINKED (v${current.versionNumber})',
                    style: MkTypography.eyebrow,
                  ),
                ),
                KycStatusBadge(status: profileCanonical, compact: true),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${idProfile.documentLabel} • ${current.maskedIdNumber}',
              style: MkTypography.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              app.identityVerificationState == 'REUPLOAD_REQUESTED' ||
                      app.identityVerificationState == 'REJECTED'
                  ? 'Action Required — Update Your KYC to submit a clear replacement document version.'
                  : 'Exact KYC version v${current.versionNumber} is attached to this edition (${kycPresentationFor(profileCanonical).displayMessage}).',
              style: MkTypography.caption,
            ),
            if (canModify) ...[
              const SizedBox(height: MkSpacing.sm),
              MkSecondaryButton(
                label: 'Update Your KYC',
                icon: Icons.edit_outlined,
                onPressed: () async {
                  final updated =
                      await context.push<bool>(RoutePaths.governmentIdProfile);
                  if (updated == true && mounted) {
                    setState(() => _reuseConfirmed = false);
                    await ref
                        .read(identityProfileViewModelProvider.notifier)
                        .load(silent: true);
                  }
                },
              ),
            ],
          ],
        ),
      );
    }

    // Case C: Profile KYC requires action or was not approved -> must update first
    if (!idProfile.isUsableForApplication) {
      final meta = kycPresentationFor(profileCanonical);
      return MkGlassSurface(
        variant: MkGlassVariant.pastelFrosted,
        enableBlur: true,
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(20),
        borderColor: meta.foreground.withValues(alpha: 0.35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    meta.displayMessage.toUpperCase(),
                    style:
                        MkTypography.eyebrow.copyWith(color: meta.foreground),
                  ),
                ),
                KycStatusBadge(status: profileCanonical, compact: true),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${idProfile.documentLabel} • ${current.maskedIdNumber}',
              style: MkTypography.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              idProfile.reviewNotes ??
                  'Your stored KYC must be updated before it can be linked to this application.',
              style: MkTypography.caption.copyWith(color: meta.foreground),
            ),
            const SizedBox(height: MkSpacing.md),
            MkPrimaryButton(
              label: 'Update Your KYC',
              icon: Icons.refresh_rounded,
              onPressed: () async {
                final updated =
                    await context.push<bool>(RoutePaths.governmentIdProfile);
                if (updated == true && mounted) {
                  await ref
                      .read(identityProfileViewModelProvider.notifier)
                      .load(silent: true);
                }
              },
            ),
          ],
        ),
      );
    }

    // Case B & D: Profile KYC exists (Pending Review / Under Review / KYC Verified)
    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(20),
      borderColor: (idProfile.isVerified ? MkColors.success : MkColors.pearlLavender)
          .withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  idProfile.isVerified
                      ? 'KYC VERIFIED IN YOUR PROFILE'
                      : idProfile.isUnderReview
                          ? 'YOUR KYC IS CURRENTLY UNDER REVIEW'
                          : 'KYC FOUND IN YOUR PROFILE',
                  style: MkTypography.eyebrow,
                ),
              ),
              KycStatusBadge(status: profileCanonical, compact: true),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${idProfile.documentLabel} • ${current.maskedIdNumber} • Version v${current.versionNumber}',
            style: MkTypography.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            idProfile.isVerified
                ? 'KYC Verified by organizer. Confirm below to reuse this exact verified KYC version for this edition.'
                : 'Your KYC is saved (${kycPresentationFor(profileCanonical).displayMessage}). Confirm below to attach it to this edition while your application continues.',
            style: MkTypography.caption,
          ),
          const SizedBox(height: MkSpacing.sm),
          MkSecondaryButton(
            label: 'Preview KYC Document',
            icon: Icons.visibility_outlined,
            onPressed: () async {
              final bytes = await ref
                  .read(identityProfileViewModelProvider.notifier)
                  .loadPreviewBytes(versionId: current.id, side: 'FRONT');
              if (!context.mounted) return;
              if (bytes == null) {
                MkDialogs.showSnackBar(
                  context,
                  'Could not load encrypted KYC document preview.',
                  isError: true,
                );
                return;
              }
              await _showMemoryPreviewDialog(
                context,
                title:
                    'My KYC (${idProfile.documentLabel} • v${current.versionNumber})',
                bytes: bytes,
              );
            },
          ),
          if (canModify) ...[
            const SizedBox(height: MkSpacing.xs),
            MkPastelCheckTile(
              value: _reuseConfirmed,
              label:
                  'Confirm use of ${idProfile.documentLabel} (${current.maskedIdNumber}, v${current.versionNumber}) as KYC for this application.',
              onChanged: isSubmitting
                  ? null
                  : (v) => setState(() => _reuseConfirmed = v),
            ),
            const SizedBox(height: MkSpacing.sm),
            MkPrimaryButton(
              label: idProfile.isVerified
                  ? 'Use Verified KYC'
                  : 'Use This KYC for My Application',
              icon: Icons.verified_user_outlined,
              isLoading: isSubmitting,
              onPressed: _reuseConfirmed && !isSubmitting
                  ? () async {
                      final ok = await ref
                          .read(applicationViewModelProvider.notifier)
                          .attachIdentityEvidence(
                            eventId: appData.eventId,
                            applicationId: app.id,
                            identityVersionId: current.id,
                            confirmationAccepted: true,
                          );
                      if (!context.mounted) return;
                      if (ok) {
                        setState(() => _reuseConfirmed = false);
                        await MkDialogs.celebrate(
                          context,
                          title: idProfile.isVerified
                              ? 'Verified KYC Linked!'
                              : 'KYC Attached!',
                          badgeLabel: idProfile.isVerified
                              ? 'VERIFIED IDENTITY'
                              : 'IDENTITY LINKED',
                          message: idProfile.isVerified
                              ? 'Your organizer-verified ${idProfile.documentLabel} is now linked to this edition application.'
                              : 'Your ${idProfile.documentLabel} has been linked to this edition application.',
                          icon: idProfile.isVerified
                              ? Icons.verified_rounded
                              : Icons.verified_user_rounded,
                          accentColor: MkColors.success,
                          buttonLabel: 'Continue',
                        );
                      } else {
                        final st = ref.read(applicationViewModelProvider);
                        if (st is RecoverableErrorState<
                            ApplicationDashboardData>) {
                          MkDialogs.showSnackBar(
                            context,
                            st.error.message,
                            isError: true,
                          );
                        }
                      }
                    }
                  : null,
            ),
            if (kycCanUpdate(
              parseCanonicalKycStatus(
                idProfile.effectiveKycStatus,
                exists: idProfile.exists,
                hasIncompleteDetails: idProfile.isIncomplete,
              ),
            )) ...[
              const SizedBox(height: MkSpacing.xs),
              MkSecondaryButton(
                label: 'Update KYC in Profile Settings',
                icon: Icons.edit_outlined,
                onPressed: () async {
                  final updated =
                      await context.push<bool>(RoutePaths.governmentIdProfile);
                  if (updated == true && mounted) {
                    setState(() => _reuseConfirmed = false);
                    await ref
                        .read(identityProfileViewModelProvider.notifier)
                        .load(silent: true);
                  }
                },
              ),
            ],
          ],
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
    if (asset == null || asset.state == 'NOT_UPLOADED') {
      return MkBadgeTone.neutral;
    }
    if (asset.needsReupload) return MkBadgeTone.warning;
    if (asset.state == 'AVAILABLE_FOR_REVIEW') return MkBadgeTone.success;
    return MkBadgeTone.plum;
  }
}

class _PastelDocumentActionCard extends StatelessWidget {
  const _PastelDocumentActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    required this.statusTone,
    this.uploadProgress,
    this.feedbackMessage,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String statusLabel;
  final MkBadgeTone statusTone;
  final double? uploadProgress;
  final String? feedbackMessage;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: MkColors.pearlLavender.withValues(alpha: 0.45),
                  borderRadius: MkRadii.lgAll,
                ),
                child: Icon(icon, color: MkColors.softViolet, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: MkTypography.cardTitle),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: MkTypography.caption.copyWith(
                        color: MkColors.secondaryInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              MkStatusBadge(label: statusLabel, tone: statusTone, compact: true),
            ],
          ),
          if (uploadProgress != null) ...[
            const SizedBox(height: 12),
            MkProgressBar(value: uploadProgress!, height: 6),
          ],
          if (feedbackMessage != null && feedbackMessage!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              feedbackMessage!,
              style: MkTypography.caption.copyWith(color: MkColors.warning),
            ),
          ],
          if (primaryLabel != null || secondaryLabel != null) ...[
            const SizedBox(height: MkSpacing.md),
            Row(
              children: [
                if (primaryLabel != null)
                  Expanded(
                    child: MkPrimaryButton(
                      label: primaryLabel!,
                      onPressed: onPrimary,
                    ),
                  ),
                if (primaryLabel != null && secondaryLabel != null)
                  const SizedBox(width: 10),
                if (secondaryLabel != null)
                  Expanded(
                    child: MkSecondaryButton(
                      label: secondaryLabel!,
                      onPressed: onSecondary,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
