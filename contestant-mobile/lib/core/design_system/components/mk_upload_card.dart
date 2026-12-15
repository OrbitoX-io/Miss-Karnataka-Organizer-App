import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';
import 'mk_cards.dart';
import 'mk_progress_bar.dart';
import 'mk_status_badge.dart';

/// Reusable upload slot card for portfolio photographs and identity documents.
class MkUploadCard extends StatelessWidget {
  const MkUploadCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.statusLabel,
    required this.statusTone,
    this.previewWidget,
    this.feedbackMessage,
    this.uploadProgress,
    this.primaryActionLabel,
    this.onPrimaryAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.leadingIcon = Icons.photo_camera_outlined,
  });

  final String title;
  final String subtitle;
  final String statusLabel;
  final MkBadgeTone statusTone;
  final Widget? previewWidget;
  final String? feedbackMessage;
  final double? uploadProgress;
  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final IconData leadingIcon;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return MkCard(
      padding: MkSpacing.compactCardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: MkRadii.mdAll,
                child: Container(
                  width: 72,
                  height: 88,
                  color: MkColors.softSurface,
                  child: previewWidget ??
                      Icon(
                        leadingIcon,
                        color: MkColors.softViolet,
                        size: 26,
                      ),
                ),
              ),
              const SizedBox(width: MkSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: MkTypography.cardTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: MkTypography.caption,
                    ),
                    const SizedBox(height: MkSpacing.xs),
                    MkStatusBadge(
                      label: statusLabel,
                      tone: statusTone,
                      compact: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (uploadProgress != null) ...[
            const SizedBox(height: MkSpacing.sm),
            MkProgressBar(value: uploadProgress!, height: 5.5),
            const SizedBox(height: 5),
            Text(
              'Uploading encrypted stream ${(uploadProgress! * 100).round()}%',
              style: MkTypography.caption.copyWith(
                color: MkColors.goldText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (feedbackMessage != null && feedbackMessage!.isNotEmpty) ...[
            const SizedBox(height: MkSpacing.sm),
            AnimatedContainer(
              duration: reduceMotion ? Duration.zero : MkMotion.fast,
              width: double.infinity,
              padding: const EdgeInsets.all(MkSpacing.sm),
              decoration: BoxDecoration(
                color: statusTone == MkBadgeTone.error ||
                        statusTone == MkBadgeTone.warning
                    ? MkColors.warningPale
                    : MkColors.softSurface,
                borderRadius: MkRadii.smAll,
                border: Border.all(color: MkColors.border),
              ),
              child: Text(
                feedbackMessage!,
                style:
                    MkTypography.caption.copyWith(color: MkColors.primaryInk),
              ),
            ),
          ],
          if (primaryActionLabel != null || secondaryActionLabel != null) ...[
            const SizedBox(height: MkSpacing.sm),
            Row(
              children: [
                if (primaryActionLabel != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onPrimaryAction,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MkColors.softViolet,
                        side: const BorderSide(color: MkColors.pearlLavender),
                        shape: RoundedRectangleBorder(
                          borderRadius: MkRadii.mdAll,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      child: Text(
                        primaryActionLabel!,
                        style: MkTypography.label.copyWith(
                          color: MkColors.softViolet,
                        ),
                      ),
                    ),
                  ),
                if (primaryActionLabel != null && secondaryActionLabel != null)
                  const SizedBox(width: MkSpacing.xs),
                if (secondaryActionLabel != null)
                  Expanded(
                    child: TextButton(
                      onPressed: onSecondaryAction,
                      style: TextButton.styleFrom(
                        foregroundColor: MkColors.secondaryInk,
                        shape: RoundedRectangleBorder(
                          borderRadius: MkRadii.mdAll,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      child: Text(
                        secondaryActionLabel!,
                        style: MkTypography.label.copyWith(
                          color: MkColors.secondaryInk,
                        ),
                      ),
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

/// Pastel Couture upload tile with frosted glass surface, preview thumbnail,
/// progress indicator, and uploaded success state.
class MkPastelUploadTile extends StatelessWidget {
  const MkPastelUploadTile({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.isUploaded = false,
    this.isAttentionNeeded = false,
    this.isError = false,
    this.statusText,
    this.feedbackMessage,
    this.uploadProgress,
    this.previewWidget,
    this.height = 152,
    this.onTap,
    this.onPreviewTap,
  });

  final String label;
  final String hint;
  final IconData icon;
  final bool isUploaded;
  final bool isAttentionNeeded;
  final bool isError;
  final String? statusText;
  final String? feedbackMessage;
  final double? uploadProgress;
  final Widget? previewWidget;
  final double height;
  final VoidCallback? onTap;
  final VoidCallback? onPreviewTap;

  @override
  Widget build(BuildContext context) {
    final hasAttention = isError || isAttentionNeeded;
    final accentColor = isError ? MkColors.error : MkColors.warning;
    final bgColor = isError
        ? MkColors.errorPale
        : isAttentionNeeded
            ? MkColors.warningPale
            : isUploaded
                ? MkColors.successPale
                : MkColors.pureWhite.withValues(alpha: 0.72);
    final borderColor = hasAttention
        ? accentColor.withValues(alpha: 0.45)
        : isUploaded
            ? MkColors.success.withValues(alpha: 0.45)
            : MkColors.softViolet.withValues(alpha: 0.25);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: MkMotion.normal,
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: MkShadows.pastelSoft,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (previewWidget != null) ...[
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 92,
                      width: double.infinity,
                      child: previewWidget,
                    ),
                  ),
                  if (onPreviewTap != null)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: GestureDetector(
                        onTap: onPreviewTap,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: MkColors.primaryInk.withValues(alpha: 0.75),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.zoom_in_rounded,
                            color: MkColors.pureWhite,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: hasAttention
                      ? accentColor.withValues(alpha: 0.15)
                      : isUploaded
                          ? MkColors.success.withValues(alpha: 0.14)
                          : MkColors.pearlLavender.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isUploaded && !hasAttention
                      ? Icons.check_circle_rounded
                      : icon,
                  color: hasAttention
                      ? accentColor
                      : isUploaded
                          ? MkColors.success
                          : MkColors.softViolet,
                  size: 24,
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: MkTypography.bodyMedium.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              statusText ?? hint,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: MkTypography.caption.copyWith(
                fontSize: 10.5,
                color: hasAttention
                    ? accentColor
                    : isUploaded
                        ? MkColors.success
                        : MkColors.secondaryInk,
                fontWeight: isUploaded || hasAttention
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
            ),
            if (uploadProgress != null) ...[
              const SizedBox(height: 10),
              MkProgressBar(value: uploadProgress!, height: 5),
            ],
            if (feedbackMessage != null && feedbackMessage!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: MkColors.pureWhite.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  feedbackMessage!,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: MkTypography.caption.copyWith(
                    fontSize: 10,
                    height: 1.3,
                    color: accentColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
