import 'package:flutter/material.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';

/// Compact editorial header for Group A of My Journey.
/// Keeps navigation inside the global shell while exposing edition context.
class JourneyHeader extends StatelessWidget {
  const JourneyHeader({
    super.key,
    required this.editionName,
    this.editionSubtitle,
    this.contextualSubtitle,
    this.unreadAlertsCount = 0,
    this.onAlertsTap,
  });

  final String editionName;
  final String? editionSubtitle;
  final String? contextualSubtitle;
  final int unreadAlertsCount;
  final VoidCallback? onAlertsTap;

  @override
  Widget build(BuildContext context) {
    final trimmedSub = editionSubtitle?.trim();
    final editionLine = (trimmedSub != null &&
            trimmedSub.isNotEmpty &&
            !editionName.toLowerCase().contains(trimmedSub.toLowerCase()))
        ? '$editionName · $trimmedSub'
        : editionName;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Journey',
                style: MkTypography.serifDisplayFont(
                  color: MkColors.primaryInk,
                  fontSize: 28,
                  height: 1.08,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: MkColors.softPlum,
                      borderRadius: MkRadii.pillAll,
                    ),
                    child: Text(
                      editionLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MkTypography.caption.copyWith(
                        color: MkColors.primaryPlum,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (contextualSubtitle != null &&
                      contextualSubtitle!.trim().isNotEmpty)
                    Text(
                      contextualSubtitle!.trim(),
                      style: MkTypography.caption.copyWith(
                        color: MkColors.secondaryInk,
                        fontSize: 11.5,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (onAlertsTap != null) ...[
          const SizedBox(width: 10),
          Stack(
            clipBehavior: Clip.none,
            children: [
              MkCircleIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: unreadAlertsCount > 0
                    ? 'Alerts ($unreadAlertsCount unread)'
                    : 'Alerts',
                onTap: onAlertsTap!,
              ),
              if (unreadAlertsCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Semantics(
                    label: '$unreadAlertsCount unread alerts',
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: MkColors.error,
                        shape: BoxShape.circle,
                        border: Border.all(color: MkColors.surface, width: 1.4),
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
