import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_shadows.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';
import 'mk_luminous_surfaces.dart';

/// Pastel Couture frosted glass dialogs, confetti celebration modal,
/// floating toast, upload tile, and perforated event ticket.
class MkPastelDialog {
  const MkPastelDialog._();

  static Future<T?> _present<T>(
    BuildContext context, {
    required String barrierLabel,
    required Duration duration,
    required Curve scaleCurve,
    required Widget Function(BuildContext ctx) builder,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: barrierLabel,
      barrierColor: MkColors.primaryInk.withValues(alpha: 0.38),
      transitionDuration: reduceMotion ? Duration.zero : duration,
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, __, ___) {
        final curved = CurvedAnimation(parent: anim, curve: scaleCurve);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(begin: 0.90, end: 1.0).animate(curved),
            child: Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 24,
              ),
              child: builder(ctx),
            ),
          ),
        );
      },
    );
  }

  static Widget _shell({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String message,
    required List<Widget> actions,
  }) {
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
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 30),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: MkTypography.serifDisplayFont(
                fontSize: 25,
                fontWeight: FontWeight.w600,
                color: MkColors.primaryInk,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: MkTypography.body.copyWith(
                fontSize: 13.5,
                color: MkColors.secondaryInk,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ...actions,
          ],
        ),
      ),
    );
  }

  static Future<void> success(
    BuildContext context,
    String title,
    String message, {
    String buttonLabel = 'Continue',
  }) {
    return _present<void>(
      context,
      barrierLabel: 'Success',
      duration: const Duration(milliseconds: 340),
      scaleCurve: Curves.easeOutBack,
      builder: (ctx) => _shell(
        icon: Icons.check_rounded,
        iconColor: MkColors.success,
        iconBg: MkColors.successPale,
        title: title,
        message: message,
        actions: [
          _pillButton(
            label: buttonLabel,
            color: MkColors.softViolet,
            textColor: MkColors.pureWhite,
            onTap: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  static Future<void> error(
    BuildContext context,
    String title,
    String message, {
    String buttonLabel = 'Dismiss',
  }) {
    return _present<void>(
      context,
      barrierLabel: 'Error',
      duration: const Duration(milliseconds: 300),
      scaleCurve: Curves.easeOutCubic,
      builder: (ctx) => _shell(
        icon: Icons.priority_high_rounded,
        iconColor: MkColors.error,
        iconBg: MkColors.errorPale,
        title: title,
        message: message,
        actions: [
          _pillButton(
            label: buttonLabel,
            color: MkColors.canvas,
            textColor: MkColors.secondaryInk,
            onTap: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  static Future<void> warning(
    BuildContext context,
    String title,
    String message, {
    String buttonLabel = 'Got It',
  }) {
    return _present<void>(
      context,
      barrierLabel: 'Warning',
      duration: const Duration(milliseconds: 320),
      scaleCurve: Curves.easeOutCubic,
      builder: (ctx) => _shell(
        icon: Icons.warning_amber_rounded,
        iconColor: MkColors.warning,
        iconBg: MkColors.warningPale,
        title: title,
        message: message,
        actions: [
          _pillButton(
            label: buttonLabel,
            color: MkColors.primaryInk,
            textColor: MkColors.pureWhite,
            onTap: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) async {
    final result = await _present<bool>(
      context,
      barrierLabel: 'Confirm',
      duration: const Duration(milliseconds: 340),
      scaleCurve: Curves.easeOutBack,
      builder: (ctx) => _shell(
        icon: destructive
            ? Icons.warning_amber_rounded
            : Icons.help_outline_rounded,
        iconColor: destructive ? MkColors.liveCoral : MkColors.softViolet,
        iconBg: destructive
            ? MkColors.liveCoral.withValues(alpha: 0.14)
            : MkColors.pearlLavender.withValues(alpha: 0.4),
        title: title,
        message: message,
        actions: [
          Row(
            children: [
              Expanded(
                child: _pillButton(
                  label: cancelLabel,
                  color: MkColors.canvas,
                  textColor: MkColors.secondaryInk,
                  onTap: () => Navigator.of(ctx).pop(false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _pillButton(
                  label: confirmLabel,
                  color: destructive ? MkColors.liveCoral : MkColors.softViolet,
                  textColor: MkColors.pureWhite,
                  onTap: () => Navigator.of(ctx).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Widget _pillButton({
    required String label,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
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

/// Celebration dialog with drifting confetti particles for milestone moments.
class MkCelebrationDialog extends StatefulWidget {
  const MkCelebrationDialog({
    super.key,
    required this.title,
    required this.message,
    this.buttonLabel = 'Wonderful!',
    this.icon = Icons.emoji_events_rounded,
    this.accentColor = MkColors.champagne,
    this.badgeLabel,
  });

  final String title;
  final String message;
  final String buttonLabel;
  final IconData icon;
  final Color accentColor;
  final String? badgeLabel;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    String buttonLabel = 'Wonderful!',
    IconData icon = Icons.emoji_events_rounded,
    Color accentColor = MkColors.champagne,
    String? badgeLabel,
  }) {
    HapticFeedback.mediumImpact();
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Celebration',
      barrierColor: MkColors.primaryInk.withValues(alpha: 0.40),
      transitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (_, __, ___) => MkCelebrationDialog(
        title: title,
        message: message,
        buttonLabel: buttonLabel,
        icon: icon,
        accentColor: accentColor,
        badgeLabel: badgeLabel,
      ),
      transitionBuilder: (_, anim, __, child) {
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(begin: 0.85, end: 1.0).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
            ),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<MkCelebrationDialog> createState() => _MkCelebrationDialogState();
}

class _MkCelebrationDialogState extends State<MkCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confettiController;
  final List<_ConfettiParticle> _particles = [];
  final Random _random = Random(42);

  @override
  void initState() {
    super.initState();
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    for (var i = 0; i < 48; i++) {
      _particles.add(
        _ConfettiParticle(
          x: _random.nextDouble(),
          y: -_random.nextDouble() * 0.2,
          speed: 0.35 + _random.nextDouble() * 0.65,
          color: const [
            MkColors.softViolet,
            MkColors.champagne,
            MkColors.pearlLavender,
            MkColors.liveCoral,
          ][i % 4],
          size: 4 + _random.nextDouble() * 5,
          angle: _random.nextDouble() * 2 * pi,
        ),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context)) {
      _confettiController.forward();
    } else {
      _confettiController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _confettiController,
            builder: (context, _) {
              return IgnorePointer(
                child: CustomPaint(
                  size: const Size(340, 420),
                  painter: _ConfettiPainter(
                    particles: _particles,
                    progress: _confettiController.value,
                  ),
                ),
              );
            },
          ),
          MkGlassSurface(
            variant: MkGlassVariant.pastelFrosted,
            enableBlur: true,
            blurSigma: 20,
            borderRadius: BorderRadius.circular(36),
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.accentColor,
                    size: 44,
                  ),
                ),
                if (widget.badgeLabel != null &&
                    widget.badgeLabel!.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: widget.accentColor.withValues(alpha: 0.14),
                      borderRadius: MkRadii.pillAll,
                      border: Border.all(
                        color: widget.accentColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      widget.badgeLabel!.trim().toUpperCase(),
                      textAlign: TextAlign.center,
                      style: MkTypography.eyebrow.copyWith(
                        fontSize: 10,
                        letterSpacing: 1.4,
                        color: widget.accentColor == MkColors.champagne
                            ? MkColors.primaryInk
                            : widget.accentColor,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: MkTypography.serifDisplayFont(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: MkColors.primaryInk,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: MkTypography.body.copyWith(
                    fontSize: 13,
                    color: MkColors.secondaryInk,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 26),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    height: 52,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: MkColors.champagne,
                      borderRadius: MkRadii.pillAll,
                      boxShadow: MkShadows.pastelSoft,
                    ),
                    child: Center(
                      child: Text(
                        widget.buttonLabel,
                        style: MkTypography.button.copyWith(
                          color: MkColors.primaryInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiParticle {
  const _ConfettiParticle({
    required this.x,
    required this.y,
    required this.speed,
    required this.color,
    required this.size,
    required this.angle,
  });

  final double x;
  final double y;
  final double speed;
  final Color color;
  final double size;
  final double angle;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.particles, required this.progress});

  final List<_ConfettiParticle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = (1 - progress).clamp(0.0, 1.0);
    if (alpha <= 0) return;
    for (final p in particles) {
      final paint = Paint()..color = p.color.withValues(alpha: alpha);
      final dx = p.x * size.width + sin(p.angle + progress * 4) * 18;
      final dy = (p.y + progress * p.speed) * size.height;
      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(p.angle + progress * 6);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.6,
          ),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}

/// Top frosted glass notification banner overlay.
class MkPastelToast {
  const MkPastelToast._();

  static void show(
    BuildContext context, {
    required String message,
    IconData icon = Icons.notifications_active_rounded,
    Color? accent,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    final entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: MediaQuery.paddingOf(ctx).top + 12,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: MkGlassSurface(
            variant: MkGlassVariant.pastelFrosted,
            enableBlur: true,
            blurSigma: 16,
            borderRadius: BorderRadius.circular(20),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (accent ?? MkColors.softViolet)
                        .withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: accent ?? MkColors.softViolet,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: MkTypography.bodyMedium.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future<void>.delayed(duration, () {
      if (entry.mounted) entry.remove();
    });
  }
}

/// Perforated Pastel Couture event pass ticket card.
class MkPastelTicket extends StatelessWidget {
  const MkPastelTicket({
    super.key,
    required this.eventTitle,
    required this.date,
    required this.venue,
    required this.ticketId,
    this.editionLabel = 'MISS KARNATAKA 2027',
    this.isActive = true,
  });

  final String eventTitle;
  final String date;
  final String venue;
  final String ticketId;
  final String editionLabel;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      borderRadius: BorderRadius.circular(28),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: isActive
                  ? MkColors.primaryInk
                  : MkColors.primaryInk.withValues(alpha: 0.45),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        editionLabel.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MkTypography.eyebrow.copyWith(
                          color: MkColors.champagne,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isActive ? MkColors.successPale : MkColors.canvas,
                        borderRadius: MkRadii.pillAll,
                      ),
                      child: Text(
                        isActive ? 'CONFIRMED' : 'USED',
                        style: MkTypography.caption.copyWith(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: isActive
                              ? MkColors.success
                              : MkColors.secondaryInk,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  eventTitle,
                  style: MkTypography.serifDisplayFont(
                    fontSize: 23,
                    fontWeight: FontWeight.w600,
                    color: MkColors.pureWhite,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 24,
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: MkColors.canvas,
                    borderRadius: BorderRadius.horizontal(
                      right: Radius.circular(12),
                    ),
                  ),
                ),
                const Expanded(
                  child: CustomPaint(painter: _TicketDashedLinePainter()),
                ),
                Container(
                  width: 12,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: MkColors.canvas,
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 2, 22, 22),
            child: Row(
              children: [
                Expanded(child: _detail('DATE', date)),
                const SizedBox(width: 12),
                Expanded(child: _detail('VENUE', venue)),
                const SizedBox(width: 12),
                Expanded(child: _detail('PASS ID', ticketId)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: MkTypography.eyebrow.copyWith(
            color: MkColors.secondaryInk,
            fontSize: 9,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: MkTypography.bodyMedium.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TicketDashedLinePainter extends CustomPainter {
  const _TicketDashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = MkColors.border
      ..strokeWidth = 1.5;
    const dashWidth = 6.0;
    const dashSpace = 4.0;
    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, size.height / 2),
        Offset(startX + dashWidth, size.height / 2),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
