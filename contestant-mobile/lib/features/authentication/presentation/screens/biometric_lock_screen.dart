import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/authentication/auth_provider.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_crown_emblem.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';

class BiometricLockScreen extends ConsumerStatefulWidget {
  const BiometricLockScreen({super.key});

  @override
  ConsumerState<BiometricLockScreen> createState() =>
      _BiometricLockScreenState();
}

class _BiometricLockScreenState extends ConsumerState<BiometricLockScreen> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    final ok = await ref.read(authProvider.notifier).unlockWithBiometrics();
    if (!ok && mounted) {
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: MkGradients.royalPlum),
        padding: const EdgeInsets.all(MkSpacing.xl),
        child: Center(
          child: MkContentWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MkCrownEmblem(size: 56),
                const SizedBox(height: MkSpacing.lg),
                Text(
                  'Session Protected',
                  style: MkTypography.pageTitle.copyWith(color: MkColors.ivory),
                ),
                const SizedBox(height: MkSpacing.xs),
                Text(
                  _failed
                      ? 'Biometric check was cancelled. Try again or sign out.'
                      : 'Unlock with Face ID, Touch ID, or device biometrics to continue.',
                  textAlign: TextAlign.center,
                  style: MkTypography.body.copyWith(
                    color: MkColors.inkOnDarkMuted,
                  ),
                ),
                const SizedBox(height: MkSpacing.xl),
                MkPrimaryButton(
                  label: 'Unlock Account',
                  icon: Icons.fingerprint_rounded,
                  onDark: true,
                  onPressed: _unlock,
                ),
                const SizedBox(height: MkSpacing.sm),
                MkSecondaryButton(
                  label: 'Sign Out',
                  onDark: true,
                  onPressed: () => ref.read(authProvider.notifier).logout(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
