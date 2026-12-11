import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/app/theme/app_theme.dart';
import 'package:miss_karnataka_contestant/core/design_system/animations/mk_progress_ring.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_buttons.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_cards.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_crown_emblem.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_status_badge.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_upload_card.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_colors.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_spacing.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
  });

  testWidgets(
      'Golden snapshot for core Miss Karnataka design system components',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 760));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: Scaffold(
            backgroundColor: MkColors.ivory,
            body: Padding(
              padding: const EdgeInsets.all(MkSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MkRoyalCard(
                    child: Row(
                      children: [
                        const MkProgressRing(
                          progress: 0.8,
                          size: 78,
                          onDark: true,
                          centerCaption: '4/5',
                        ),
                        const SizedBox(width: MkSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  MkCrownEmblem(size: 20),
                                  SizedBox(width: 6),
                                  MkStatusBadge(
                                    label: 'REGISTRATION OPEN',
                                    tone: MkBadgeTone.gold,
                                    compact: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Miss Karnataka 2027',
                                style: MkTypography.sectionTitle.copyWith(
                                  color: MkColors.ivory,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: MkSpacing.md),
                  MkUploadCard(
                    title: 'Close-up Portrait',
                    subtitle: 'Natural light front portrait',
                    statusLabel: 'VALIDATED',
                    statusTone: MkBadgeTone.success,
                    primaryActionLabel: 'Replace Photo',
                    onPrimaryAction: () {},
                  ),
                  const SizedBox(height: MkSpacing.md),
                  MkPrimaryButton(
                    label: 'Proceed to Checkout',
                    icon: Icons.lock_outline_rounded,
                    onPressed: () {},
                  ),
                  const SizedBox(height: MkSpacing.sm),
                  MkSecondaryButton(
                    label: 'View Schedule',
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/mk_design_system.png'),
    );
  });
}
