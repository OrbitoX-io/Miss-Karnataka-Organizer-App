import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/animations/mk_page_transitions.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_media_preview.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/state/async_state.dart';
import '../../data/models/identity_profile_models.dart';
import '../view_models/identity_profile_view_model.dart';
import '../widgets/kyc_components.dart';

const BorderRadius _kycOrganicRadius = BorderRadius.only(
  topLeft: Radius.circular(20),
  topRight: Radius.circular(20),
  bottomLeft: Radius.circular(20),
  bottomRight: Radius.circular(6),
);

/// Helper opening [KycStatusScreen] via GoRouter sheet route when available,
/// falling back to imperative [MkPastelSheetRoute] in standalone test harnesses.
Future<void> openKycStatusRoute(
  BuildContext context, {
  bool replace = false,
}) async {
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    if (replace) {
      router.pushReplacement(RoutePaths.kycStatus);
    } else {
      await router.push<void>(RoutePaths.kycStatus);
    }
    return;
  }
  final route = MkPastelSheetRoute<bool>(page: const KycStatusScreen());
  if (replace) {
    await Navigator.of(context, rootNavigator: true).pushReplacement(route);
  } else {
    await Navigator.of(context, rootNavigator: true).push(route);
  }
}

/// Step 2 of KYC Flow: Contextual KYC Status screen with glowing semantic emblem
/// and one-tap navigation to [KycViewScreen].
class KycStatusScreen extends ConsumerStatefulWidget {
  const KycStatusScreen({super.key});

  @override
  ConsumerState<KycStatusScreen> createState() => _KycStatusScreenState();
}

