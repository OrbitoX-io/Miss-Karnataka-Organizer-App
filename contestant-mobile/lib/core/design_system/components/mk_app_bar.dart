import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_typography.dart';
import 'mk_buttons.dart';

/// Editorial app bar supporting the warm canvas and deep-plum focal modes.
class MkAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MkAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.onDark = false,
    this.showBack = true,
    this.onBackPressed,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool onDark;
  final bool showBack;
  final VoidCallback? onBackPressed;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 8);

  @override
  Widget build(BuildContext context) {
    final fg = onDark ? MkColors.inkOnDark : MkColors.primaryInk;
    final subFg = onDark ? MkColors.goldLight : MkColors.primaryPlum;
    final canPop = showBack && Navigator.of(context).canPop();

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: onDark ? MkColors.deepPlum : MkColors.canvas,
      foregroundColor: fg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: canPop ? 8 : 20,
      leading: canPop
          ? Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Center(
                child: MkCircleIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onDark: onDark,
                  onTap:
                      onBackPressed ?? () => Navigator.of(context).maybePop(),
                ),
              ),
            )
          : null,
      leadingWidth: canPop ? 62 : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            Text(
              subtitle!.toUpperCase(),
              style: MkTypography.eyebrow.copyWith(
                fontSize: 9.5,
                letterSpacing: 1.7,
                color: subFg,
              ),
            ),
            const SizedBox(height: 1),
          ],
          Text(
            title,
            style: MkTypography.sectionTitle.copyWith(
              color: fg,
              fontSize: 21,
            ),
          ),
        ],
      ),
      actions: actions != null ? [...actions!, const SizedBox(width: 8)] : null,
    );
  }
}
