import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/animations/mk_page_transitions.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_progress_bar.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/state/async_state.dart';
import '../../../application/data/models/application_models.dart';
import '../../../portfolio/data/repositories/media_repository.dart';
import '../../data/models/identity_profile_models.dart';
import '../view_models/identity_profile_view_model.dart';
import '../widgets/kyc_components.dart';
import 'kyc_flow_screens.dart';

class IdentityProfileFormScreen extends ConsumerStatefulWidget {
  const IdentityProfileFormScreen({super.key});

  @override
  ConsumerState<IdentityProfileFormScreen> createState() =>
      _IdentityProfileFormScreenState();
}

class _IdentityProfileFormScreenState
    extends ConsumerState<IdentityProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _detailsSectionKey = GlobalKey();
  final _uploadSectionKey = GlobalKey();
  final _consentSectionKey = GlobalKey();
  final _idNumberCtrl = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  void _jumpToChecklistStep(String stepKey) {
    final targetContext = switch (stepKey) {
      'document_type' || 'id_number' => _detailsSectionKey.currentContext,
      'front_image' || 'back_image' => _uploadSectionKey.currentContext,
      'consent' || 'submit' => _consentSectionKey.currentContext,
      _ => _detailsSectionKey.currentContext,
    };
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String _documentType = 'AADHAAR';
  bool _hydratedType = false;
  bool _consentGranted = false;

  Uint8List? _frontBytes;
  String? _frontMime;
  String? _frontFileName;

  Uint8List? _backBytes;
  String? _backMime;
  String? _backFileName;

  @override
  void initState() {
    super.initState();
    _idNumberCtrl.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(identityProfileViewModelProvider.notifier).load(silent: true);
    });
  }

  @override
  void dispose() {
    // Dispose sensitive controller and clear in-memory document buffers.
    _idNumberCtrl.dispose();
    _frontBytes = null;
    _backBytes = null;
    super.dispose();
  }

  Future<void> _pickFile({required bool isBack}) async {
    try {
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
      } else if (bytes == null && file.readStream != null) {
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
            'Unable to read the selected file.',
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
            'Unsupported format. Select a JPEG, PNG, or PDF file.',
            isError: true,
          );
        }
        return;
      }

      _assignSelectedBytes(
        isBack: isBack,
        bytes: bytes,
        mime: mime,
        name: file.name,
      );
    } catch (err) {
      if (mounted) {
        MkDialogs.showSnackBar(
          context,
          'File selection failed: $err',
          isError: true,
        );
      }
    }
  }

  Future<void> _pickImage(ImageSource source, {required bool isBack}) async {
    String? tempPickedPath;
    String? croppedPath;
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 92,
      );
      if (picked == null) return;
      tempPickedPath = picked.path;

      String effectivePath = picked.path;
      try {
        final cropped = await ImageCropper().cropImage(
          sourcePath: picked.path,
          compressFormat: ImageCompressFormat.jpg,
          compressQuality: 92,
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Align KYC Document',
              toolbarColor: MkColors.primaryInk,
              toolbarWidgetColor: MkColors.pureWhite,
              initAspectRatio: CropAspectRatioPreset.ratio16x9,
              lockAspectRatio: false,
            ),
            IOSUiSettings(title: 'Align KYC Document'),
          ],
        );
        if (cropped == null) {
          // User tapped Cancel inside the image cropper UI; abort selection.
          return;
        }
        croppedPath = cropped.path;
        effectivePath = cropped.path;
      } on MissingPluginException {
        // Fallback smoothly when running in widget tests or platforms without native cropper.
      } on UnimplementedError {
        // Fallback smoothly on unsupported platforms.
      }

      final bytes = await File(effectivePath).readAsBytes();
      final mime = MediaValidationRules.detectSupportedMimeType(
            bytes,
            fileName: picked.name,
          ) ??
          'image/jpeg';

      _assignSelectedBytes(
        isBack: isBack,
        bytes: bytes,
        mime: mime,
        name: picked.name,
      );
    } catch (err) {
      if (mounted) {
        MkDialogs.showSnackBar(
          context,
          'Could not load photo: $err',
          isError: true,
        );
      }
    } finally {
      if (croppedPath != null) {
        await File(croppedPath).delete().catchError((_) => File(croppedPath!));
      }
      if (tempPickedPath != null) {
        await File(tempPickedPath)
            .delete()
            .catchError((_) => File(tempPickedPath!));
      }
    }
  }

  void _assignSelectedBytes({
    required bool isBack,
    required Uint8List bytes,
    required String mime,
    required String name,
  }) {
    final err = MediaValidationRules.validateBeforeUpload(
      slot: AssetSlotType.identityDocument,
      byteLength: bytes.length,
      mimeType: mime,
    );
    if (err != null) {
      if (mounted) {
        MkDialogs.showSnackBar(context, err, isError: true);
      }
      return;
    }
    setState(() {
      if (isBack) {
        _backBytes = bytes;
        _backMime = mime;
        _backFileName = name;
      } else {
        _frontBytes = bytes;
        _frontMime = mime;
        _frontFileName = name;
      }
    });
  }

  void _openSourceSheet({required bool isBack}) {
    MkDialogs.showSheet<void>(
      context,
      eyebrow: isBack ? 'BACK SIDE' : 'FRONT SIDE',
      title: isBack ? 'Upload Back Side' : 'Upload Front Side',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Select a clear, glare-free JPEG, PNG, or PDF copy (max 10 MB). Temporary files are deleted automatically after upload.',
            style: MkTypography.body,
          ),
          const SizedBox(height: MkSpacing.md),
          MkPrimaryButton(
            label: 'Capture Photo with Camera',
            icon: Icons.camera_alt_outlined,
            onPressed: () {
              MkDialogs.dismissSheet(context);
              _pickImage(ImageSource.camera, isBack: isBack);
            },
          ),
          const SizedBox(height: MkSpacing.sm),
          MkSecondaryButton(
            label: 'Choose Image from Gallery',
            icon: Icons.photo_library_outlined,
            onPressed: () {
              MkDialogs.dismissSheet(context);
              _pickImage(ImageSource.gallery, isBack: isBack);
            },
          ),
          const SizedBox(height: MkSpacing.sm),
          MkSecondaryButton(
            label: 'Browse PDF / Document',
            icon: Icons.picture_as_pdf_outlined,
            onPressed: () {
              MkDialogs.dismissSheet(context);
              _pickFile(isBack: isBack);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _previewCurrentStoredVersion(
    String versionId, {
    String side = 'FRONT',
  }) async {
    final bytes = await ref
        .read(identityProfileViewModelProvider.notifier)
        .loadPreviewBytes(versionId: versionId, side: side);
    if (!mounted) return;
    if (bytes == null) {
      MkDialogs.showSnackBar(
        context,
        'Unable to stream decrypted document preview.',
        isError: true,
      );
      return;
    }

    await Navigator.of(context).push<void>(
      MkPastelPageRoute<void>(
        page: KycImageViewerScreen(
          title: side == 'FRONT' ? 'Front Side' : 'Back Side',
          bytes: bytes,
        ),
      ),
    );
  }

  Future<void> _handleSubmit(GovernmentIdProfile profile) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_frontBytes == null || _frontMime == null) {
      MkDialogs.showSnackBar(
        context,
        'Please attach your front KYC image or PDF.',
        isError: true,
      );
      return;
    }
    if (!_consentGranted) {
      MkDialogs.showSnackBar(
        context,
        'Please confirm identity processing consent before submitting KYC.',
        isError: true,
      );
      return;
    }

    if (profile.isVerified) {
      final confirmed = await MkDialogs.confirm(
        context,
        title: 'Replace Verified KYC?',
        message:
            'Your existing KYC (v${profile.currentVersion?.versionNumber ?? 1}) is already verified. Submitting a new version resets your KYC profile status to Pending Review without altering historical applications.',
        confirmLabel: 'Create New KYC Version',
      );
      if (!confirmed || !mounted) return;
    }

    final notifier = ref.read(identityProfileViewModelProvider.notifier);
    final ok = await notifier.saveNewIdentityVersion(
      documentType: _documentType,
      idNumber: _idNumberCtrl.text.trim(),
      frontBytes: _frontBytes!,
      frontMimeType: _frontMime!,
      backBytes: _backBytes,
      backMimeType: _backMime,
      consentGranted: _consentGranted,
      expectedCurrentVersionId: profile.currentVersionId,
    );

    if (!mounted) return;
    if (ok) {
      final latestProfile = ref.read(identityProfileViewModelProvider).dataOrNull;
      final docLabel = latestProfile?.documentLabel.isNotEmpty == true
          ? latestProfile!.documentLabel
          : _documentType;
      final versionNum = latestProfile?.currentVersion?.versionNumber;
      _idNumberCtrl.clear();
      setState(() {
        _frontBytes = null;
        _backBytes = null;
      });
      await MkDialogs.celebrate(
        context,
        title: 'KYC Submitted!',
        badgeLabel:
            versionNum != null ? '$docLabel · v$versionNum' : 'ENCRYPTED VAULT',
        message:
            'Your $docLabel has been encrypted and queued for verification by authorized Miss Karnataka organizers.',
        icon: Icons.verified_user_rounded,
        accentColor: MkColors.success,
        buttonLabel: 'View Status',
      );
      if (!mounted) return;
      await openKycStatusRoute(context, replace: true);
    } else {
      final state = ref.read(identityProfileViewModelProvider);
      if (state is RecoverableErrorState<GovernmentIdProfile>) {
        MkDialogs.showSnackBar(context, state.error.message, isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final idState = ref.watch(identityProfileViewModelProvider);
    final profile = idState.dataOrNull ?? GovernmentIdProfile.empty();
    final vm = ref.read(identityProfileViewModelProvider.notifier);

    if (!_hydratedType && profile.documentType != null) {
      _documentType = profile.documentType!;
      _hydratedType = true;
    }

    final specs = profile.supportedDocumentTypes;
    final activeSpec = specs.firstWhere(
      (s) => s.code == _documentType,
      orElse: () => specs.first,
    );
    final isSubmitting = idState.isSubmitting;

    final canonicalStatus = parseCanonicalKycStatus(
      profile.effectiveKycStatus,
      exists: profile.exists,
      hasIncompleteDetails: profile.isIncomplete,
    );

    final idValidNow = IdentityNumberValidator.validate(
          _documentType,
          _idNumberCtrl.text,
        ) ==
        null;
    final checklistSteps = <KycChecklistStepData>[
      KycChecklistStepData(
        key: 'document_type',
        label: 'Select KYC document type',
        completed: _documentType.isNotEmpty,
        required: true,
      ),
      KycChecklistStepData(
        key: 'id_number',
        label: 'Enter valid document number',
        completed: idValidNow || (profile.exists && _idNumberCtrl.text.isEmpty),
        required: true,
      ),
      KycChecklistStepData(
        key: 'front_image',
        label: 'Upload front-side KYC document',
        completed:
            _frontBytes != null || (profile.exists && _frontBytes == null),
        required: true,
      ),
      if (activeSpec.supportsBackSide)
        KycChecklistStepData(
          key: 'back_image',
          label: activeSpec.backSideRecommended
              ? 'Upload back-side KYC document (recommended)'
              : 'Upload back-side KYC document (optional)',
          completed: _backBytes != null ||
              (profile.currentVersion?.hasBackSide == true &&
                  _frontBytes == null),
          required: false,
        ),
      KycChecklistStepData(
        key: 'consent',
        label: 'Confirm KYC privacy notice & consent',
        completed: _consentGranted ||
            (profile.exists && profile.consentGrantedAt != null),
        required: true,
      ),
      KycChecklistStepData(
        key: 'submit',
        label: 'Submit KYC for organizer review',
        completed:
            profile.exists && _frontBytes == null && _idNumberCtrl.text.isEmpty,
        required: true,
      ),
    ];
    final reqSteps = checklistSteps.where((s) => s.required).toList();
    final completedChecklistCount = reqSteps.where((s) => s.completed).length;
    final isLockedForEdit = profile.exists && !kycCanUpdate(canonicalStatus);

    if (isLockedForEdit) {
      final lockPresentation = kycPresentationFor(canonicalStatus);
      return MkScaffold(
        safeTop: false,
        appBar: MkAppBar(
          title: 'KYC Verification',
          subtitle: lockPresentation.label,
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: MkGlassSurface(
                variant: MkGlassVariant.pastelFrosted,
                enableBlur: true,
                borderRadius: BorderRadius.circular(28),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: lockPresentation.background,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        lockPresentation.icon,
                        color: lockPresentation.foreground,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      lockPresentation.displayMessage,
                      textAlign: TextAlign.center,
                      style: MkTypography.serifDisplayFont(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: MkColors.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      canonicalStatus == CanonicalKycStatus.verified
                          ? 'Your identity verification is complete and locked against accidental edits.'
                          : 'Your submitted KYC is locked while organizers complete verification.',
                      textAlign: TextAlign.center,
                      style: MkTypography.body.copyWith(
                        color: MkColors.secondaryInk,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 22),
                    MkPrimaryButton(
                      label: 'View Verification Status',
                      icon: Icons.verified_user_outlined,
                      onPressed: () => openKycStatusRoute(context),
                    ),
                    const SizedBox(height: 10),
                    MkSecondaryButton(
                      label: 'Back to Home',
                      icon: Icons.home_outlined,
                      onPressed: () {
                        final router = GoRouter.maybeOf(context);
                        if (router != null) {
                          router.go(RoutePaths.home);
                        } else {
                          Navigator.of(context).maybePop();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return MkScaffold(
      safeTop: false,
      appBar: MkAppBar(
        title: 'KYC Verification',
        subtitle: profile.exists ? 'Update Identity' : 'Bank-Grade Verification',
        actions: profile.exists
            ? [
                MkCircleIconButton(
                  icon: Icons.verified_user_outlined,
                  tooltip: 'Verification Status',
                  onTap: () => openKycStatusRoute(context),
                ),
              ]
            : null,
      ),
      bottomBar: MkFrostedBottomBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSubmitting) ...[
              MkStepProgressBar(
                currentStep: 1,
                totalSteps: 1,
                stepTitle:
                    vm.uploadStepMessage ?? 'Encrypting & submitting KYC...',
              ),
              const SizedBox(height: 8),
              MkProgressBar(
                value: vm.uploadProgress > 0 ? vm.uploadProgress : 0.3,
              ),
              const SizedBox(height: 10),
            ],
            MkPrimaryButton(
              label: profile.exists
                  ? 'Submit New KYC Version'
                  : 'Submit for Verification',
              icon: Icons.verified_user_outlined,
              isLoading: isSubmitting,
              onPressed: () => _handleSubmit(profile),
            ),
          ],
        ),
      ),
      body: Form(
        key: _formKey,
        child: MkPageScroll(
          bottomPadding: isSubmitting ? 176 : 118,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MkStaggeredEntrance(
                index: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Verify Your Identity',
                      style: MkTypography.serifDisplayFont(
                        fontSize: 32,
                        fontWeight: FontWeight.w600,
                        color: MkColors.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.lock_rounded,
                          color: MkColors.success,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Bank-grade encryption secures your data.',
                            style: MkTypography.caption.copyWith(
                              color: MkColors.success,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (profile.exists && profile.currentVersion != null) ...[
                const SizedBox(height: 20),
                MkGlassSurface(
                  variant: MkGlassVariant.pastelFrosted,
                  enableBlur: true,
                  borderRadius: BorderRadius.circular(24),
                  padding: const EdgeInsets.all(18),
                  borderColor: kycPresentationFor(canonicalStatus).border,
                  onTap: () => openKycStatusRoute(context),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CURRENT SUBMISSION · v${profile.currentVersion!.versionNumber}',
                              style: MkTypography.eyebrow,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${profile.documentLabel} · ${profile.maskedIdNumber ?? ''}',
                              style: MkTypography.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      KycStatusBadge(status: canonicalStatus, compact: true),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: MkColors.softViolet,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 26),
              Column(
                key: _detailsSectionKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Document',
                    style: MkTypography.label.copyWith(
                      color: MkColors.primaryInk.withValues(alpha: 0.65),
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: specs.map((spec) {
                      final selected = spec.code == _documentType;
                      return GestureDetector(
                        onTap: isSubmitting
                            ? null
                            : () => setState(() => _documentType = spec.code),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? MkColors.primaryInk
                                : MkColors.pureWhite,
                            borderRadius: MkRadii.pillAll,
                            border: Border.all(
                              color: selected
                                  ? MkColors.primaryInk
                                  : MkColors.border,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: MkColors.primaryInk
                                          .withValues(alpha: 0.2),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : MkShadows.pastelSoft,
                          ),
                          child: Text(
                            spec.label,
                            style: MkTypography.label.copyWith(
                              color: selected
                                  ? MkColors.pureWhite
                                  : MkColors.primaryInk.withValues(alpha: 0.72),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  MkGlassTextField(
                    label: 'Document Number',
                    controller: _idNumberCtrl,
                    hintText: profile.maskedIdNumber != null
                        ? 'Re-enter full number (${profile.maskedIdNumber})'
                        : activeSpec.helperText,
                    keyboardType: _documentType == 'AADHAAR'
                        ? TextInputType.number
                        : TextInputType.text,
                    enabled: !isSubmitting,
                    prefixIcon: Icons.pin_outlined,
                    validator: (v) => IdentityNumberValidator.validate(
                      _documentType,
                      v ?? '',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${activeSpec.helperText}. Stored encrypted; only last 4 digits display routinely.',
                    style: MkTypography.caption.copyWith(
                      color: MkColors.secondaryInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Column(
                key: _uploadSectionKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload Images',
                    style: MkTypography.label.copyWith(
                      color: MkColors.primaryInk.withValues(alpha: 0.65),
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _SideUploadTile(
                          title: 'Front Side *',
                          subtitle: _frontFileName ??
                              (_frontBytes != null
                                  ? '${(_frontBytes!.length / 1024).round()} KB'
                                  : 'Tap to upload'),
                          bytes: _frontBytes,
                          mime: _frontMime,
                          onPick: isSubmitting
                              ? null
                              : () => _openSourceSheet(isBack: false),
                          onPreview: _frontBytes == null
                              ? null
                              : () => Navigator.of(context).push<void>(
                                    MkPastelPageRoute<void>(
                                      page: KycImageViewerScreen(
                                        title: 'Front Side',
                                        bytes: _frontBytes!,
                                      ),
                                    ),
                                  ),
                          onClear: isSubmitting || _frontBytes == null
                              ? null
                              : () => setState(() {
                                    _frontBytes = null;
                                    _frontMime = null;
                                    _frontFileName = null;
                                  }),
                        ),
                      ),
                      if (activeSpec.supportsBackSide) ...[
                        const SizedBox(width: 14),
                        Expanded(
                          child: _SideUploadTile(
                            title: activeSpec.backSideRecommended
                                ? 'Back Side'
                                : 'Back (Optional)',
                            subtitle: _backFileName ??
                                (_backBytes != null
                                    ? '${(_backBytes!.length / 1024).round()} KB'
                                    : 'Tap to upload'),
                            bytes: _backBytes,
                            mime: _backMime,
                            onPick: isSubmitting
                                ? null
                                : () => _openSourceSheet(isBack: true),
                            onPreview: _backBytes == null
                                ? null
                                : () => Navigator.of(context).push<void>(
                                      MkPastelPageRoute<void>(
                                        page: KycImageViewerScreen(
                                          title: 'Back Side',
                                          bytes: _backBytes!,
                                        ),
                                      ),
                                    ),
                            onClear: isSubmitting || _backBytes == null
                                ? null
                                : () => setState(() {
                                      _backBytes = null;
                                      _backMime = null;
                                      _backFileName = null;
                                    }),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Supports clear JPEG, PNG, or PDF copies encrypted with AES-256-GCM.',
                    style: MkTypography.caption,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              MkGlassSurface(
                key: _consentSectionKey,
                variant: MkGlassVariant.pastelFrosted,
                enableBlur: true,
                borderRadius: BorderRadius.circular(24),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KYC PRIVACY NOTICE & CONSENT',
                      style: MkTypography.eyebrow,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Miss Karnataka collects your KYC document number and image solely for manual organizer verification under the DPDP Privacy Policy.',
                      style: MkTypography.caption,
                    ),
                    const SizedBox(height: MkSpacing.sm),
                    MkPastelCheckTile(
                      value: _consentGranted,
                      label:
                          'I confirm these KYC details are genuine and consent to their encrypted storage for organizer verification.',
                      onChanged: isSubmitting
                          ? null
                          : (v) => setState(() => _consentGranted = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: MkSpacing.md),
              KycChecklist(
                steps: checklistSteps,
                completedSteps: completedChecklistCount,
                totalSteps: reqSteps.length,
                verificationStatus: canonicalStatus,
                onStepTap: _jumpToChecklistStep,
              ),
              if (profile.timeline.isNotEmpty) ...[
                const SizedBox(height: MkSpacing.lg),
                const MkSectionHeader(
                  eyebrow: 'TIMELINE',
                  title: 'KYC History',
                ),
                const SizedBox(height: MkSpacing.xs),
                MkGlassSurface(
                  variant: MkGlassVariant.pastelFrosted,
                  enableBlur: true,
                  borderRadius: BorderRadius.circular(24),
                  padding: const EdgeInsets.all(20),
                  child: KycStatusTimeline(
                    entries: profile.timeline,
                    formatTimestamp: (dt) =>
                        DateFormat('d MMM y, hh:mm a').format(dt.toLocal()),
                  ),
                ),
              ],
              if (profile.versions.isNotEmpty) ...[
                const SizedBox(height: MkSpacing.lg),
                const MkSectionHeader(
                  eyebrow: 'HISTORY',
                  title: 'KYC Document Versions',
                ),
                const SizedBox(height: MkSpacing.xs),
                MkGlassSurface(
                  variant: MkGlassVariant.pastelFrosted,
                  enableBlur: true,
                  borderRadius: BorderRadius.circular(24),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: profile.versions
                        .map(
                          (v) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: MkColors.mist,
                                    borderRadius: MkRadii.pillAll,
                                  ),
                                  child: Text(
                                    'v${v.versionNumber}',
                                    style: MkTypography.caption.copyWith(
                                      color: MkColors.softViolet,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${v.documentType} • ${v.maskedIdNumber}',
                                        style: MkTypography.bodyMedium
                                            .copyWith(fontSize: 13),
                                      ),
                                      Text(
                                        DateFormat('d MMM y, hh:mm a')
                                            .format(v.createdAt.toLocal()),
                                        style: MkTypography.caption,
                                      ),
                                    ],
                                  ),
                                ),
                                KycStatusBadge(
                                  status: parseCanonicalKycStatus(
                                    v.verificationState,
                                    exists: true,
                                  ),
                                  compact: true,
                                ),
                                IconButton(
                                  tooltip: 'Preview version v${v.versionNumber}',
                                  onPressed: () =>
                                      _previewCurrentStoredVersion(v.id),
                                  icon: const Icon(
                                    Icons.visibility_outlined,
                                    size: 19,
                                    color: MkColors.softViolet,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SideUploadTile extends StatelessWidget {
  const _SideUploadTile({
    required this.title,
    required this.subtitle,
    required this.bytes,
    required this.mime,
    this.onPick,
    this.onPreview,
    this.onClear,
  });

  final String title;
  final String subtitle;
  final Uint8List? bytes;
  final String? mime;
  final VoidCallback? onPick;
  final VoidCallback? onPreview;
  final VoidCallback? onClear;

  static const BorderRadius _organicSlotRadius = BorderRadius.only(
    topLeft: Radius.circular(20),
    topRight: Radius.circular(20),
    bottomLeft: Radius.circular(20),
    bottomRight: Radius.circular(6),
  );

  @override
  Widget build(BuildContext context) {
    final isPdf = mime == 'application/pdf';
    final hasFile = bytes != null;
    return GestureDetector(
      onTap: onPick,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        height: 132,
        decoration: BoxDecoration(
          color: hasFile
              ? MkColors.success.withValues(alpha: 0.10)
              : MkColors.pureWhite.withValues(alpha: 0.78),
          borderRadius: _organicSlotRadius,
          border: Border.all(
            color: hasFile
                ? MkColors.success.withValues(alpha: 0.45)
                : MkColors.softViolet.withValues(alpha: 0.35),
            width: 1.5,
          ),
          boxShadow: hasFile ? null : MkShadows.pastelSoft,
        ),
        child: Stack(
          children: [
            if (hasFile && !isPdf)
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: _organicSlotRadius,
                  child: Opacity(
                    opacity: 0.22,
                    child: Image.memory(bytes!, fit: BoxFit.cover),
                  ),
                ),
              ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      hasFile
                          ? Icons.check_circle_rounded
                          : Icons.add_photo_alternate_outlined,
                      color: hasFile ? MkColors.success : MkColors.softViolet,
                      size: 28,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MkTypography.bodyMedium.copyWith(
                        color: hasFile
                            ? MkColors.success
                            : MkColors.primaryInk,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MkTypography.caption.copyWith(
                        color: hasFile
                            ? MkColors.success
                            : MkColors.secondaryInk,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (onPreview != null)
              Positioned(
                left: 8,
                top: 8,
                child: GestureDetector(
                  onTap: onPreview,
                  child: Tooltip(
                    message: 'Inspect Full Screen',
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: MkColors.primaryInk.withValues(alpha: 0.78),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.zoom_in_rounded,
                        color: MkColors.pureWhite,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ),
            if (onClear != null)
              Positioned(
                right: 8,
                top: 8,
                child: GestureDetector(
                  onTap: onClear,
                  child: Tooltip(
                    message: 'Remove',
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: MkColors.pureWhite.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: MkColors.liveCoral,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
