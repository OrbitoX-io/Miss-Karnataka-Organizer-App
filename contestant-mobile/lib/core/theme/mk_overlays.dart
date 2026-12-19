import 'package:flutter/material.dart';
import 'mk_context.dart';
import 'mk_tokens.dart';
import 'mk_widgets.dart';

// ============================================================
//  TOAST
// ============================================================
enum MKToastTone { success, info, warn, error }

class MKToast {
  static OverlayEntry? _entry;

  static void show(
    BuildContext context,
    String message, {
    MKToastTone tone = MKToastTone.success,
  }) {
    _entry?.remove();
    final callerTheme = Theme.of(context);
    final overlay = Overlay.of(context, rootOverlay: true);
    final entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: MediaQuery.of(ctx).padding.top + 18,
        left: 32,
        right: 32,
        child: Theme(
          data: callerTheme,
          child: Center(child: _ToastBody(message: message, tone: tone)),
        ),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (_entry == entry) {
        entry.remove();
        _entry = null;
      }
    });
  }
}

class _ToastBody extends StatefulWidget {
  final String message;
  final MKToastTone tone;
  const _ToastBody({required this.message, required this.tone});

  @override
  State<_ToastBody> createState() => _ToastBodyState();
}

class _ToastBodyState extends State<_ToastBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: MKMotion.medium)
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final (icon, tint) = switch (widget.tone) {
      MKToastTone.success => (
          Icons.check_circle_rounded,
          const Color(0xFF9BE7C4),
        ),
      MKToastTone.info => (Icons.info_rounded, const Color(0xFFB9A6FF)),
      MKToastTone.warn => (
          Icons.warning_amber_rounded,
          const Color(0xFFFFD37A),
        ),
      MKToastTone.error => (Icons.error_rounded, const Color(0xFFFFB3BB)),
    };
    return FadeTransition(
      opacity: _c,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -0.2),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _c, curve: MKMotion.curve)),
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: c.violetDeep,
              borderRadius: MKRadius.pillAll,
              boxShadow: [
                BoxShadow(
                  color: c.violetDeep.withValues(alpha: 0.34),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: tint),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    widget.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.mkText.labelLarge!.copyWith(
                      fontSize: 11,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
//  BOTTOM SHEET
// ============================================================
class MKSheetScaffold extends StatelessWidget {
  final Widget child;
  const MKSheetScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.lineStrong,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

// ============================================================
//  DIALOG (success / warning / confirm)
// ============================================================
class MKDialog extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? confirmLabel;
  final String? cancelLabel;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;
  final bool confetti;

  const MKDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.confirmLabel,
    this.cancelLabel,
    this.onConfirm,
    this.onCancel,
    this.confetti = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        width: 320,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: c.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: c.violetDeep.withValues(alpha: 0.34),
              blurRadius: 60,
              offset: const Offset(0, 24),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (confetti)
              const Positioned.fill(
                child: IgnorePointer(child: _ConfettiBurst()),
              ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: MKGradient.emerald,
                    shape: BoxShape.circle,
                    boxShadow: MKShadow.emerald,
                  ),
                  child: Icon(icon, size: 30, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(title, style: context.mkText.headlineSmall),
                const SizedBox(height: 7),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: context.mkText.bodySmall,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (cancelLabel != null)
                      Expanded(
                        child: MKGhostButton(
                          label: cancelLabel!,
                          fullWidth: true,
                          onTap: onCancel ?? () => Navigator.pop(context),
                        ),
                      ),
                    if (cancelLabel != null) const SizedBox(width: 10),
                    Expanded(
                      child: MKPrimaryButton(
                        label: confirmLabel ?? 'Done',
                        fullWidth: true,
                        onTap: onConfirm ?? () => Navigator.pop(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  CONFETTI BURST
// ============================================================
class _ConfettiBurst extends StatefulWidget {
  const _ConfettiBurst();

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => CustomPaint(painter: _ConfettiPainter(_c.value)),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  _ConfettiPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1) return;
    const colors = [
      Color(0xFF7C5CFF),
      Color(0xFF5FD4FF),
      Color(0xFFFFB8D9),
      Color(0xFFFFD37A),
      Color(0xFF5EEAD4),
      Color(0xFFE4647A),
    ];
    for (var i = 0; i < 16; i++) {
      final seed = i * 13.37;
      final x = ((seed * 37) % 1) * size.width;
      final delay = (i % 5) * 0.05;
      final localT = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (localT <= 0) continue;
      final y = -14 + localT * 260;
      final opacity = (1 - localT).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: opacity);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(localT * 8 + seed * 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-3, -5, 6, 10),
          const Radius.circular(2),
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
