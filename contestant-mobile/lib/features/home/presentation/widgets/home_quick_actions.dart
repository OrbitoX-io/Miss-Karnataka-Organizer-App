import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';

/// Translucent Mist shortcut strip for Portfolio, ID Vault, and Live Stage
/// paired with softly illuminated icon wells and spring touch feedback.
class HomeQuickAccessRail extends StatelessWidget {
  const HomeQuickAccessRail({
    super.key,
    required this.onPortfolioTap,
    required this.onDocumentsTap,
    required this.onLiveTap,
  });

  final VoidCallback onPortfolioTap;
  final VoidCallback onDocumentsTap;
  final VoidCallback onLiveTap;

  @override
  Widget build(BuildContext context) {
    final items = [
      _ShortcutItem(
        icon: Icons.photo_library_outlined,
        label: 'Portfolio',
        accent: true,
        onTap: onPortfolioTap,
      ),
      _ShortcutItem(
        icon: Icons.verified_user_outlined,
        label: 'ID Vault',
        onTap: onDocumentsTap,
      ),
      _ShortcutItem(
        icon: Icons.play_circle_outline_rounded,
        label: 'Live Stage',
        onTap: onLiveTap,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useHorizontalScroll = constraints.maxWidth < 340 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.2;

        if (useHorizontalScroll) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  _LuminousShortcutTile(item: items[i], expand: false),
                ],
              ],
            ),
          );
        }

        return Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: _LuminousShortcutTile(item: items[i], expand: true),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ShortcutItem {
  const _ShortcutItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;
}

class _LuminousShortcutTile extends StatelessWidget {
  const _LuminousShortcutTile({
    required this.item,
    required this.expand,
  });

  final _ShortcutItem item;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: item.label,
      child: MkGlassSurface(
        variant: item.accent
            ? MkGlassVariant.mistTranslucent
            : MkGlassVariant.lightFrosted,
        borderRadius: MkRadii.lgAll,
        padding: EdgeInsets.symmetric(
          horizontal: expand ? 7 : 14,
          vertical: 10,
        ),
        onTap: () {
          HapticFeedback.selectionClick();
          item.onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 34),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            children: [
              MkIlluminatedIcon(
                icon: item.icon,
                size: 26,
                iconSize: 14,
                accent: item.accent,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MkTypography.body.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: MkColors.primaryInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
