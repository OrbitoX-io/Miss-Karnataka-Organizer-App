import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../animations/mk_animations.dart';
import '../components/mk_buttons.dart';
import '../components/mk_dialogs.dart';
import '../components/mk_floating_background.dart';
import '../components/mk_luminous_surfaces.dart';
import '../components/mk_pastel_dialogs.dart';
import '../components/mk_progress_bar.dart';
import '../components/mk_status_badge.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';

/// Pastel Couture Living Style Guide & Component Showcase demonstrating the
/// atmospheric aurora canvas, organic pebble glass, color & typography tokens,
/// glowing progress/bento tiles, confetti celebration modal, and glass overlays.
class MkLuminousComponentShowcase extends StatefulWidget {
  const MkLuminousComponentShowcase({super.key});

  @override
  State<MkLuminousComponentShowcase> createState() =>
      _MkLuminousComponentShowcaseState();
}

class _MkLuminousComponentShowcaseState
    extends State<MkLuminousComponentShowcase> {
  double _progress = 0.80;
  bool _checked = true;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: MkColors.canvas,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MkFloatingBackground(animate: !disableAnimations),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MkStaggeredEntrance(index: 0, child: _buildTopBar()),
                  const SizedBox(height: 20),
                  MkStaggeredEntrance(index: 1, child: _buildHeroPebbleCard()),
                  const SizedBox(height: 26),
                  MkStaggeredEntrance(index: 2, child: _buildColorTokens()),
                  const SizedBox(height: 26),
                  MkStaggeredEntrance(
                    index: 3,
                    child: _buildTypographySpecimen(),
                  ),
                  const SizedBox(height: 26),
                  MkStaggeredEntrance(
                    index: 4,
                    child: _buildBentoAndMotionDemo(),
                  ),
                  const SizedBox(height: 26),
                  MkStaggeredEntrance(
                    index: 5,
                    child: _buildOverlaysDemo(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DESIGN LANGUAGE',
                style: MkTypography.eyebrow.copyWith(
                  color: MkColors.softViolet,
                  letterSpacing: 1.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pastel Couture',
                style: MkTypography.serifDisplayFont(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: MkColors.primaryInk,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        MkGlassSurface(
          variant: MkGlassVariant.pastelFrosted,
          enableBlur: true,
          borderRadius: MkRadii.pillAll,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            'v2.7 · Soft Glass',
            style: MkTypography.caption.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: MkColors.royalViolet,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroPebbleCard() {
    return MkGradientSurface(
      variant: MkGradientVariant.luminousNight,
      borderRadius: MkRadii.organicTopLeft,
      padding: const EdgeInsets.all(24),
      onTap: () {
        HapticFeedback.mediumImpact();
        MkCelebrationDialog.show(
          context,
          title: 'Application Verified!',
          message:
              'Champagne confetti petals with fade + sway motion celebrate milestone completion.',
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'ORGANIC PEBBLE GLASS',
                  style: MkTypography.eyebrow.copyWith(
                    color: MkColors.champagne,
                    letterSpacing: 1.8,
                  ),
                ),
              ),
              const MkIlluminatedIcon(
                icon: Icons.workspace_premium_outlined,
                onDark: true,
                accent: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Where pageant prestige\nmeets soft spatial UI.',
            style: MkTypography.serifDisplayFont(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: MkColors.pureWhite,
              height: 1.14,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Tap this card to trigger the champagne confetti celebration.',
            style: MkTypography.body.copyWith(
              fontSize: 13,
              color: MkColors.pureWhite.withValues(alpha: 0.74),
            ),
          ),
          const SizedBox(height: 20),
          MkFloatingPill(
            label: 'Trigger Celebration',
            icon: Icons.emoji_events_rounded,
            isChampagne: true,
          ),
        ],
      ),
    );
  }

  Widget _buildColorTokens() {
    const swatches = [
      ('Mist', MkColors.canvas),
      ('Ink', MkColors.primaryInk),
      ('Soft Violet', MkColors.softViolet),
      ('Lavender', MkColors.pearlLavender),
      ('Champagne', MkColors.champagne),
      ('Coral', MkColors.liveCoral),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '01 · Color System',
          style: MkTypography.serifDisplayFont(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: MkColors.primaryInk,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: swatches.map((s) {
            final hex =
                '#${s.$2.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
            return MkGlassSurface(
              variant: MkGlassVariant.pastelFrosted,
              borderRadius: BorderRadius.circular(18),
              padding: const EdgeInsets.all(10),
              child: SizedBox(
                width: 82,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 40,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: s.$2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: MkColors.border),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MkTypography.caption.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: MkColors.primaryInk,
                      ),
                    ),
                    Text(
                      hex,
                      style: MkTypography.caption.copyWith(
                        fontSize: 10,
                        color: MkColors.secondaryInk,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTypographySpecimen() {
    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      borderRadius: BorderRadius.circular(26),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '02 · Typography Pairing',
            style: MkTypography.serifDisplayFont(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: MkColors.primaryInk,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Cormorant Garamond',
            style: MkTypography.serifDisplayFont(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: MkColors.primaryInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Editorial serif for emotional headlines, pageant titles, and stage prompts.',
            style: MkTypography.body.copyWith(
              fontSize: 13,
              color: MkColors.secondaryInk,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: MkColors.border, height: 1),
          const SizedBox(height: 14),
          Text(
            'Plus Jakarta Sans',
            style: MkTypography.cardTitle.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: MkColors.primaryInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Geometric sans for verification codes, timelines, metadata, and tactile controls.',
            style: MkTypography.body.copyWith(
              fontSize: 13,
              color: MkColors.secondaryInk,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBentoAndMotionDemo() {
    final pct = '${(_progress * 5).round()}/5';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '03 · Bento & Motion',
          style: MkTypography.serifDisplayFont(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: MkColors.primaryInk,
          ),
        ),
        const SizedBox(height: 12),
        MkGlassSurface(
          variant: MkGlassVariant.pastelFrosted,
          enableBlur: true,
          borderRadius: BorderRadius.circular(26),
          padding: const EdgeInsets.all(20),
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
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Violet-Champagne Progress',
                      style: MkTypography.cardTitle,
                    ),
                  ),
                  Text(
                    pct,
                    style: MkTypography.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: MkColors.secondaryInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              MkProgressBar(
                value: _progress,
                height: 7,
                enableGlow: true,
              ),
              const SizedBox(height: 14),
              MkPrimaryButton(
                label: 'Animate Progress & Check',
                icon: Icons.touch_app_outlined,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _checked = !_checked;
                    _progress = _progress > 0.75 ? 0.40 : 0.80;
                  });
                },
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Expanded(
                    child: _MiniBentoTile(
                      icon: Icons.verified_rounded,
                      label: 'Verified',
                      value: 'Organizer',
                      color: MkColors.success,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _MiniBentoTile(
                      icon: Icons.auto_awesome_rounded,
                      label: 'Next Stage',
                      value: 'Final Outcome',
                      color: MkColors.champagne,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOverlaysDemo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '04 · Overlays & Feedback',
          style: MkTypography.serifDisplayFont(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: MkColors.primaryInk,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: MkGlassSurface(
                variant: MkGlassVariant.pastelFrosted,
                borderRadius: BorderRadius.circular(22),
                padding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                onTap: () => MkDialogs.showSheet<void>(
                  context,
                  eyebrow: 'SOFT SPATIAL DRAWER',
                  title: 'Frosted Bottom Sheet',
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Used for stage details, verification timelines, FAQs, and submission inspection.',
                        style: MkTypography.body.copyWith(
                          color: MkColors.secondaryInk,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 18),
                      MkPrimaryButton(
                        label: 'Close',
                        onPressed: () => MkDialogs.dismissSheet(context),
                      ),
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.layers_rounded,
                      color: MkColors.softViolet,
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Glass Sheet',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MkTypography.cardTitle.copyWith(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MkGlassSurface(
                variant: MkGlassVariant.pastelFrosted,
                borderRadius: BorderRadius.circular(22),
                padding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                onTap: () => MkPastelDialog.confirm(
                  context,
                  title: 'Confirm Action?',
                  message:
                      'Dialogs use soft glass, semantic icon halos, and spring scale entry.',
                  confirmLabel: 'Got it',
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.help_outline_rounded,
                      color: MkColors.softViolet,
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Confirm Dialog',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MkTypography.cardTitle.copyWith(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniBentoTile extends StatelessWidget {
  const _MiniBentoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MkColors.canvas.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MkColors.pureWhite),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MkTypography.cardTitle.copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MkTypography.caption.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
