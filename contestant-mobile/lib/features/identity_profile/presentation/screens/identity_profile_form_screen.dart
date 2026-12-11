import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_progress_bar.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/state/async_state.dart';
import '../../../application/data/models/application_models.dart';
import '../../../portfolio/data/repositories/media_repository.dart';
import '../../data/models/identity_profile_models.dart';
import '../view_models/identity_profile_view_model.dart';
import '../widgets/kyc_components.dart';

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
    // Clear sensitive in-memory document references on screen disposal.
    _idNumberCtrl.clear();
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
              toolbarColor: MkColors.deepPlum,
              toolbarWidgetColor: MkColors.ivory,
              initAspectRatio: CropAspectRatioPreset.ratio16x9,
              lockAspectRatio: false,
            ),
            IOSUiSettings(title: 'Align KYC Document'),
          ],
        );
        if (cropped != null) {
          croppedPath = cropped.path;
          effectivePath = cropped.path;
        }
      } catch (_) {
        // Fallback smoothly when running in widget tests or platforms without native cropper.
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
              Navigator.of(context).pop();
              _pickImage(ImageSource.camera, isBack: isBack);
            },
          ),
          const SizedBox(height: MkSpacing.sm),
          MkSecondaryButton(
            label: 'Choose Image from Gallery',
            icon: Icons.photo_library_outlined,
            onPressed: () {
              Navigator.of(context).pop();
              _pickImage(ImageSource.gallery, isBack: isBack);
            },
          ),
          const SizedBox(height: MkSpacing.sm),
          MkSecondaryButton(
            label: 'Browse PDF / Document',
            icon: Icons.picture_as_pdf_outlined,
            onPressed: () {
              Navigator.of(context).pop();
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
    final isPdf = bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('KYC Document ($side)'),
        content: isPdf
            ? Text(
                'PDF verified (${(bytes.length / 1024).round()} KB). Held temporarily in memory only.',
                style: MkTypography.body,
              )
            : ClipRRect(
                borderRadius: MkRadii.mdAll,
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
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
      _idNumberCtrl.clear();
      setState(() {
        _frontBytes = null;
        _backBytes = null;
      });
      MkDialogs.showSnackBar(
        context,
        'KYC Submitted — Pending Review.',
      );
      context.pop(true);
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

    return Scaffold(
      appBar: MkAppBar(
        title: profile.exists ? 'Update Your KYC' : 'Complete Your KYC',
        subtitle: 'KYC (identity document verification)',
      ),
      body: Form(
        key: _formKey,
        child: MkPageScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MkStaggeredEntrance(
                index: 0,
                child: KycChecklist(
                  steps: checklistSteps,
                  completedSteps: completedChecklistCount,
                  totalSteps: reqSteps.length,
                  verificationStatus: canonicalStatus,
                  onStepTap: _jumpToChecklistStep,
                ),
              ),
              const SizedBox(height: MkSpacing.md),
              if (profile.exists && profile.currentVersion != null) ...[
                MkCard(
                  backgroundColor:
                      kycPresentationFor(canonicalStatus).background,
                  borderColor: kycPresentationFor(canonicalStatus).border,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'MY KYC • VERSION v${profile.currentVersion!.versionNumber}',
                              style: MkTypography.eyebrow,
                            ),
                          ),
                          KycStatusBadge(
                            status: canonicalStatus,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${profile.documentLabel} • ${profile.maskedIdNumber ?? ''}',
                        style: MkTypography.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile.isVerified
                            ? 'KYC Verified. Submitting a replacement creates a new Pending Review version without modifying submitted applications.'
                            : kycPresentationFor(canonicalStatus)
                                .displayMessage,
                        style: MkTypography.caption,
                      ),
                      const SizedBox(height: MkSpacing.sm),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          MkSecondaryButton(
                            label: 'Preview Stored Front',
                            icon: Icons.visibility_outlined,
                            expanded: false,
                            onPressed: () => _previewCurrentStoredVersion(
                              profile.currentVersion!.id,
                              side: 'FRONT',
                            ),
                          ),
                          if (profile.currentVersion!.hasBackSide)
                            MkSecondaryButton(
                              label: 'Preview Back',
                              icon: Icons.flip_to_back_outlined,
                              expanded: false,
                              onPressed: () => _previewCurrentStoredVersion(
                                profile.currentVersion!.id,
                                side: 'BACK',
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: MkSpacing.md),
              ],
              MkCard(
                key: _detailsSectionKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('KYC DETAILS', style: MkTypography.eyebrow),
                    const SizedBox(height: MkSpacing.md),
                    MkDropdownField<String>(
                      label: 'KYC Document Type',
                      value: specs.any((s) => s.code == _documentType)
                          ? _documentType
                          : specs.first.code,
                      prefixIcon: Icons.badge_outlined,
                      items: specs
                          .map(
                            (s) => DropdownMenuItem<String>(
                              value: s.code,
                              child: Text(s.label),
                            ),
                          )
                          .toList(),
                      onChanged: isSubmitting
                          ? null
                          : (v) {
                              if (v != null) setState(() => _documentType = v);
                            },
                    ),
                    const SizedBox(height: MkSpacing.md),
                    MkTextField(
                      label: 'KYC Document Number',
                      controller: _idNumberCtrl,
                      hintText: profile.maskedIdNumber != null
                          ? 'Re-enter full number (${profile.maskedIdNumber})'
                          : activeSpec.helperText,
                      helperText:
                          '${activeSpec.helperText}. Stored encrypted; only last 4 characters display on profile.',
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
                  ],
                ),
              ),
              const SizedBox(height: MkSpacing.md),
              MkCard(
                key: _uploadSectionKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('KYC DOCUMENTS', style: MkTypography.eyebrow),
                    const SizedBox(height: 4),
                    Text(
                      'Upload sharp, glare-free copies. Originals are encrypted with RSA-OAEP + AES-256-GCM.',
                      style: MkTypography.caption,
                    ),
                    const SizedBox(height: MkSpacing.md),
                    _SideUploadTile(
                      title: 'Front Side *',
                      subtitle: _frontFileName ??
                          (_frontBytes != null
                              ? '${(_frontBytes!.length / 1024).round()} KB ready'
                              : 'Required: JPEG, PNG, or PDF'),
                      bytes: _frontBytes,
                      mime: _frontMime,
                      onPick: isSubmitting
                          ? null
                          : () => _openSourceSheet(isBack: false),
                      onClear: isSubmitting || _frontBytes == null
                          ? null
                          : () => setState(() {
                                _frontBytes = null;
                                _frontMime = null;
                                _frontFileName = null;
                              }),
                    ),
                    if (activeSpec.supportsBackSide) ...[
                      const SizedBox(height: MkSpacing.sm),
                      _SideUploadTile(
                        title: activeSpec.backSideRecommended
                            ? 'Back Side (Recommended)'
                            : 'Back Side (Optional)',
                        subtitle: _backFileName ??
                            (_backBytes != null
                                ? '${(_backBytes!.length / 1024).round()} KB ready'
                                : 'Address / reverse page if shown on your card'),
                        bytes: _backBytes,
                        mime: _backMime,
                        onPick: isSubmitting
                            ? null
                            : () => _openSourceSheet(isBack: true),
                        onClear: isSubmitting || _backBytes == null
                            ? null
                            : () => setState(() {
                                  _backBytes = null;
                                  _backMime = null;
                                  _backFileName = null;
                                }),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: MkSpacing.md),
              MkCard(
                key: _consentSectionKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KYC PRIVACY NOTICE & CONSENT',
                      style: MkTypography.eyebrow,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Miss Karnataka collects your KYC document number and image solely for KYC (identity document verification) reviewed manually by authorized pageant officers under the DPDP Privacy Policy. This is not an automated UIDAI or government API check. Only masked digits display routinely, and decrypted previews are audit logged.',
                      style: MkTypography.caption,
                    ),
                    const SizedBox(height: MkSpacing.sm),
                    Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: MkColors.primaryPlum,
                        value: _consentGranted,
                        title: Text(
                          'I confirm these KYC details are genuine and consent to their encrypted storage for organizer verification.',
                          style: MkTypography.body.copyWith(fontSize: 13),
                        ),
                        onChanged: isSubmitting
                            ? null
                            : (v) =>
                                setState(() => _consentGranted = v == true),
                      ),
                    ),
                  ],
                ),
              ),
              if (isSubmitting) ...[
                const SizedBox(height: MkSpacing.md),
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
              ],
              const SizedBox(height: MkSpacing.lg),
              MkPrimaryButton(
                label: profile.exists ? 'Submit New KYC Version' : 'Submit KYC',
                icon: Icons.verified_user_outlined,
                isLoading: isSubmitting,
                onPressed: () => _handleSubmit(profile),
              ),
              if (profile.timeline.isNotEmpty) ...[
                const SizedBox(height: MkSpacing.lg),
                const MkSectionHeader(
                  eyebrow: 'TIMELINE',
                  title: 'KYC History',
                ),
                const SizedBox(height: MkSpacing.xs),
                MkCard(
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
                MkCard(
                  child: Column(
                    children: profile.versions
                        .map(
                          (v) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'v${v.versionNumber} • ${v.documentType} • ${v.maskedIdNumber}',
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
    this.onClear,
  });

  final String title;
  final String subtitle;
  final Uint8List? bytes;
  final String? mime;
  final VoidCallback? onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final isPdf = mime == 'application/pdf';
    return Container(
      padding: const EdgeInsets.all(MkSpacing.sm),
      decoration: BoxDecoration(
        color: MkColors.softSurface,
        borderRadius: MkRadii.mdAll,
        border: Border.all(color: MkColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: MkRadii.smAll,
            child: Container(
              width: 60,
              height: 48,
              color: MkColors.softPlum,
              child: bytes != null
                  ? isPdf
                      ? const Icon(
                          Icons.picture_as_pdf_outlined,
                          color: MkColors.primaryPlum,
                        )
                      : Image.memory(bytes!, fit: BoxFit.cover)
                  : const Icon(
                      Icons.badge_outlined,
                      color: MkColors.secondaryInk,
                    ),
            ),
          ),
          const SizedBox(width: MkSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: MkTypography.label),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: MkTypography.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (onClear != null)
            IconButton(
              onPressed: onClear,
              icon: const Icon(Icons.close, size: 18),
              tooltip: 'Remove',
            ),
          TextButton(
            onPressed: onPick,
            child: Text(bytes == null ? 'Select' : 'Change'),
          ),
        ],
      ),
    );
  }
}
