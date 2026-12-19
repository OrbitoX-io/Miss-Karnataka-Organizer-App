import 'dart:ui';
import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';
import 'mk_buttons.dart';
import 'mk_luminous_surfaces.dart';
import 'mk_pastel_dialogs.dart';

/// Shared Pastel Couture frosted modal sheet container used by bottom sheets and pickers.
class MkPastelSheetFrame extends StatelessWidget {
  const MkPastelSheetFrame({
    super.key,
    required this.title,
    required this.child,
    this.eyebrow,
    this.scrollable = true,
  });

  final String title;
  final String? eyebrow;
  final Widget child;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final header = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: MkColors.pearlLavender,
              borderRadius: MkRadii.pillAll,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (eyebrow != null && eyebrow!.trim().isNotEmpty) ...[
                    Text(
                      eyebrow!.toUpperCase(),
                      style: MkTypography.eyebrow.copyWith(
                        color: MkColors.softViolet,
                        fontSize: 9.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    title,
                    style: MkTypography.serifDisplayFont(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: MkColors.primaryInk,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            MkCircleIconButton(
              icon: Icons.close_rounded,
              tooltip: 'Close',
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
        const SizedBox(height: MkSpacing.md),
      ],
    );

    final inner = SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          12,
          22,
          22 + (scrollable ? bottomInset : 0),
        ),
        child: scrollable
            ? SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [header, child],
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [header, Flexible(child: child)],
              ),
      ),
    );

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                MkColors.pureWhite.withValues(alpha: 0.94),
                MkColors.canvas.withValues(alpha: 0.96),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
            border: Border(
              top: BorderSide(
                color: MkColors.pearlLavender.withValues(alpha: 0.7),
              ),
            ),
            boxShadow: MkShadows.pastelLifted,
          ),
          child: inner,
        ),
      ),
    );
  }
}

/// Standardized Miss Karnataka editorial dialogs, frosted bottom sheets, and toast banners.
class MkDialogs {
  const MkDialogs._();

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) {
    return MkPastelDialog.confirm(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
    );
  }

  static Future<void> celebrate(
    BuildContext context, {
    required String title,
    required String message,
    String buttonLabel = 'Wonderful!',
    IconData icon = Icons.emoji_events_rounded,
    Color accentColor = MkColors.champagne,
    String? badgeLabel,
  }) {
    return MkCelebrationDialog.show(
      context,
      title: title,
      message: message,
      buttonLabel: buttonLabel,
      icon: icon,
      accentColor: accentColor,
      badgeLabel: badgeLabel,
    );
  }

  static Future<T?> showSheet<T>(
    BuildContext context, {
    required String title,
    required Widget child,
    String? eyebrow,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: MkColors.primaryInk.withValues(alpha: 0.42),
      elevation: 0,
      builder: (_) => MkPastelSheetFrame(
        eyebrow: eyebrow,
        title: title,
        child: child,
      ),
    );
  }

  /// Dismisses the active modal sheet presented via [showSheet] without
  /// accidentally popping a nested GoRouter shell branch navigator.
  static Future<bool> dismissSheet<T>(BuildContext context, [T? result]) {
    return Navigator.of(context, rootNavigator: true).maybePop<T>(result);
  }

  static void showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    final accent = isError ? MkColors.error : MkColors.softViolet;
    final badgeBg = isError
        ? MkColors.errorPale
        : MkColors.pearlLavender.withValues(alpha: 0.42);
    final icon = isError
        ? Icons.priority_high_rounded
        : Icons.notifications_active_rounded;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: EdgeInsets.zero,
          content: MkGlassSurface(
            variant: MkGlassVariant.pastelFrosted,
            enableBlur: true,
            blurSigma: 16,
            borderRadius: BorderRadius.circular(20),
            borderColor: accent.withValues(alpha: 0.35),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: accent, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: MkTypography.bodyMedium.copyWith(
                      color: MkColors.primaryInk,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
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

/// Reusable confirmation sheet for submission or payment success.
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
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: MkColors.successPale,
            border: Border.all(
              color: MkColors.success.withValues(alpha: 0.25),
            ),
          ),
          child: const Icon(
            Icons.verified_rounded,
            size: 32,
            color: MkColors.success,
          ),
        ),
        const SizedBox(height: MkSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: MkTypography.serifDisplayFont(
            fontSize: 25,
            fontWeight: FontWeight.w600,
            color: MkColors.primaryInk,
          ),
        ),
        const SizedBox(height: MkSpacing.xs),
        Text(
          message,
          textAlign: TextAlign.center,
          style: MkTypography.body.copyWith(color: MkColors.secondaryInk),
        ),
        const SizedBox(height: MkSpacing.lg),
        MkPrimaryButton(label: actionLabel, onPressed: onAction),
      ],
    );
  }
}
