import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../config/app_environment.dart';
import '../design_system/components/mk_app_bar.dart';
import '../design_system/components/mk_buttons.dart';
import '../design_system/components/mk_layout.dart';
import '../design_system/components/mk_luminous_surfaces.dart';
import '../design_system/components/mk_pastel_dialogs.dart';
import '../design_system/components/mk_scaffold.dart';
import '../design_system/components/mk_state_views.dart';
import '../design_system/components/mk_status_badge.dart';
import '../design_system/tokens/mk_colors.dart';
import '../design_system/tokens/mk_typography.dart';
import '../network/api_client.dart';
import 'api_error.dart';
import 'app_issues_provider.dart';

/// Pastel Couture diagnostics screen displaying recent app errors, App Check /
/// network issues, resolution hints, and live `/health/live` reachability checks.
class IssuesDiagnosticsScreen extends ConsumerStatefulWidget {
  const IssuesDiagnosticsScreen({super.key});

  @override
  ConsumerState<IssuesDiagnosticsScreen> createState() =>
      _IssuesDiagnosticsScreenState();
}

class _IssuesDiagnosticsScreenState
    extends ConsumerState<IssuesDiagnosticsScreen> {
  bool _checkingHealth = false;
  bool? _healthOk;
  String? _healthDetail;

  Future<void> _probeHealth() async {
    setState(() {
      _checkingHealth = true;
      _healthDetail = null;
    });
    try {
      final ok = await ref.read(apiClientProvider).checkHealthLive();
      if (!mounted) return;
      setState(() {
        _healthOk = ok;
        _healthDetail =
            ok ? 'Live server reachable (HTTP 200 OK).' : 'Unexpected response.';
      });
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() {
        _healthOk = false;
        _healthDetail = err.message;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _healthOk = false;
        _healthDetail = err.toString();
      });
    } finally {
      if (mounted) setState(() => _checkingHealth = false);
    }
  }

  Future<void> _copyText(String text, String toastMessage) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    MkPastelToast.show(
      context,
      message: toastMessage,
      icon: Icons.copy_rounded,
      accent: MkColors.softViolet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final env = ref.watch(appEnvironmentProvider);
    final issues = ref.watch(appIssuesProvider);
    final appCheckToken = ref.watch(cachedAppCheckTokenProvider);
    final firebaseReady = Firebase.apps.isNotEmpty;
    final timeFmt = DateFormat('HH:mm:ss');

    return MkScaffold(
      safeTop: false,
      appBar: MkAppBar(
        title: 'Errors & Issues',
        subtitle: 'System Diagnostics',
        actions: [
          if (issues.isNotEmpty)
            MkCircleIconButton(
              icon: Icons.delete_sweep_outlined,
              tooltip: 'Clear issues',
              onTap: () => ref.read(appIssuesProvider.notifier).clear(),
            ),
        ],
      ),
      body: MkPageScroll(
        bottomPadding: 40,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MkGlassSurface(
              variant: MkGlassVariant.pastelFrosted,
              enableBlur: true,
              borderRadius: BorderRadius.circular(24),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'CONNECTION & SECURITY',
                          style: MkTypography.eyebrow.copyWith(
                            color: MkColors.softViolet,
                          ),
                        ),
                      ),
                      MkStatusBadge(
                        label: env.name.name.toUpperCase(),
                        tone: MkBadgeTone.plum,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _diagRow('API Domain', env.apiOrigin),
                  _diagRow(
                    'Firebase Core',
                    firebaseReady ? 'Initialized' : 'Not initialized',
                  ),
                  _diagRow(
                    'App Check Token',
                    !env.enableAppCheck
                        ? 'Disabled (Development)'
                        : (appCheckToken != null && appCheckToken.isNotEmpty)
                            ? 'Ready'
                            : 'Missing / Blocked',
                  ),
                  if (_healthDetail != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _healthDetail!,
                      style: MkTypography.caption.copyWith(
                        color: _healthOk == true
                            ? MkColors.success
                            : MkColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: MkSecondaryButton(
                          label: 'Check Live Server',
                          icon: Icons.monitor_heart_outlined,
                          isLoading: _checkingHealth,
                          onPressed: _probeHealth,
                        ),
                      ),
                      if (issues.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        MkCircleIconButton(
                          icon: Icons.copy_all_rounded,
                          tooltip: 'Copy diagnostic report',
                          onTap: () => _copyText(
                            issues.map((e) => e.toSummaryText()).join('\n\n'),
                            'Diagnostic report copied.',
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'RECORDED ISSUES (${issues.length})',
              style: MkTypography.eyebrow.copyWith(
                color: MkColors.primaryInk.withValues(alpha: 0.55),
                fontSize: 10.5,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            if (issues.isEmpty)
              const MkEmptyState(
                icon: Icons.verified_outlined,
                title: 'No Errors Recorded',
                message:
                    'Recent API, network, or App Check errors will appear here with troubleshooting guidance.',
              )
            else
              for (final issue in issues) ...[
                _IssueCard(
                  issue: issue,
                  formattedTime: timeFmt.format(issue.timestamp.toLocal()),
                  onCopy: () => _copyText(
                    issue.toSummaryText(),
                    'Issue details copied.',
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }

  Widget _diagRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 124,
            child: Text(
              label,
              style: MkTypography.caption.copyWith(
                color: MkColors.secondaryInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: MkTypography.bodyMedium.copyWith(fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _IssueCard extends StatelessWidget {
  const _IssueCard({
    required this.issue,
    required this.formattedTime,
    required this.onCopy,
  });

  final AppIssueEntry issue;
  final String formattedTime;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final tone = switch (issue.severity) {
      AppIssueSeverity.warning => MkBadgeTone.warning,
      AppIssueSeverity.error || AppIssueSeverity.fatal => MkBadgeTone.error,
    };

    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MkStatusBadge(
                label: issue.statusCode != null
                    ? '${issue.code.wireValue} · ${issue.statusCode}'
                    : issue.code.wireValue,
                tone: tone,
                compact: true,
              ),
              const Spacer(),
              Text(
                formattedTime,
                style: MkTypography.caption.copyWith(
                  color: MkColors.secondaryInk,
                  fontSize: 11,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onCopy,
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.copy_rounded,
                    size: 16,
                    color: MkColors.softViolet,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(issue.title, style: MkTypography.cardTitle),
          const SizedBox(height: 4),
          Text(
            issue.message,
            style: MkTypography.body.copyWith(
              color: MkColors.primaryInk,
              fontSize: 13,
            ),
          ),
          if (issue.source != null && issue.source!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Endpoint: ${issue.source}',
              style: MkTypography.caption.copyWith(
                fontFamily: 'monospace',
                fontSize: 11,
              ),
            ),
          ],
          if (issue.requestId != null && issue.requestId!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              'Reference: ${issue.requestId}',
              style: MkTypography.caption.copyWith(fontSize: 11),
            ),
          ],
          if (issue.hint != null && issue.hint!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: MkColors.canvas,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MkColors.border),
              ),
              child: Text(
                issue.hint!,
                style: MkTypography.caption.copyWith(
                  color: MkColors.secondaryInk,
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
