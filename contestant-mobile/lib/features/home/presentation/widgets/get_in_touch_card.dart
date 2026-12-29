import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_pastel_dialogs.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';

/// Shared Pastel Couture contact card displaying official contestant Helpline
/// and Email details with tap-to-call / tap-to-email and clipboard fallback.
class GetInTouchCard extends StatelessWidget {
  const GetInTouchCard({
    super.key,
    this.supportConfig,
    this.helpline = defaultHelpline,
    this.email = defaultEmail,
  });

  static const String defaultHelpline = '+91 63644 66243';
  static const String defaultEmail = 'info@feminamissindiakarnataka.com';

  final Map<String, dynamic>? supportConfig;
  final String helpline;
  final String email;

  String get resolvedHelpline {
    final configured =
        (supportConfig?['supportPhone'] ?? supportConfig?['phone'])
            ?.toString()
            .trim();
    if (configured != null && configured.isNotEmpty) {
      return configured;
    }
    return helpline;
  }

  String get resolvedEmail {
    final configured =
        (supportConfig?['supportEmail'] ?? supportConfig?['email'])
            ?.toString()
            .trim();
    if (configured != null && configured.isNotEmpty) {
      return configured;
    }
    return email;
  }

  Future<void> _copyToClipboard(
    BuildContext context, {
    required String value,
    required String message,
  }) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    MkPastelToast.show(
      context,
      message: message,
      icon: Icons.check_circle_outline_rounded,
      accent: MkColors.royalViolet,
    );
  }

  Future<void> _handleContactTap(
    BuildContext context, {
    required Uri uri,
    required String copyValue,
    required String appLabel,
    required String copiedLabel,
  }) async {
    HapticFeedback.selectionClick();
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      debugPrint('GetInTouchCard: failed to launch $uri ($error)');
      opened = false;
    }
    if (!opened) {
      debugPrint('GetInTouchCard: no handler available for $uri');
      if (!context.mounted) return;
      await _copyToClipboard(
        context,
        value: copyValue,
        message: 'Could not open $appLabel — $copiedLabel copied',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = resolvedHelpline;
    final emailAddress = resolvedEmail;
    final dialNumber = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final telUri = Uri(scheme: 'tel', path: dialNumber);
    final mailUri = Uri(scheme: 'mailto', path: emailAddress);
    final hours = supportConfig?['hours']?.toString().trim();

    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: false,
      borderRadius: BorderRadius.circular(24),
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: MkColors.softPlum,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      size: 20,
                      color: MkColors.royalViolet,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OFFICIAL CONTESTANT DESK',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MkTypography.eyebrow.copyWith(
                            color: MkColors.softViolet,
                            fontSize: 9.5,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Get in Touch',
                          style: MkTypography.serifDisplayFont(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            height: 1.1,
                            color: MkColors.primaryInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (hours != null && hours.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: MkColors.inkSubtle,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        hours,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MkTypography.caption.copyWith(
                          fontSize: 11.5,
                          color: MkColors.secondaryInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Divider(
              height: 1,
              thickness: 1,
              color: MkColors.border.withValues(alpha: 0.75),
            ),
            _ContactRowTile(
              icon: Icons.call_rounded,
              label: 'Helpline',
              value: phone,
              copyTooltip: 'Copy helpline number',
              onTap: () => _handleContactTap(
                context,
                uri: telUri,
                copyValue: phone,
                appLabel: 'Phone',
                copiedLabel: 'helpline number',
              ),
              onCopy: () {
                HapticFeedback.selectionClick();
                _copyToClipboard(
                  context,
                  value: phone,
                  message: 'Helpline number copied to clipboard',
                );
              },
            ),
            Divider(
              height: 1,
              thickness: 1,
              indent: 68,
              endIndent: 18,
              color: MkColors.border.withValues(alpha: 0.75),
            ),
            _ContactRowTile(
              icon: Icons.mail_rounded,
              label: 'Email',
              value: emailAddress,
              copyTooltip: 'Copy email address',
              isLast: true,
              onTap: () => _handleContactTap(
                context,
                uri: mailUri,
                copyValue: emailAddress,
                appLabel: 'Mail',
                copiedLabel: 'email address',
              ),
              onCopy: () {
                HapticFeedback.selectionClick();
                _copyToClipboard(
                  context,
                  value: emailAddress,
                  message: 'Email address copied to clipboard',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactRowTile extends StatelessWidget {
  const _ContactRowTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.copyTooltip,
    required this.onTap,
    required this.onCopy,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String copyTooltip;
  final VoidCallback onTap;
  final VoidCallback onCopy;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final borderRadius = isLast
        ? const BorderRadius.vertical(bottom: Radius.circular(24))
        : BorderRadius.zero;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        onLongPress: onCopy,
        borderRadius: borderRadius,
        splashColor: MkColors.softPlum.withValues(alpha: 0.6),
        highlightColor: MkColors.softPlum.withValues(alpha: 0.35),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: MkColors.softPlum.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: MkColors.royalViolet,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MkTypography.caption.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: MkColors.secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: MkTypography.bodyMedium.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: MkColors.primaryInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: copyTooltip,
                child: InkWell(
                  onTap: onCopy,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: MkColors.canvas,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: MkColors.border.withValues(alpha: 0.9),
                      ),
                    ),
                    child: const Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: MkColors.secondaryInk,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: MkColors.inkSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