class _KycStatusScreenState extends ConsumerState<KycStatusScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(identityProfileViewModelProvider.notifier).load(silent: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ViewState<GovernmentIdProfile>>(
      identityProfileViewModelProvider,
      (prev, next) {
        final prevProfile = prev?.dataOrNull;
        final nextProfile = next.dataOrNull;
        if (prevProfile == null || nextProfile == null) return;
        final prevCanonical = parseCanonicalKycStatus(
          prevProfile.effectiveKycStatus,
          exists: prevProfile.exists,
          hasIncompleteDetails: prevProfile.isIncomplete,
        );
        final nextCanonical = parseCanonicalKycStatus(
          nextProfile.effectiveKycStatus,
          exists: nextProfile.exists,
          hasIncompleteDetails: nextProfile.isIncomplete,
        );
        if (prevCanonical != CanonicalKycStatus.verified &&
            nextCanonical == CanonicalKycStatus.verified &&
            mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            MkDialogs.celebrate(
              context,
              title: 'KYC Complete!',
              badgeLabel: '${nextProfile.documentLabel} · VERIFIED',
              message:
                  'Your ${nextProfile.documentLabel} has been verified by Miss Karnataka organizers.',
              icon: Icons.verified_rounded,
              accentColor: MkColors.success,
              buttonLabel: 'Wonderful!',
            );
          });
        }
      },
    );

    final profile =
        ref.watch(identityProfileViewModelProvider).dataOrNull ??
            GovernmentIdProfile.empty();
    final canonical = parseCanonicalKycStatus(
      profile.effectiveKycStatus,
      exists: profile.exists,
      hasIncompleteDetails: profile.isIncomplete,
    );

    final (headline, description, emblemIcon, accentColor) = switch (canonical) {
      CanonicalKycStatus.verified => (
          'Verification Complete',
          'Your ${profile.documentLabel} has been verified by Miss Karnataka organizers. You can proceed smoothly with your application.',
          Icons.verified_rounded,
          MkColors.success,
        ),
      CanonicalKycStatus.pendingReview => (
          'Verification Submitted',
          'Your ${profile.documentLabel} is encrypted and queued for manual review by authorized pageant officers.',
          Icons.schedule_rounded,
          MkColors.warning,
        ),
      CanonicalKycStatus.underReview => (
          'Under Review',
          'An authorized Miss Karnataka organizer is actively reviewing your ${profile.documentLabel}.',
          Icons.sync_rounded,
          MkColors.softViolet,
        ),
      CanonicalKycStatus.actionRequired => (
          'Action Required',
          'Please submit a clearer replacement copy of your ${profile.documentLabel} for verification.',
          Icons.error_outline_rounded,
          MkColors.liveCoral,
        ),
      CanonicalKycStatus.rejected => (
          'Not Approved',
          'Your previous ${profile.documentLabel} submission could not be verified. Please upload a valid document.',
          Icons.cancel_rounded,
          MkColors.error,
        ),
      CanonicalKycStatus.incomplete => (
          'Details Incomplete',
          'Some required KYC items are incomplete. Review and upload your document to continue.',
          Icons.warning_amber_rounded,
          MkColors.warning,
        ),
      CanonicalKycStatus.notStarted => (
          'Verify Your Identity',
          'Upload a government photo ID to secure and verify your contestant profile.',
          Icons.badge_outlined,
          MkColors.softViolet,
        ),
    };

    return MkScaffold(
      safeTop: false,
      appBar: const MkAppBar(
        title: 'Verification Status',
        subtitle: 'KYC IDENTITY',
      ),
      body: Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MkStaggeredEntrance(
                  index: 0,
                  child: GestureDetector(
                    onTap: canonical == CanonicalKycStatus.verified
                        ? () => MkDialogs.celebrate(
                              context,
                              title: 'KYC Complete!',
                              badgeLabel: '${profile.documentLabel} · VERIFIED',
                              message:
                                  'Your ${profile.documentLabel} has been verified by Miss Karnataka organizers.',
                              icon: Icons.verified_rounded,
                              accentColor: MkColors.success,
                              buttonLabel: 'Wonderful!',
                            )
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.22),
                            blurRadius: 40,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                      child: Icon(emblemIcon, color: accentColor, size: 64),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                MkStaggeredEntrance(
                  index: 1,
                  child: Column(
                    children: [
                      Text(
                        headline,
                        textAlign: TextAlign.center,
                        style: MkTypography.serifDisplayFont(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: MkColors.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: MkTypography.body.copyWith(
                          color: MkColors.secondaryInk,
                          fontSize: 13.5,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
                if (profile.reviewNotes != null &&
                    profile.reviewNotes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: MkColors.warningPale,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: MkColors.champagne.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Text(
                      'Organizer note: ${profile.reviewNotes}',
                      textAlign: TextAlign.center,
                      style: MkTypography.caption.copyWith(
                        color: MkColors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 36),
                if (profile.exists && profile.currentVersion != null) ...[
                  MkStaggeredEntrance(
                    index: 2,
                    child: MkPressScale(
                      onTap: () {
                        final router = GoRouter.maybeOf(context);
                        if (router != null) {
                          router.push<void>(RoutePaths.kycView);
                        } else {
                          Navigator.of(context, rootNavigator: true).push<void>(
                            MkPastelSheetRoute<void>(
                              page: const KycViewScreen(),
                            ),
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: MkColors.pureWhite,
                          borderRadius: MkRadii.pillAll,
                          boxShadow: MkShadows.pastelSoft,
                          border: Border.all(color: MkColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.description_outlined,
                              color: MkColors.primaryInk,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'View Submitted Documents',
                              style: MkTypography.bodyMedium.copyWith(
                                color: MkColors.primaryInk,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: MkColors.softViolet,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (kycCanUpdate(canonical))
                  MkSecondaryButton(
                    label: profile.exists
                        ? 'Update KYC Document'
                        : 'Upload KYC Document',
                    icon: Icons.upload_file_outlined,
                    expanded: false,
                    onPressed: () {
                      final router = GoRouter.maybeOf(context);
                      if (router != null) {
                        if (router.canPop()) {
                          router.pop();
                        } else {
                          router.push<void>(RoutePaths.governmentIdProfile);
                        }
                      } else if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        context.push(RoutePaths.governmentIdProfile);
                      }
                    },
                  )
                else
                  MkSecondaryButton(
                    label: 'Back to Home',
                    icon: Icons.home_outlined,
                    expanded: false,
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
    );
  }
}

/// Step 3 of KYC Flow: Read-only KYC Details screen with verified status card
/// and organic-radius encrypted document thumbnails.
class KycViewScreen extends ConsumerStatefulWidget {
  const KycViewScreen({super.key});

  @override
  ConsumerState<KycViewScreen> createState() => _KycViewScreenState();
}

class _KycViewScreenState extends ConsumerState<KycViewScreen> {
  String? _loadedVersionId;
  Uint8List? _frontBytes;
  Uint8List? _backBytes;
  bool _loadingFront = false;
  bool _loadingBack = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadThumbnailsIfNeeded();
    });
  }

  @override
  void dispose() {
    _frontBytes = null;
    _backBytes = null;
    super.dispose();
  }

  Future<void> _loadThumbnailsIfNeeded() async {
    final profile = ref.read(identityProfileViewModelProvider).dataOrNull;
    final current = profile?.currentVersion;
    if (profile == null || !profile.exists || current == null) return;
    if (_loadedVersionId == current.id) return;

    _loadedVersionId = current.id;
    final notifier = ref.read(identityProfileViewModelProvider.notifier);

    setState(() => _loadingFront = true);
    final front = await notifier.loadPreviewBytes(
      versionId: current.id,
      side: 'FRONT',
    );
    if (!mounted) return;
    setState(() {
      _frontBytes = front;
      _loadingFront = false;
    });

    if (current.hasBackSide) {
      setState(() => _loadingBack = true);
      final back = await notifier.loadPreviewBytes(
        versionId: current.id,
        side: 'BACK',
      );
      if (!mounted) return;
      setState(() {
        _backBytes = back;
        _loadingBack = false;
      });
    }
  }

  Future<void> _openViewer(String title, String side, Uint8List? cached) async {
    final current =
        ref.read(identityProfileViewModelProvider).dataOrNull?.currentVersion;
    if (current == null) return;

    final bytes = cached ??
        await ref
            .read(identityProfileViewModelProvider.notifier)
            .loadPreviewBytes(versionId: current.id, side: side);
    if (!mounted) return;
    if (bytes == null || bytes.isEmpty) {
      MkDialogs.showSnackBar(
        context,
        'Unable to decrypt $title right now.',
        isError: true,
      );
      return;
    }

    await Navigator.of(context).push<void>(
      MkPastelPageRoute<void>(
        page: KycImageViewerScreen(
          title: title,
          bytes: bytes,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile =
        ref.watch(identityProfileViewModelProvider).dataOrNull ??
            GovernmentIdProfile.empty();
    final current = profile.currentVersion;
    final canonical = parseCanonicalKycStatus(
      profile.effectiveKycStatus,
      exists: profile.exists,
      hasIncompleteDetails: profile.isIncomplete,
    );
    final presentation = kycPresentationFor(canonical);
    final dateFmt = DateFormat('dd MMM yyyy');
    final canUpdate = kycCanUpdate(canonical);

    return MkScaffold(
      safeTop: false,
      appBar: const MkAppBar(
        title: 'KYC Details',
        subtitle: 'ENCRYPTED RECORD',
      ),
      bottomBar: canUpdate
          ? MkFrostedBottomBar(
              child: MkPrimaryButton(
                label: profile.exists ? 'Update KYC Document' : 'Complete KYC',
                icon: Icons.edit_outlined,
                onPressed: () {
                  final router = GoRouter.maybeOf(context);
                  if (router != null) {
                    router.push<void>(RoutePaths.governmentIdProfile);
                  } else {
                    Navigator.of(context).pop();
                  }
                },
              ),
            )
          : null,
      body: current == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'No KYC Submitted Yet',
                      style: MkTypography.sectionTitle,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Upload your government ID document to view its verification record here.',
                      textAlign: TextAlign.center,
                      style: MkTypography.caption,
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MkStaggeredEntrance(
                    index: 0,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: MkColors.pureWhite,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: MkShadows.pastelSoft,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: presentation.background,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              presentation.icon,
                              color: presentation.foreground,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.documentLabel,
                                  style: MkTypography.cardTitle.copyWith(
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${current.maskedIdNumber} · v${current.versionNumber}',
                                  style: MkTypography.caption.copyWith(
                                    fontFamily: 'monospace',
                                    color: MkColors.secondaryInk,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  profile.verifiedAt != null
                                      ? 'Verified on ${dateFmt.format(profile.verifiedAt!.toLocal())}'
                                      : 'Submitted on ${dateFmt.format(current.createdAt.toLocal())}',
                                  style: MkTypography.caption.copyWith(
                                    color: MkColors.secondaryInk,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          KycStatusBadge(status: canonical, compact: true),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Uploaded Images',
                    style: MkTypography.serifDisplayFont(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: MkColors.primaryInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap a document to inspect full-screen with pinch-to-zoom.',
                    style: MkTypography.caption,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _KycMemoryThumbnailTile(
                          label: 'Front Side',
                          bytes: _frontBytes,
                          isLoading: _loadingFront,
                          onTap: () =>
                              _openViewer('Front Side', 'FRONT', _frontBytes),
                        ),
                      ),
                      if (current.hasBackSide) ...[
                        const SizedBox(width: 16),
                        Expanded(
                          child: _KycMemoryThumbnailTile(
                            label: 'Back Side',
                            bytes: _backBytes,
                            isLoading: _loadingBack,
                            onTap: () =>
                                _openViewer('Back Side', 'BACK', _backBytes),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (profile.timeline.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Text(
                      'Verification Timeline',
                      style: MkTypography.serifDisplayFont(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: MkColors.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 12),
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
                ],
              ),
            ),
    );
  }
}

class _KycMemoryThumbnailTile extends StatelessWidget {
  const _KycMemoryThumbnailTile({
    required this.label,
    required this.bytes,
    required this.isLoading,
    required this.onTap,
  });

  final String label;
  final Uint8List? bytes;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isPdf = bytes != null && MkPastelMediaPreview.isPdfBytes(bytes!);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 128,
            width: double.infinity,
            decoration: BoxDecoration(
              color: MkColors.pureWhite,
              borderRadius: _kycOrganicRadius,
              border: Border.all(
                color: MkColors.pearlLavender.withValues(alpha: 0.7),
              ),
              boxShadow: MkShadows.pastelSoft,
            ),
            child: ClipRRect(
              borderRadius: _kycOrganicRadius,
              child: isLoading
                  ? const MkSkeletonBox(
                      width: double.infinity,
                      height: 128,
                      borderRadius: BorderRadius.zero,
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        if (bytes != null && !isPdf)
                          Image.memory(
                            bytes!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const _PdfTileArt(
                              subtitle: 'Encrypted Document',
                            ),
                          )
                        else if (isPdf)
                          _PdfTileArt(
                            subtitle:
                                'PDF · ${(bytes!.length / 1024).round()} KB',
                          )
                        else
                          const _PdfTileArt(subtitle: 'Tap to decrypt'),
                        ColoredBox(
                          color: Colors.black.withValues(alpha: 0.22),
                          child: const Center(
                            child: Icon(
                              Icons.zoom_in_rounded,
                              color: MkColors.pureWhite,
                              size: 32,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: MkTypography.bodyMedium.copyWith(
              color: MkColors.primaryInk,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PdfTileArt extends StatelessWidget {
  const _PdfTileArt({required this.subtitle});
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MkColors.mist,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.picture_as_pdf_rounded,
            color: MkColors.softViolet,
            size: 28,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MkTypography.caption.copyWith(
              color: MkColors.primaryInk,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Step 4 of KYC Flow: Full-screen dark-ink inspector with pinch-to-zoom & pan.
class KycImageViewerScreen extends StatelessWidget {
  const KycImageViewerScreen({
    super.key,
    required this.title,
    required this.bytes,
  });

  final String title;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    final isPdf = MkPastelMediaPreview.isPdfBytes(bytes);
    return Scaffold(
      backgroundColor: MkColors.primaryInk,
      body: Stack(
        children: [
          Center(
            child: isPdf
                ? Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            color: MkColors.softViolet.withValues(alpha: 0.24),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: MkColors.pearlLavender
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                          child: const Icon(
                            Icons.picture_as_pdf_rounded,
                            color: MkColors.champagne,
                            size: 38,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Encrypted PDF Document',
                          style: MkTypography.serifDisplayFont(
                            fontSize: 24,
                            color: MkColors.pureWhite,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(bytes.length / 1024).round()} KB · Held strictly in volatile memory.',
                          textAlign: TextAlign.center,
                          style: MkTypography.caption.copyWith(
                            color: MkColors.pearlLavender,
                          ),
                        ),
                      ],
                    ),
                  )
                : InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 5.0,
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      gaplessPlayback: true,
                    ),
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Tooltip(
                    message: 'Close',
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: MkColors.pureWhite.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: MkColors.pureWhite.withValues(alpha: 0.22),
                          ),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: MkColors.pureWhite,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    title,
                    style: MkTypography.bodyMedium.copyWith(
                      color: MkColors.pureWhite,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
          ),
          if (!isPdf)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: MkColors.pureWhite.withValues(alpha: 0.12),
                      borderRadius: MkRadii.pillAll,
                      border: Border.all(
                        color: MkColors.pearlLavender.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 13,
                          color: MkColors.champagne,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Zero-cache preview · Pinch to zoom',
                          style: MkTypography.caption.copyWith(
                            color: MkColors.pearlLavender,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
