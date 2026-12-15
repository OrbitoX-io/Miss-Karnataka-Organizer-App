import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../errors/api_error.dart';
import '../../errors/app_issues_provider.dart';
import '../tokens/mk_colors.dart';
import '../tokens/mk_spacing.dart';
import '../tokens/mk_typography.dart';
import 'mk_buttons.dart';
import 'mk_luminous_surfaces.dart';
import 'mk_pastel_dialogs.dart';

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

/// Standardized recoverable or fatal error state view with issue diagnostics.
class MkErrorState extends StatelessWidget {
  const MkErrorState({
    super.key,
    required this.title,
    required this.message,
    this.requestId,
    this.onRetry,
    this.retryLabel = 'Try Again',
    this.isFatal = false,
    this.errorCode,
    this.hint,
    this.onViewIssues,
    this.secondaryLabel,
    this.onSecondaryAction,
  });

  final String title;
  final String message;
  final String? requestId;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool isFatal;
  final ApiErrorCode? errorCode;
  final String? hint;
  final VoidCallback? onViewIssues;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    final resolvedHint = hint ??
        ((errorCode != null || message.toLowerCase().contains('app check'))
            ? issueResolutionHint(
                errorCode ?? ApiErrorCode.unknown,
                message: message,
              )
            : null);
    final issuesAction = onViewIssues ??
        (router != null ? () => router.push<void>('/issues') : null);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(MkSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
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
              if (resolvedHint != null && resolvedHint.isNotEmpty) ...[
                const SizedBox(height: MkSpacing.md),
                MkGlassSurface(
                  variant: MkGlassVariant.pastelFrosted,
                  borderRadius: BorderRadius.circular(18),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: MkColors.softViolet,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          resolvedHint,
                          style: MkTypography.caption.copyWith(
                            color: MkColors.secondaryInk,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (requestId != null && requestId!.isNotEmpty) ...[
                const SizedBox(height: MkSpacing.xs),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: requestId!));
                    if (context.mounted) {
                      MkPastelToast.show(
                        context,
                        message: 'Reference ID copied.',
                        accent: MkColors.softViolet,
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Reference: $requestId',
                            style: MkTypography.caption,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.copy_rounded,
                          size: 13,
                          color: MkColors.softViolet,
                        ),
                      ],
                    ),
                  ),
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
              if (issuesAction != null ||
                  (secondaryLabel != null && onSecondaryAction != null)) ...[
                const SizedBox(height: MkSpacing.sm),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (issuesAction != null)
                      MkSecondaryButton(
                        label: 'View Errors & Issues',
                        icon: Icons.bug_report_outlined,
                        expanded: false,
                        onPressed: issuesAction,
                      ),
                    if (secondaryLabel != null && onSecondaryAction != null)
                      MkSecondaryButton(
                        label: secondaryLabel!,
                        expanded: false,
                        onPressed: onSecondaryAction,
                      ),
                  ],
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
