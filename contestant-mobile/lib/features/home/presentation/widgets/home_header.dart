import 'package:flutter/material.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';

/// Compact Luminous Royal masthead with MISS KARNATAKA brand eyebrow,
/// balanced serif greeting, frosted glass notification button, and profile avatar.
class HomeMastheadHeader extends StatelessWidget {
  const HomeMastheadHeader({
    super.key,
    required this.isAuthenticated,
    this.contestantName,
    this.unreadNotifications = 0,
    this.onDark = true,
    required this.onNotificationsTap,
    required this.onProfileTap,
  });

  final bool isAuthenticated;
  final String? contestantName;
  final int unreadNotifications;
  final bool onDark;
  final VoidCallback onNotificationsTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final trimmed = (contestantName ?? '').trim();
    final firstName =
        trimmed.isNotEmpty ? trimmed.split(RegExp(r'\s+')).first : '';
    final greeting = isAuthenticated && firstName.isNotEmpty
        ? 'Namaskara, $firstName'
        : isAuthenticated
            ? 'Welcome back'
            : 'Welcome to Miss Karnataka';

    final initials = _extractInitials(contestantName);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'MISS KARNATAKA',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MkTypography.eyebrow.copyWith(
                  color: onDark ? MkColors.champagne : MkColors.softViolet,
                  fontSize: 10,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MkTypography.serifDisplayFont(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                  letterSpacing: -0.35,
                  color: onDark ? MkColors.pureWhite : MkColors.primaryInk,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Stack(
          clipBehavior: Clip.none,
          children: [
            if (onDark)
              Semantics(
                button: true,
                label: unreadNotifications > 0
                    ? 'Notifications ($unreadNotifications unread)'
                    : 'Notifications',
                child: MkGlassSurface(
                  variant: MkGlassVariant.darkFrosted,
                  enableBlur: true,
                  borderRadius: BorderRadius.circular(19),
                  padding: const EdgeInsets.all(9),
                  onTap: onNotificationsTap,
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    size: 19,
                    color: MkColors.pureWhite,
                  ),
                ),
              )
            else
              Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: MkShadows.pastelSoft,
                ),
                child: MkCircleIconButton(
                  icon: Icons.notifications_none_rounded,
                  tooltip: unreadNotifications > 0
                      ? 'Notifications ($unreadNotifications unread)'
                      : 'Notifications',
                  onTap: onNotificationsTap,
                ),
              ),
            if (unreadNotifications > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Semantics(
                  label: '$unreadNotifications unread notifications',
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: MkColors.liveCoral,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: onDark
                            ? MkColors.midnightIndigo
                            : MkColors.pureWhite,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: isAuthenticated ? 'Open profile' : 'Sign in or register',
          child: Tooltip(
            message: isAuthenticated ? 'Profile' : 'Sign in',
            child: onDark
                ? MkGlassSurface(
                    variant: MkGlassVariant.darkFrosted,
                    enableBlur: true,
                    borderRadius: BorderRadius.circular(19),
                    padding: EdgeInsets.zero,
                    onTap: onProfileTap,
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: Center(
                        child: isAuthenticated && initials.isNotEmpty
                            ? Text(
                                initials,
                                style: const TextStyle(
                                  color: MkColors.champagne,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              )
                            : const Icon(
                                Icons.person_outline_rounded,
                                color: MkColors.pearlLavender,
                                size: 18,
                              ),
                      ),
                    ),
                  )
                : Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: MkShadows.pastelSoft,
                    ),
                    child: Material(
                      color: isAuthenticated
                          ? MkColors.deepRoyalPlum
                          : MkColors.pureWhite,
                      shape: CircleBorder(
                        side: BorderSide(
                          color: isAuthenticated
                              ? MkColors.pureWhite
                              : MkColors.border,
                          width: isAuthenticated ? 2 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onProfileTap,
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: isAuthenticated && initials.isNotEmpty
                                ? Text(
                                    initials,
                                    style: const TextStyle(
                                      color: MkColors.champagne,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.4,
                                    ),
                                  )
                                : const Icon(
                                    Icons.person_outline_rounded,
                                    color: MkColors.royalViolet,
                                    size: 18,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  String _extractInitials(String? name) {
    final trimmed = (name ?? '').trim();
    if (trimmed.isEmpty) return '';
    final parts =
        trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.characters.first.toUpperCase();
    }
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }
}

/// Editorial magazine section header aligned to the Luminous Royal hierarchy.
class HomeSectionHeading extends StatelessWidget {
  const HomeSectionHeading({
    super.key,
    required this.title,
    this.eyebrow,
    this.actionLabel,
    this.onAction,
    this.trailingLabel,
  });

  final String title;
  final String? eyebrow;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? trailingLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null && eyebrow!.isNotEmpty) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: MkTypography.eyebrow.copyWith(
                    color: MkColors.royalViolet,
                    fontSize: 9.5,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 3),
              ],
              Text(
                title,
                style: MkTypography.serifDisplayFont(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  height: 1.12,
                  letterSpacing: -0.35,
                  color: MkColors.primaryInk,
                ),
              ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: MkColors.royalViolet,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  actionLabel!,
                  style: MkTypography.label.copyWith(
                    color: MkColors.royalViolet,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, size: 16),
              ],
            ),
          )
        else if (trailingLabel != null && trailingLabel!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: MkSpacing.xxs),
            child: Text(
              trailingLabel!.toUpperCase(),
              style: MkTypography.eyebrow.copyWith(
                color: MkColors.secondaryInk,
                fontSize: 8.5,
                letterSpacing: 1.0,
              ),
            ),
          ),
      ],
    );
  }
}
