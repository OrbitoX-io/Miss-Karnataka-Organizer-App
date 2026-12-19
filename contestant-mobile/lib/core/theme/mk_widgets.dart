import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'mk_context.dart';
import 'mk_tokens.dart';

// ============================================================
//  GLASS CARD
// ============================================================
class MKGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;
  final double blur;

  const MKGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = MKRadius.cardAll,
    this.onTap,
    this.blur = 20,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.mk;
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: colors.white.withValues(alpha: 0.88),
        borderRadius: borderRadius,
        border: Border.all(color: colors.white, width: 1.5),
        boxShadow: MKShadow.soft,
      ),
      child: child,
    );

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: onTap == null
            ? content
            : Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: borderRadius,
                  child: content,
                ),
              ),
      ),
    );
  }
}

// ============================================================
//  AURORA BACKGROUND
// ============================================================
class MKAurora extends StatefulWidget {
  final Widget child;
  final bool animate;
  const MKAurora({
    super.key,
    required this.child,
    this.animate = true,
  });

  @override
  State<MKAurora> createState() => _MKAuroraState();
}

class _MKAuroraState extends State<MKAurora>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant MKAurora oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.animate && !reduceMotion) {
      if (!_c.isAnimating) {
        _c.repeat(reverse: true);
      }
    } else {
      _c.stop();
      _c.value = 0.35;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.mk;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value;
        return Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: colors.mist),
            ),
            Positioned(
              top: -140 + (t * 24),
              right: -120 - (t * 24),
              child: _blob(colors.lavender, 0.75, 380),
            ),
            Positioned(
              bottom: -160 - (t * 20),
              left: -140 + (t * 24),
              child: _blob(colors.champagne, 0.28, 420),
            ),
            Positioned.fill(child: widget.child),
          ],
        );
      },
    );
  }

  Widget _blob(Color color, double opacity, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: opacity), Colors.transparent],
            stops: const [0, 0.7],
          ),
        ),
      );
}

// ============================================================
//  BUTTONS
// ============================================================
class MKPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool fullWidth;
  final bool loading;
  final Gradient gradient;

  const MKPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.fullWidth = false,
    this.loading = false,
    this.gradient = MKGradient.violet,
  });

  @override
  Widget build(BuildContext context) {
    return _PillButtonBase(
      label: label,
      icon: icon,
      onTap: loading ? null : onTap,
      fullWidth: fullWidth,
      loading: loading,
      gradient: gradient,
      shadow: MKShadow.medium,
      foreground: Colors.white,
    );
  }
}

class MKGoldButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool fullWidth;

  const MKGoldButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return _PillButtonBase(
      label: label,
      icon: icon,
      onTap: onTap,
      fullWidth: fullWidth,
      gradient: MKGradient.gold,
      shadow: MKShadow.gold,
      foreground: const Color(0xFF2E1B04),
    );
  }
}

class MKMintButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool fullWidth;

  const MKMintButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return _PillButtonBase(
      label: label,
      icon: icon,
      onTap: onTap,
      fullWidth: fullWidth,
      gradient: MKGradient.emerald,
      shadow: MKShadow.emerald,
      foreground: Colors.white,
    );
  }
}

class MKGhostButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool fullWidth;

  const MKGhostButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.mk;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        width: fullWidth ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: MKRadius.pillAll,
          border: Border.all(color: colors.lineStrong, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: colors.violet.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: colors.ink2),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: context.mkText.labelLarge!.copyWith(color: colors.ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillButtonBase extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool fullWidth;
  final bool loading;
  final Gradient gradient;
  final List<BoxShadow> shadow;
  final Color foreground;

  const _PillButtonBase({
    required this.label,
    this.icon,
    this.onTap,
    this.fullWidth = false,
    this.loading = false,
    required this.gradient,
    required this.shadow,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: MKMotion.fast,
        opacity: onTap == null ? 0.55 : 1,
        child: Container(
          height: 44,
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: MKRadius.pillAll,
            boxShadow: shadow,
          ),
          child: Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(foreground),
                  ),
                )
              else if (icon != null)
                Icon(icon, size: 14, color: foreground),
              if (loading || icon != null) const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mkText.labelLarge!.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MKIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool hasPing;
  final String? tooltip;

  const MKIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.hasPing = false,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.mk;
    final btn = GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.white.withValues(alpha: 0.86),
              shape: BoxShape.circle,
              border: Border.all(color: colors.white, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: colors.violet.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, size: 18, color: colors.ink2),
          ),
          if (hasPing)
            Positioned(
              top: 8,
              right: 9,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: colors.crimson,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.white, width: 1.4),
                ),
              ),
            ),
        ],
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

