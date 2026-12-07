import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/state/async_state.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../data/models/application_models.dart';
import '../../domain/eligibility_rules_domain.dart';
import '../view_models/application_view_model.dart';

class EligibilityScreen extends ConsumerStatefulWidget {
  const EligibilityScreen({super.key});

  @override
  ConsumerState<EligibilityScreen> createState() => _EligibilityScreenState();
}

class _EligibilityScreenState extends ConsumerState<EligibilityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _heightCtrl = TextEditingController(text: '165');

  DateTime _dob = DateTime(2002, 5, 14);
  String _nationality = 'INDIAN_CITIZEN';
  String _maritalStatus = 'UNMARRIED';
  String _karnatakaConnection = 'BIRTH';
  final Set<String> _acceptedDeclarations = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final rules = ref.read(applicationViewModelProvider).dataOrNull?.rules;
      if (rules != null) {
        setState(() {
          if (rules.nationalityCategories.isNotEmpty) {
            _nationality = rules.nationalityCategories.first;
          }
          _maritalStatus = rules.maritalStatusRule;
          _acceptedDeclarations.addAll(rules.requiredDeclarations);
        });
      }
    });
  }

  @override
  void dispose() {
    _heightCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final eventId = ref.watch(selectedEditionIdProvider);
    final appState = ref.watch(applicationViewModelProvider);
    final data = appState.dataOrNull;
    final rules = data?.rules;

    return Scaffold(
      appBar: const MkAppBar(
        title: 'Eligibility Check',
        subtitle: 'Edition Rules',
      ),
      body: eventId == null || rules == null
          ? const MkEmptyState(
              title: 'Eligibility Rules Unavailable',
              message:
                  'This edition does not have active published eligibility rules yet.',
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: MkSpacing.screenPadding,
                children: [
                  MkCard(
                    backgroundColor: MkColors.amethystPale,
                    borderColor: MkColors.amethyst.withValues(alpha: 0.25),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EDITION CRITERIA (${rules.rulesTextVersion})',
                          style: MkTypography.eyebrow,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Age ${rules.ageMinYears}–${rules.ageMaxYears} years as of ${DateFormat('d MMM y').format(rules.ageCutoffDate)} • Minimum height ${rules.minHeightCm} cm • ${rules.maritalStatusRule}',
                          style: MkTypography.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: MkSpacing.md),
                  MkCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MkTextField(
                          label: 'Date of Birth',
                          readOnly: true,
                          initialValue: DateFormat('yyyy-MM-dd').format(_dob),
                          key: ValueKey(_dob.toIso8601String()),
                          prefixIcon: Icons.cake_outlined,
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _dob,
                              firstDate: DateTime(1985),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setState(() => _dob = picked);
                            }
                          },
                        ),
                        const SizedBox(height: MkSpacing.md),
                        MkTextField(
                          label: 'Height (cm)',
                          controller: _heightCtrl,
                          keyboardType: TextInputType.number,
                          prefixIcon: Icons.height_rounded,
                          validator: (v) {
                            final parsed = int.tryParse((v ?? '').trim());
                            if (parsed == null || parsed < 120 || parsed > 230) {
                              return 'Enter height between 120 and 230 cm.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: MkSpacing.md),
                        Text('Nationality Category', style: MkTypography.label),
                        const SizedBox(height: MkSpacing.xs),
                        DropdownButtonFormField<String>(
                          initialValue: rules.nationalityCategories.contains(_nationality)
                              ? _nationality
                              : (rules.nationalityCategories.isNotEmpty
                                  ? rules.nationalityCategories.first
                                  : null),
                          decoration: _dropdownDecoration(),
                          items: rules.nationalityCategories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.replaceAll('_', ' ')),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _nationality = v);
                          },
                        ),
                        const SizedBox(height: MkSpacing.md),
                        Text('Karnataka Connection', style: MkTypography.label),
                        const SizedBox(height: MkSpacing.xs),
                        DropdownButtonFormField<String>(
                          initialValue: _karnatakaConnection,
                          decoration: _dropdownDecoration(),
                          items: const [
                            DropdownMenuItem(value: 'BIRTH', child: Text('Born in Karnataka')),
                            DropdownMenuItem(value: 'NATIVE', child: Text('Native of Karnataka')),
                            DropdownMenuItem(value: 'RESIDENCE', child: Text('Current Resident of Karnataka')),
                            DropdownMenuItem(value: 'DOMICILE_EVIDENCE', child: Text('Domicile Evidence')),
                            DropdownMenuItem(value: 'NONE', child: Text('None')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _karnatakaConnection = v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: MkSpacing.md),
                  MkCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('REQUIRED DECLARATIONS', style: MkTypography.eyebrow),
                        const SizedBox(height: MkSpacing.xs),
                        ...rules.requiredDeclarations.map(
                          (code) => CheckboxListTile(
                            value: _acceptedDeclarations.contains(code),
                            contentPadding: EdgeInsets.zero,
                            activeColor: MkColors.deepPlum,
                            title: Text(
                              EligibilityRulesDomain.humanDeclarationLabel(code),
                              style: MkTypography.body.copyWith(fontSize: 13),
                            ),
                            onChanged: (checked) {
                              setState(() {
                                if (checked == true) {
                                  _acceptedDeclarations.add(code);
                                } else {
                                  _acceptedDeclarations.remove(code);
                                }
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (data?.lastEligibilityResult != null) ...[
                    const SizedBox(height: MkSpacing.md),
                    _EvaluationFeedbackCard(
                      result: data!.lastEligibilityResult!,
                    ),
                  ],
                  const SizedBox(height: MkSpacing.lg),
                  MkPrimaryButton(
                    label: 'Verify Eligibility & Start Application',
                    isLoading: appState.isSubmitting,
                    onPressed: () async {
                      if (!(_formKey.currentState?.validate() ?? false)) return;
                      if (rules.requiredDeclarations.any(
                        (d) => !_acceptedDeclarations.contains(d),
                      )) {
                        MkDialogs.showSnackBar(
                          context,
                          'Please accept all required declarations.',
                          isError: true,
                        );
                        return;
                      }

                      final input = EligibilityEvaluationInput(
                        dateOfBirth: DateFormat('yyyy-MM-dd').format(_dob),
                        heightCm: int.parse(_heightCtrl.text.trim()),
                        nationalityCategory: _nationality,
                        maritalStatus: _maritalStatus,
                        karnatakaConnection: _karnatakaConnection,
                        declarations: _acceptedDeclarations.toList(),
                      );

                      final result = await ref
                          .read(applicationViewModelProvider.notifier)
                          .evaluateAndStartApplication(
                            eventId: eventId,
                            input: input,
                          );
                      if (!context.mounted) return;
                      if (result != null && result.canStartApplication) {
                        context.go(RoutePaths.registration);
                      } else if (result == null) {
                        final st = ref.read(applicationViewModelProvider);
                        if (st is RecoverableErrorState<ApplicationDashboardData>) {
                          MkDialogs.showSnackBar(
                            context,
                            st.error.message,
                            isError: true,
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
    );
  }

  InputDecoration _dropdownDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: MkColors.pearlWhite,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: MkRadii.mdAll,
        borderSide: const BorderSide(color: MkColors.borderStrong),
      ),
    );
  }
}

class _EvaluationFeedbackCard extends StatelessWidget {
  const _EvaluationFeedbackCard({required this.result});
  final EligibilityEvaluationResult result;

  @override
  Widget build(BuildContext context) {
    final tone = result.outcome == 'PASSED'
        ? MkBadgeTone.success
        : result.outcome == 'MANUAL_REVIEW'
            ? MkBadgeTone.warning
            : MkBadgeTone.error;

    return MkCard(
      backgroundColor:
          result.outcome == 'FAILED' ? MkColors.errorPale : MkColors.warningPale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MkStatusBadge(label: 'RESULT: ${result.outcome}', tone: tone),
          const SizedBox(height: MkSpacing.xs),
          ...result.reasonCodes.map(
            (code) => Text(
              '• ${EligibilityRulesDomain.humanReasonCode(code)}',
              style: MkTypography.body,
            ),
          ),
        ],
      ),
    );
  }
}
