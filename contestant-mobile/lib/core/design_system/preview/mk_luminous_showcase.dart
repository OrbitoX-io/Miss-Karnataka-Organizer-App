import 'package:flutter/material.dart';
import '../animations/mk_animations.dart';
import '../components/mk_buttons.dart';
import '../components/mk_luminous_surfaces.dart';
import '../components/mk_progress_bar.dart';
import '../components/mk_status_badge.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_typography.dart';

/// Interactive Luminous Royal Component Gallery demonstrating gradient surfaces,
/// translucent frosted glass variants, illuminated icons, floating pills, spring
/// feedback, and reduced-motion-safe motion primitives.
class MkLuminousComponentShowcase extends StatefulWidget {
  const MkLuminousComponentShowcase({super.key});

  @override
  State<MkLuminousComponentShowcase> createState() =>
      _MkLuminousComponentShowcaseState();
}

class _MkLuminousComponentShowcaseState
    extends State<MkLuminousComponentShowcase> {
  double _progress = 0.65;
  bool _checked = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MkColors.canvas,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Atmospheric Header & Dark Frosted Glass Demonstration
            SizedBox(
              width: double.infinity,
              child: MkAtmosphericBackdrop(
                animateAmbient: false,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'LUMINOUS ROYAL SYSTEM',
                                style: TextStyle(
                                  color: MkColors.champagne,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.8,
                                ),
                              ),
                            ),
                            MkFloatingPill(
                              label: 'Glass Pill',
                              icon: Icons.auto_awesome_outlined,
                              onTap: () {},
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Atmospheric Depth & Glass',
                          style: MkTypography.serifDisplayFont(
                            color: MkColors.pureWhite,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),
                        MkGlassSurface(
                          variant: MkGlassVariant.darkFrosted,
                          enableBlur: true,
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const MkIlluminatedIcon(
                                icon: Icons.workspace_premium_outlined,
                                onDark: true,
                                accent: true,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Dark Frosted Glass Surface',
                                      style: MkTypography.cardTitle.copyWith(
                                        color: MkColors.pureWhite,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Controlled blur, Pearl Lavender rim, high-contrast copy.',
                                      style: MkTypography.caption.copyWith(
                                        color: MkColors.pearlLavender,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Light Mist Translucent Surfaces, Gradient Surfaces & Motion Controls
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MkGlassSurface(
                    variant: MkGlassVariant.lightFrosted,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const MkStatusBadge(
                              label: 'LIGHT FROSTED',
                              tone: MkBadgeTone.plum,
                              compact: true,
                            ),
                            const Spacer(),
                            MkAnimatedCheck(checked: _checked),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Violet-Champagne Progress',
                          style: MkTypography.cardTitle,
                        ),
                        const SizedBox(height: 8),
                        MkProgressBar(value: _progress, height: 6),
                        const SizedBox(height: 14),
                        MkPrimaryButton(
                          label: 'Animate Progress & Check',
                          icon: Icons.touch_app_outlined,
                          onPressed: () => setState(() {
                            _checked = !_checked;
                            _progress = _progress > 0.8 ? 0.45 : 0.9;
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  MkGradientSurface(
                    variant: MkGradientVariant.royalSilk,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const MkIlluminatedIcon(
                          icon: Icons.diamond_outlined,
                          onDark: true,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Royal Silk Gradient Panel',
                            style: MkTypography.cardTitle.copyWith(
                              color: MkColors.pureWhite,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: MkColors.champagne,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
