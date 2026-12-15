import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/application_models.dart';

class JourneyReuploadItem {
  const JourneyReuploadItem({
    required this.title,
    required this.feedback,
    required this.targetLabel,
    required this.isIdentity,
  });

  final String title;
  final String feedback;
  final String targetLabel;
  final bool isIdentity;
}

/// Prominent organizer re-upload banner rendered only when an action is requested.
class JourneyReuploadPanel extends StatelessWidget {
  const JourneyReuploadPanel({
    super.key,
    required this.items,
    required this.reviewStateLabel,
    required this.onFixPortfolio,
    required this.onFixIdentity,
  });

  final List<JourneyReuploadItem> items;
  final String reviewStateLabel;
  final VoidCallback onFixPortfolio;
  final VoidCallback onFixIdentity;

  static List<JourneyReuploadItem> collectRequests(
    ApplicationModel app, {
    String? identityReviewNotes,
  }) {
    final result = <JourneyReuploadItem>[];
    for (final asset in app.assets) {
      if (!asset.needsReupload) continue;
      final isId = asset.slot == AssetSlotType.identityDocument;
      final note = asset.reviewFeedback?.trim();
      result.add(
        JourneyReuploadItem(
          title: isId ? 'KYC Document' : asset.slot.label,
          feedback: (note != null && note.isNotEmpty)
              ? note
              : 'Organizer requested a replacement upload.',
          targetLabel: isId ? 'Update KYC Vault' : 'Open Portfolio Studio',
          isIdentity: isId,
        ),
      );
    }

    if (result.every((item) => !item.isIdentity) &&
        app.identityVerificationState == 'REUPLOAD_REQUESTED') {
      final note = app.privateDetails?.idVerificationNotes?.trim() ??
          identityReviewNotes?.trim();
      result.add(
        JourneyReuploadItem(
          title: 'Identity Document (KYC)',
          feedback: (note != null && note.isNotEmpty)
              ? note
              : 'Organizer requested an updated identity verification copy.',
          targetLabel: 'Update KYC Vault',
          isIdentity: true,
        ),
      );
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty && reviewStateLabel != 'REUPLOAD_REQUESTED') {
      return const SizedBox.shrink();
    }

    final displayItems = items.isNotEmpty
        ? items
        : const [
            JourneyReuploadItem(
              title: 'Application Media Correction',
              feedback:
                  'An organizer requested an update to your uploaded media or KYC.',
              targetLabel: 'Open Portfolio Studio',
              isIdentity: false,
            ),
          ];

    return MkStaggeredEntrance(
      index: 0,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
        decoration: BoxDecoration(
          color: MkColors.warningPale,
          borderRadius: MkRadii.xlAll,
          border: Border.all(
            color: MkColors.warning.withValues(alpha: 0.28),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.priority_high_rounded,
                  color: MkColors.warning,
                  size: 16,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'CORRECTION REQUIRED',
                    style: TextStyle(
                      color: MkColors.warning,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                Text(
                  '${displayItems.length} ${displayItems.length == 1 ? 'item' : 'items'}',
                  style: const TextStyle(
                    color: MkColors.warning,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'A reviewer requested an update',
              style: MkTypography.cardTitle.copyWith(
                color: MkColors.primaryInk,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < displayItems.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 16,
                  color: MkColors.warning.withValues(alpha: 0.18),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayItems[i].title,
                    style: MkTypography.cardTitle.copyWith(fontSize: 13.5),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    displayItems[i].feedback,
                    style: MkTypography.body.copyWith(
                      color: MkColors.primaryInk,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        if (displayItems[i].isIdentity) {
                          onFixIdentity();
                        } else {
                          onFixPortfolio();
                        }
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: MkColors.primaryPlum,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 34),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.upload_file_outlined, size: 15),
                      label: Text(
                        displayItems[i].targetLabel,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
