import 'package:flutter/material.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';

/// Pastel Couture header for My Journey matching the demo editorial header.
class JourneyHeader extends StatelessWidget {
  const JourneyHeader({
    super.key,
    required this.editionName,
    this.editionSubtitle,
    this.contextualSubtitle,
    this.unreadAlertsCount = 0,
    this.onAlertsTap,
    this.onWithdrawTap,
  });

  final String editionName;
  final String? editionSubtitle;
  final String? contextualSubtitle;
  final int unreadAlertsCount;
  final VoidCallback? onAlertsTap;
  final VoidCallback? onWithdrawTap;

  @override
  Widget build(BuildContext context) {
    final trimmedSub = editionSubtitle?.trim();
    final editionLine = (trimmedSub != null &&
            trimmedSub.isNotEmpty &&
            !editionName.toLowerCase().contains(trimmedSub.toLowerCase()))
        ? '$editionName · $trimmedSub'
        : editionName;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                editionLine.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MkTypography.eyebrow.copyWith(
                  color: MkColors.softViolet,
                  fontSize: 10,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'My Journey',
                style: MkTypography.serifDisplayFont(
                  color: MkColors.primaryInk,
                  fontSize: 28,
                  height: 1.08,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
        if (onWithdrawTap != null) ...[
          const SizedBox(width: 8),
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: MkShadows.pastelSoft,
            ),
            child: PopupMenuButton<String>(
              tooltip: 'Application actions',
              color: MkColors.pureWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              onSelected: (v) {
                if (v == 'withdraw') onWithdrawTap!();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'withdraw',
                  child: Row(
                    children: [
                      Icon(
                        Icons.cancel_schedule_send_outlined,
                        color: MkColors.liveCoral,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Text('Withdraw Application'),
                    ],
                  ),
                ),
              ],
              child: const SizedBox(
                width: 44,
                height: 44,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: MkColors.pureWhite,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.more_horiz_rounded,
                    color: MkColors.primaryInk,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
        if (onAlertsTap != null) ...[
          const SizedBox(width: 10),
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: onAlertsTap,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: MkColors.pureWhite,
                    shape: BoxShape.circle,
                    boxShadow: MkShadows.pastelSoft,
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: MkColors.primaryInk,
                    size: 21,
                  ),
                ),
              ),
              if (unreadAlertsCount > 0)
                Positioned(
                  right: 11,
                  top: 11,
                  child: Semantics(
                    label: '$unreadAlertsCount unread alerts',
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: MkColors.liveCoral,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: MkColors.pureWhite, width: 1.4),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
