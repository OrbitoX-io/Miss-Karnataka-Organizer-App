import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_public_image.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/theme/mk_context.dart';
import '../../../../core/theme/mk_overlays.dart';
import '../../../../core/theme/mk_tokens.dart';
import '../../../../core/theme/mk_widgets.dart';
import '../../data/models/public_models.dart';
import '../../data/repositories/public_discovery_repository.dart';

/// Luminous Royal Signature Edition Cover featuring layered Midnight Indigo ->
/// Royal Violet atmospheric art (or approved backend campaign imagery), scroll
/// parallax, Pearl Lavender rim border, and frosted glass switcher bar.
class EditionCoverHero extends StatelessWidget {
  const EditionCoverHero({
    super.key,
    required this.edition,
    required this.editions,
    required this.repo,
    this.heroBannerAssetId,
    this.scrollOffsetNotifier,
    required this.onSelectEdition,
    this.ctaLabel,
    this.onCtaTap,
  });

  final EditionSummary edition;
  final List<EditionSummary> editions;
  final PublicDiscoveryRepository repo;
  final String? heroBannerAssetId;
  final ValueListenable<double>? scrollOffsetNotifier;
  final ValueChanged<String> onSelectEdition;
  final String? ctaLabel;
  final VoidCallback? onCtaTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final canSwitch = editions.length > 1;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final hasRemoteCover = heroBannerAssetId?.trim().isNotEmpty ?? false;
    final stateLabel = edition.state.replaceAll('_', ' ');
    final feeLabel =
        edition.isFreeEntry ? 'FREE ENTRY' : edition.formattedFeeLabel;

    final secondaryMeta = <String>[
      if (edition.editionLabel.trim().isNotEmpty) edition.editionLabel.trim(),
      if (feeLabel != null) feeLabel,
      if (edition.registrationClosesAt != null)
        'Closes ${DateFormat('d MMM').format(edition.registrationClosesAt!.toLocal())}',
    ];

