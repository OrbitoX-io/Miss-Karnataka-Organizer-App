import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_typography.dart';

/// Editorial app bar supporting light ivory and deep plum modes.
class MkAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MkAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.onDark = false,
    this.showBack = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool onDark;
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 6);

  @override
  Widget build(BuildContext context) {
    final fg = onDark ? MkColors.ivory : MkColors.ink;
    final subFg = onDark ? MkColors.champagneGold : MkColors.goldText;

    return AppBar(
      automaticallyImplyLeading: showBack,
      backgroundColor: onDark ? MkColors.deepPlum : MkColors.ivory,
      foregroundColor: fg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (subtitle != null)
            Text(
              subtitle!.toUpperCase(),
              style: MkTypography.eyebrow.copyWith(
                fontSize: 10,
                color: subFg,
              ),
            ),
          Text(
            title,
            style: MkTypography.sectionTitle.copyWith(
              color: fg,
              fontSize: 22,
            ),
          ),
        ],
      ),
      actions: actions,
    );
  }
}
