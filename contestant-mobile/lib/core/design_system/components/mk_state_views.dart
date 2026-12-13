import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';
import 'mk_buttons.dart';

/// Standardized empty state view matching the calm editorial canvas.
class MkEmptyState extends StatelessWidget {
  const MkEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.auto_awesome_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(MkSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MkColors.pearlLavender.withValues(alpha: 0.45),
                ),
                child: Icon(icon, size: 30, color: MkColors.softViolet),
              ),
              const SizedBox(height: MkSpacing.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: MkTypography.sectionTitle,
              ),
              const SizedBox(height: MkSpacing.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: MkTypography.body.copyWith(color: MkColors.secondaryInk),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: MkSpacing.lg),
                MkPrimaryButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  expanded: false,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Standardized recoverable or fatal error state view.
class MkErrorState extends StatelessWidget {
  const MkErrorState({
    super.key,
    required this.title,
    required this.message,
    this.requestId,
    this.onRetry,
    this.retryLabel = 'Try Again',
    this.isFatal = false,
  });

  final String title;
  final String message;
  final String? requestId;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool isFatal;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(MkSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: MkColors.errorPale,
                ),
                child: Icon(
                  isFatal ? Icons.gpp_bad_outlined : Icons.cloud_off_rounded,
                  size: 28,
                  color: MkColors.error,
                ),
              ),
              const SizedBox(height: MkSpacing.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: MkTypography.sectionTitle,
              ),
              const SizedBox(height: MkSpacing.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: MkTypography.body.copyWith(color: MkColors.secondaryInk),
              ),
              if (requestId != null && requestId!.isNotEmpty) ...[
                const SizedBox(height: MkSpacing.xs),
                Text(
                  'Reference: $requestId',
                  style: MkTypography.caption,
                ),
              ],
              if (!isFatal && onRetry != null) ...[
                const SizedBox(height: MkSpacing.lg),
                MkPrimaryButton(
                  label: retryLabel,
                  onPressed: onRetry,
                  icon: Icons.refresh_rounded,
                  expanded: false,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle offline / degraded connectivity banner.
class MkOfflineBanner extends StatelessWidget {
  const MkOfflineBanner({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: MkSpacing.md,
        vertical: MkSpacing.xs,
      ),
      color: MkColors.warningPale,
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 16, color: MkColors.warning),
          const SizedBox(width: MkSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: MkTypography.caption.copyWith(
                color: MkColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(
                'Retry',
                style: MkTypography.label.copyWith(color: MkColors.primaryPlum),
              ),
            ),
        ],
      ),
    );
  }
}