    return MkMaskedReveal(
      child: _HeroScrollDepth(
        scrollOffsetNotifier: scrollOffsetNotifier,
        reduceMotion: reduceMotion,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: MKRadius.pebbleLg,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.45),
              width: 1.5,
            ),
            boxShadow: MKShadow.medium,
          ),
          child: ClipRRect(
            borderRadius: MKRadius.pebbleLg,
            child: Material(
              color: c.violetDeep,
              child: InkWell(
                onTap: canSwitch ? () => _openEditionPicker(context) : null,
                child: SizedBox(
                  width: double.infinity,
                  height: 312,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // 1. Photography / Luminous Silk & Archway backdrop with parallax
                      _ParallaxCoverLayer(
                        scrollOffsetNotifier: scrollOffsetNotifier,
                        reduceMotion: reduceMotion,
                        child: hasRemoteCover
                            ? MkPublicImage(
                                imageUrl:
                                    repo.publicMediaUrl(heroBannerAssetId!),
                                fit: BoxFit.cover,
                                alignment: const Alignment(0, -0.2),
                                placeholder: (_, __) => _LuminousCampaignArt(
                                  editionLabel: edition.editionLabel,
                                ),
                                errorWidget: (_, __, ___) =>
                                    _LuminousCampaignArt(
                                  editionLabel: edition.editionLabel,
                                ),
                              )
                            : _LuminousCampaignArt(
                                editionLabel: edition.editionLabel,
                              ),
                      ),

                      // 2. Pastel Couture dark scrim for crisp foreground legibility
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.42, 0.72, 1.0],
                              colors: [
                                const Color(0xFF100A28)
                                    .withValues(alpha: 0.14),
                                const Color(0xFF100A28)
                                    .withValues(alpha: 0.28),
                                const Color(0xFF100A28)
                                    .withValues(alpha: 0.76),
                                const Color(0xFF100A28)
                                    .withValues(alpha: 0.94),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // 3. Asymmetric Glass Controls & Pastel Couture Title Lockup
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 44),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: ClipRRect(
                                    borderRadius: MKRadius.pillAll,
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                        sigmaX: 10,
                                        sigmaY: 10,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.18),
                                          borderRadius: MKRadius.pillAll,
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.34),
                                          ),
                                        ),
                                        child: Text(
                                          stateLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.mkText.labelSmall!
                                              .copyWith(
                                            color: Colors.white,
                                            fontSize: 8.5,
                                            letterSpacing: 1.1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (canSwitch) ...[
                                  const SizedBox(width: 8),
                                  MkPressScale(
                                    pressedScale: 0.94,
                                    onTap: () => _openEditionPicker(context),
                                    child: ClipRRect(
                                      borderRadius: MKRadius.pillAll,
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(
                                          sigmaX: 10,
                                          sigmaY: 10,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 11,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.2),
                                            borderRadius: MKRadius.pillAll,
                                            border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.38),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.swap_horiz_rounded,
                                                size: 13,
                                                color: Colors.white,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Switch',
                                                style: context
                                                    .mkText.labelLarge!
                                                    .copyWith(
                                                  color: Colors.white,
                                                  fontSize: 10.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const Spacer(),
                            Text(
                              'OFFICIAL PAGEANT EDITION',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.mkText.labelSmall!.copyWith(
                                color: c.champagne,
                                letterSpacing: 1.6,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              edition.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.mkText.displaySmall!.copyWith(
                                color: Colors.white,
                                height: 1.04,
                              ),
                            ),
                            if (secondaryMeta.isNotEmpty) ...[
                              const SizedBox(height: 7),
                              Text(
                                secondaryMeta.join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.mkText.bodySmall!.copyWith(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                            if (ctaLabel != null && onCtaTap != null) ...[
                              const SizedBox(height: 14),
                              MKGoldButton(
                                label: ctaLabel!,
                                icon: Icons.arrow_forward_rounded,
                                onTap: onCtaTap,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openEditionPicker(BuildContext context) async {
    if (editions.length < 2) return;
    final mkTheme = Theme.of(context);
    final selectedId = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.mk.scrim.withValues(alpha: 0.42),
      isScrollControlled: true,
      builder: (_) => Theme(
        data: mkTheme,
        child: EditionPickerSheet(
          editions: editions,
          selectedEditionId: edition.id,
        ),
      ),
    );
    if (selectedId != null && selectedId != edition.id) {
      onSelectEdition(selectedId);
    }
  }
}

class _HeroScrollDepth extends StatelessWidget {
  const _HeroScrollDepth({
    required this.scrollOffsetNotifier,
    required this.reduceMotion,
    required this.child,
  });

  final ValueListenable<double>? scrollOffsetNotifier;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (scrollOffsetNotifier == null || reduceMotion) {
      return child;
    }
    return ValueListenableBuilder<double>(
      valueListenable: scrollOffsetNotifier!,
      builder: (context, offset, staticChild) {
        final dy = (offset * 0.14).clamp(-20.0, 28.0);
        final scale = (1.0 - (offset / 1200)).clamp(0.92, 1.0);
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(
            scale: scale,
            child: staticChild,
          ),
        );
      },
      child: child,
    );
  }
}

class _ParallaxCoverLayer extends StatelessWidget {
  const _ParallaxCoverLayer({
    required this.scrollOffsetNotifier,
    required this.reduceMotion,
    required this.child,
  });

  final ValueListenable<double>? scrollOffsetNotifier;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (scrollOffsetNotifier == null || reduceMotion) {
      return child;
    }
    return ValueListenableBuilder<double>(
      valueListenable: scrollOffsetNotifier!,
      builder: (context, offset, staticChild) {
        final shift = (offset * 0.14).clamp(-18.0, 18.0);
        return Transform.translate(
          offset: Offset(0, shift),
          child: Transform.scale(
            scale: 1.06,
            child: staticChild,
          ),
        );
      },
      child: child,
    );
  }
}

/// Abstract Luminous Royal Silk, Violet Ambient & Karnataka Palace Archway
/// development composition when approved campaign photography is unavailable.
class _LuminousCampaignArt extends StatelessWidget {
  const _LuminousCampaignArt({required this.editionLabel});

  final String editionLabel;

  @override
  Widget build(BuildContext context) {
    return MkEditorialAssetImage(
      assetPath: MkEditorialAssets.heroEdition,
      alignment: const Alignment(0, -0.2),
      fallback: RepaintBoundary(
        child: CustomPaint(
          painter: _LuminousCampaignPainter(),
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 18, bottom: 56),
              child: RotatedBox(
                quarterTurns: 3,
                child: Text(
                  editionLabel.trim().isNotEmpty
                      ? editionLabel.trim().toUpperCase()
                      : 'KARNATAKA',
                  style: TextStyle(
                    color: MkColors.pearlLavender.withValues(alpha: 0.24),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 3.0,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LuminousCampaignPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Multi-layer Midnight Indigo -> Deep Royal Plum -> Royal Violet base
    canvas.drawRect(
      rect,
      Paint()..shader = MkGradients.luminousNight.createShader(rect),
    );

    // 2. Soft Luminous Lavender Glow radial illumination upper-right
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.56, -0.52),
          radius: 1.05,
          colors: [
            Color(0x66A58BE2),
            Color(0x2851417F),
            Colors.transparent,
          ],
          stops: [0.0, 0.45, 1.0],
        ).createShader(rect),
    );

    // 3. Soft warm Champagne stage spotlight wash
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.32, -0.35),
          radius: 0.72,
          colors: [
            Color(0x36D7B982),
            Colors.transparent,
          ],
        ).createShader(rect),
    );

    // 4. Sculpted Karnataka palace cusp arch silhouette in translucent violet
    final cx = size.width * 0.68;
    final topY = size.height * 0.14;
    final w = size.width * 0.46;
    final arch = Path()
      ..moveTo(cx - w / 2, size.height)
      ..lineTo(cx - w / 2, size.height * 0.44)
      ..quadraticBezierTo(cx - w * 0.44, size.height * 0.24, cx, topY)
      ..quadraticBezierTo(
          cx + w * 0.44, size.height * 0.24, cx + w / 2, size.height * 0.44)
      ..lineTo(cx + w / 2, size.height)
      ..close();

    canvas.drawPath(
      arch,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x3CDCCBFF),
            Color(0x1651417F),
            Colors.transparent,
          ],
        ).createShader(rect),
    );
    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0x7AD7B982),
            const Color(0x38DCCBFF),
            Colors.transparent,
          ],
        ).createShader(rect),
    );

    // 5. Flowing luminous silk drapery curve with champagne edge reflection
    final drape = Path()
      ..moveTo(-24, size.height * 0.72)
      ..cubicTo(
        size.width * 0.26,
        size.height * 0.42,
        size.width * 0.58,
        size.height * 0.66,
        size.width + 24,
        size.height * 0.3,
      )
      ..lineTo(size.width + 24, size.height)
      ..lineTo(-24, size.height)
      ..close();

    canvas.drawPath(
      drape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0x4D8874CB),
            Color(0xB329204B),
            Color(0xEC11132B),
          ],
        ).createShader(rect),
    );

    final edge = Path()
      ..moveTo(-12, size.height * 0.72)
      ..cubicTo(
        size.width * 0.26,
        size.height * 0.42,
        size.width * 0.58,
        size.height * 0.66,
        size.width + 12,
        size.height * 0.3,
      );
    canvas.drawPath(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..shader = const LinearGradient(
          colors: [
            Colors.transparent,
            Color(0x88D7B982),
            Color(0x7ADCCBFF),
            Colors.transparent,
          ],
        ).createShader(rect),
    );

    // Subtle silk texture diagonal lines
    final weave = Paint()
      ..color = const Color(0x0ADCCBFF)
      ..strokeWidth = 0.6;
    for (double x = -size.height; x < size.width + size.height; x += 20) {
      final dy = math.min(size.height, size.width - x);
      if (dy > 0) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height * 0.45, 0),
          weave,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class EditionPickerSheet extends StatelessWidget {
  const EditionPickerSheet({
    super.key,
    required this.editions,
    required this.selectedEditionId,
  });

  final List<EditionSummary> editions;
  final String selectedEditionId;

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return MKSheetScaffold(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ACTIVE EDITION', style: context.mkEyebrow),
                    const SizedBox(height: 3),
                    Text(
                      'Choose your edition',
                      style: context.mkText.headlineMedium,
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.line),
                  ),
                  child: Icon(Icons.close_rounded, size: 15, color: c.ink2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 360),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: editions.length,
              separatorBuilder: (_, __) => const SizedBox(height: MKSpace.sm),
              itemBuilder: (context, i) {
                final e = editions[i];
                final selected = e.id == selectedEditionId;
                return Material(
                  color: selected ? c.violetSoft : c.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: selected ? c.violet : c.lineStrong,
                      width: selected ? 1.5 : 1.0,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(e.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.title,
                                  style: context.mkText.titleSmall!.copyWith(
                                    color: selected ? c.violetDeep : c.ink,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  [
                                    e.state.replaceAll('_', ' '),
                                    if (e.isFreeEntry)
                                      'Free Entry'
                                    else if (e.formattedFeeLabel != null)
                                      e.formattedFeeLabel!,
                                  ].join(' · '),
                                  style: context.mkText.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            selected
                                ? Icons.check_circle_rounded
                                : Icons.chevron_right_rounded,
                            color: selected ? c.violet : c.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
