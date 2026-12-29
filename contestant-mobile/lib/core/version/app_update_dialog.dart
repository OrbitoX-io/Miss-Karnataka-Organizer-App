import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../design_system/components/mk_dialogs.dart';
import '../design_system/components/mk_luminous_surfaces.dart';
import '../design_system/tokens/mk_colors.dart';
import '../design_system/tokens/mk_shadows.dart';
import '../design_system/tokens/mk_spacing.dart';
import '../design_system/tokens/mk_typography.dart';
import 'app_version_models.dart';

/// Pastel Couture dialog prompting users when a newer or required app version
/// is configured in Firestore (`app_config/version`).
class AppUpdateDialog extends StatelessWidget {
  const AppUpdateDialog({
    super.key,
    required this.info,
    this.onUpdate,
    this.onLater,
  });

  final AppUpdateInfo info;
  final VoidCallback? onUpdate;
  final VoidCallback? onLater;

  static Future<void> show(
    BuildContext context,
    AppUpdateInfo info, {
    VoidCallback? onLater,
    Future<bool> Function(String url)? onLaunchUrl,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: !info.isForceUpdate,
      barrierLabel: info.isForceUpdate ? 'Update Required' : 'Update Available',
      barrierColor: MkColors.primaryInk.withValues(alpha: 0.42),
      transitionDuration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 340),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, __, ___) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(begin: 0.90, end: 1.0).animate(curved),
            child: PopScope(
              canPop: !info.isForceUpdate,
              child: Dialog(
                backgroundColor: Colors.transparent,
                elevation: 0,
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                child: AppUpdateDialog(
                  info: info,
                  onLater: info.isForceUpdate
                      ? null
                      : () {
                          onLater?.call();
                          Navigator.of(ctx, rootNavigator: true).pop();
                        },
                  onUpdate: () async {
                    final launched = await _openStore(
                      info.storeUrl,
                      launcher: onLaunchUrl,
                    );
                    if (!launched && ctx.mounted) {
                      MkDialogs.showSnackBar(
                        ctx,
                        'Could not open the app store right now. Please update manually.',
                        isError: true,
                      );
                      return;
                    }
                    if (!info.isForceUpdate && ctx.mounted) {
                      Navigator.of(ctx, rootNavigator: true).pop();
                    }
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static Future<bool> _openStore(
    String rawUrl, {
    Future<bool> Function(String url)? launcher,
  }) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;
    if (launcher != null) return launcher(trimmed);
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final accent =
        info.isForceUpdate ? MkColors.liveCoral : MkColors.softViolet;
    final badgeBg = info.isForceUpdate
        ? MkColors.liveCoral.withValues(alpha: 0.14)
        : MkColors.pearlLavender.withValues(alpha: 0.45);
    final targetLabel = info.targetLabel;

    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      blurSigma: 20,
      borderRadius: BorderRadius.circular(32),
      padding: const EdgeInsets.all(26),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                info.isForceUpdate
                    ? Icons.system_update_rounded
                    : Icons.auto_awesome_rounded,
                color: accent,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            if (targetLabel.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: MkRadii.pillAll,
                  border: Border.all(color: accent.withValues(alpha: 0.28)),
                ),
                child: Text(
                  'v${info.currentLabel}  →  v$targetLabel',
                  style: MkTypography.caption.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Text(
              info.title,
              textAlign: TextAlign.center,
              style: MkTypography.serifDisplayFont(
                fontSize: 25,
                fontWeight: FontWeight.w600,
                color: MkColors.primaryInk,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              info.message,
              textAlign: TextAlign.center,
              style: MkTypography.body.copyWith(
                fontSize: 13.5,
                color: MkColors.secondaryInk,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            if (info.isForceUpdate)
              _pillButton(
                label: 'Update Now',
                color: accent,
                textColor: MkColors.pureWhite,
                onTap: onUpdate,
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _pillButton(
                      label: 'Later',
                      color: MkColors.canvas,
                      textColor: MkColors.secondaryInk,
                      onTap: onLater,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _pillButton(
                      label: 'Update Now',
                      color: MkColors.softViolet,
                      textColor: MkColors.pureWhite,
                      onTap: onUpdate,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _pillButton({
    required String label,
    required Color color,
    required Color textColor,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: MkRadii.pillAll,
          border: color == MkColors.canvas
              ? Border.all(color: MkColors.border)
              : null,
          boxShadow: color == MkColors.canvas ? null : MkShadows.pastelSoft,
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: MkTypography.label.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
