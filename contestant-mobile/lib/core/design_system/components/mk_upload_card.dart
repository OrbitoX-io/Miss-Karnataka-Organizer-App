import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_motion.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';
import 'mk_cards.dart';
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
                  color: MkColors.softLavender,
                  child: previewWidget ??
                      Icon(
                        leadingIcon,
                        color: MkColors.deepPlum,
                        size: 28,
                      ),
                ),
              ),
              const SizedBox(width: MkSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: MkTypography.cardTitle,
                          ),
                        ),
                      ],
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
            ClipRRect(
              borderRadius: MkRadii.pillAll,
              child: LinearProgressIndicator(
                value: uploadProgress!.clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: MkColors.border,
                valueColor: const AlwaysStoppedAnimation(MkColors.champagneGold),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Uploading encrypted stream ${(uploadProgress! * 100).round()}%',
              style: MkTypography.caption.copyWith(color: MkColors.goldText),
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
                    : MkColors.surfaceSubtle,
                borderRadius: MkRadii.smAll,
                border: Border.all(color: MkColors.borderStrong),
              ),
              child: Text(
                feedbackMessage!,
                style: MkTypography.caption.copyWith(color: MkColors.ink),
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
                        foregroundColor: MkColors.deepPlum,
                        side: const BorderSide(color: MkColors.borderStrong),
                        shape: RoundedRectangleBorder(
                          borderRadius: MkRadii.mdAll,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      child: Text(
                        primaryActionLabel!,
                        style: MkTypography.label.copyWith(
                          color: MkColors.deepPlum,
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
                        foregroundColor: MkColors.inkSecondary,
                        shape: RoundedRectangleBorder(
                          borderRadius: MkRadii.mdAll,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      child: Text(
                        secondaryActionLabel!,
                        style: MkTypography.label.copyWith(
                          color: MkColors.inkSecondary,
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
