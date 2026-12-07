import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';
import 'mk_buttons.dart';

/// Standardized Miss Karnataka dialogs and bottom sheets.
class MkDialogs {
  const MkDialogs._();

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MkColors.pearlWhite,
        shape: RoundedRectangleBorder(borderRadius: MkRadii.xlAll),
        title: Text(title, style: MkTypography.sectionTitle),
        content: Text(message, style: MkTypography.body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              cancelLabel,
              style: MkTypography.label.copyWith(color: MkColors.inkMuted),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor:
                  destructive ? MkColors.error : MkColors.deepPlum,
              shape: RoundedRectangleBorder(borderRadius: MkRadii.mdAll),
            ),
            child: Text(
              confirmLabel,
              style: MkTypography.label.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  static Future<T?> showSheet<T>(
    BuildContext context, {
    required String title,
    required Widget child,
    String? eyebrow,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MkColors.pearlWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              MkSpacing.lg,
              MkSpacing.sm,
              MkSpacing.lg,
              MkSpacing.lg + bottomInset,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: MkColors.borderStrong,
                      borderRadius: MkRadii.pillAll,
                    ),
                  ),
                ),
                const SizedBox(height: MkSpacing.md),
                if (eyebrow != null) ...[
                  Text(eyebrow.toUpperCase(), style: MkTypography.eyebrow),
                  const SizedBox(height: 4),
                ],
                Text(title, style: MkTypography.pageTitle.copyWith(fontSize: 24)),
                const SizedBox(height: MkSpacing.md),
                child,
              ],
            ),
          ),
        );
      },
    );
  }

  static void showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? MkColors.error : MkColors.deepPlum,
          shape: RoundedRectangleBorder(borderRadius: MkRadii.mdAll),
          content: Text(
            message,
            style: MkTypography.body.copyWith(color: MkColors.ivory),
          ),
        ),
      );
  }
}

/// Reusable celebration sheet for successful submission or payment confirmation.
class MkSuccessSheet extends StatelessWidget {
  const MkSuccessSheet({
    super.key,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: MkColors.successPale,
          ),
          child: const Icon(
            Icons.verified_rounded,
            size: 34,
            color: MkColors.success,
          ),
        ),
        const SizedBox(height: MkSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: MkTypography.sectionTitle,
        ),
        const SizedBox(height: MkSpacing.xs),
        Text(
          message,
          textAlign: TextAlign.center,
          style: MkTypography.body.copyWith(color: MkColors.inkSecondary),
        ),
        const SizedBox(height: MkSpacing.lg),
        MkPrimaryButton(label: actionLabel, onPressed: onAction),
      ],
    );
  }
}