// ============================================================
//  PILL (status)
// ============================================================
enum MKPillTone { ok, warn, error, violet, gold, dim }

class MKPill extends StatelessWidget {
  final String label;
  final MKPillTone tone;
  final IconData? icon;
  final bool large;

  const MKPill({
    super.key,
    required this.label,
    this.tone = MKPillTone.dim,
    this.icon,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    final (bg, fg) = switch (tone) {
      MKPillTone.ok => (c.emeraldSoft, const Color(0xFF1F8A64)),
      MKPillTone.warn => (c.amberSoft, c.goldText),
      MKPillTone.error => (c.crimsonSoft, c.crimson),
      MKPillTone.violet => (c.violetSoft, c.violetDeep),
      MKPillTone.gold => (c.goldSoft, c.goldText),
      MKPillTone.dim => (c.violetSoft.withValues(alpha: 0.6), c.muted),
    };
    return Container(
      height: large ? 28 : 22,
      padding: EdgeInsets.symmetric(horizontal: large ? 12 : 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: MKRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: large ? 12 : 10, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label.toUpperCase(),
            style: context.mkText.labelMedium!.copyWith(
              color: fg,
              fontSize: large ? 10 : 8.5,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
//  CHIP (interactive filter)
// ============================================================
class MKChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback? onTap;
  final IconData? icon;

  const MKChip({
    super.key,
    required this.label,
    this.active = false,
    this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: MKMotion.fast,
        curve: MKMotion.curve,
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? c.violetDeep : c.surface,
          borderRadius: MKRadius.pillAll,
          border: Border.all(
            color: active ? c.violetDeep : c.lineStrong,
            width: 1,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: c.violetDeep.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: active ? Colors.white : c.ink2),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: context.mkText.labelLarge!.copyWith(
                fontSize: 11,
                color: active ? Colors.white : c.ink2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  SECTION HEADER
// ============================================================
class MKSectionHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  const MKSectionHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(20, 0, 20, 12),
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mkEyebrow,
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.mkText.headlineMedium,
                ),
              ],
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(width: 10),
            GestureDetector(
              onTap: onAction,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: c.white.withValues(alpha: 0.82),
                  borderRadius: MKRadius.pillAll,
                  border: Border.all(color: c.white),
                  boxShadow: [
                    BoxShadow(
                      color: c.violet.withValues(alpha: 0.1),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: context.mkText.labelLarge!.copyWith(
                        fontSize: 10.5,
                        color: c.violetDeep,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(Icons.arrow_forward_rounded,
                        size: 12, color: c.violetDeep),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
//  FIELD (labeled text input)
// ============================================================
class MKField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController? controller;
  final bool invalid;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  const MKField({
    super.key,
    required this.label,
    required this.hint,
    this.controller,
    this.invalid = false,
    this.keyboardType,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: context.mkText.labelSmall!.copyWith(color: c.muted),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: context.mkText.bodyMedium!.copyWith(
            fontSize: 12.5,
            color: c.ink,
          ),
          decoration: InputDecoration(
            hintText: hint,
            errorBorder: invalid
                ? OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: c.crimson, width: 1.5),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

// ============================================================
//  EMPTY STATE
// ============================================================
class MKEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const MKEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mk;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  c.lavender.withValues(alpha: 0.6),
                  c.cyan.withValues(alpha: 0.4),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: c.violet.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Icon(icon, size: 28, color: c.violetDeep),
          ),
          const SizedBox(height: 12),
          Text(title, style: context.mkText.headlineSmall),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.mkText.bodySmall,
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 14),
            MKGhostButton(label: actionLabel!, onTap: onAction),
          ],
        ],
      ),
    );
  }
}
