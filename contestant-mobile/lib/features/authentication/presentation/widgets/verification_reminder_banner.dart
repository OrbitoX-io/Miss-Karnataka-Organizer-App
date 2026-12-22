import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';

/// Subtle, dismissible reminder shown to authenticated contestants whose email
/// or phone is not yet verified for KYC. Never blocks ordinary app navigation.
class VerificationReminderBanner extends ConsumerStatefulWidget {
  const VerificationReminderBanner({super.key});

  @override
  ConsumerState<VerificationReminderBanner> createState() =>
      _VerificationReminderBannerState();
}

class _VerificationReminderBannerState
    extends ConsumerState<VerificationReminderBanner> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    if (_dismissed || !auth.isAuthenticated || auth.kycEligible) {
      return const SizedBox.shrink();
    }

    final missingPhone = !auth.phoneVerified;
    final missingEmail = !auth.emailVerified;
    final message = (missingEmail && missingPhone)
        ? 'Verify your email and phone number to unlock KYC and identity verification.'
        : missingPhone
            ? 'Verify your phone number to unlock KYC and identity verification.'
            : 'Verify your email address to unlock KYC and identity verification.';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: MkGlassSurface(
        variant: MkGlassVariant.pastelFrosted,
        borderRadius: BorderRadius.circular(20),
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        borderColor: MkColors.champagne.withValues(alpha: 0.65),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.verified_user_outlined,
                    size: 20,
                    color: MkColors.champagne,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Complete your account verification',
                        style: MkTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: MkColors.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        message,
                        style: MkTypography.caption.copyWith(
                          color: MkColors.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: MkColors.secondaryInk,
                  ),
                  onPressed: () => setState(() => _dismissed = true),
                ),
              ],
            ),
            const SizedBox(height: 10),
            MkSecondaryButton(
              label: 'Verify Now',
              icon: Icons.arrow_forward_rounded,
              onPressed: () => context.push(RoutePaths.securitySettings),
            ),
          ],
        ),
      ),
    );
  }
}
