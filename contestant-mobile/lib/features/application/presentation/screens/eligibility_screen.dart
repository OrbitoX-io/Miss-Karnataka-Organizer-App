import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart' show MkInfoBanner;
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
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
      if (rules != null && mounted) {
        setState(() {
          if (rules.nationalityCategories.isNotEmpty) {
            _nationality = rules.nationalityCategories.first;
          }
          _maritalStatus = rules.maritalStatusRule;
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

    final maritalOptions = <String>{
      rules?.maritalStatusRule ?? 'UNMARRIED',
      'UNMARRIED',
      'MARRIED',
    }.toList();

    return MkScaffold(
      safeTop: false,
      appBar: const MkAppBar(
        title: 'Eligibility Check',
        subtitle: 'Step 1 of Registration',
      ),
      bottomBar: eventId == null || rules == null
          ? null
          : MkFrostedBottomBar(
              child: MkPrimaryButton(
                label: 'Verify Eligibility & Start Application',
                icon: Icons.arrow_forward_rounded,
                isLoading: appState.isSubmitting,
                onPressed: () async {
                  if (!(_formKey.currentState?.validate() ?? false)) {
                    return;
                  }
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
                    final isManual = result.outcome == 'MANUAL_REVIEW';
                    await MkDialogs.celebrate(
                      context,
                      title: isManual
                          ? 'Eligibility Recorded!'
                          : 'You Are Eligible!',
                      badgeLabel:
                          isManual ? 'MANUAL REVIEW' : 'ELIGIBILITY VERIFIED',
                      message: isManual
                          ? 'Your eligibility details have been logged for organizer confirmation and your application draft is now open.'
                          : 'Congratulations! You meet the Miss Karnataka edition criteria and your application draft is unlocked.',
                      icon: Icons.verified_rounded,
                      accentColor: isManual
                          ? MkColors.softViolet
                          : MkColors.success,
                      buttonLabel: 'Start Application',
                    );
                    if (!context.mounted) return;
                    context.pushReplacement(RoutePaths.registration);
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
            ),
      body: eventId == null || rules == null
          ? const MkEmptyState(
              title: 'Eligibility Rules Unavailable',
              message:
                  'This edition does not have active published eligibility rules yet.',
            )
          : Form(
              key: _formKey,
              child: MkPageScroll(
                bottomPadding: 112,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MkPageHeader(
                      eyebrow: 'STEP 1 • EDITION CRITERIA',
                      title: 'Verify Your Eligibility',
                      subtitle:
                          'Confirm your details against the official edition rules before starting your draft.',
                    ),
                    const SizedBox(height: MkSpacing.md),
                    MkStaggeredEntrance(
                      index: 0,
                      child: MkInfoBanner(
                        title: 'Edition Criteria (${rules.rulesTextVersion})',
                        message:
                            'Age ${rules.ageMinYears}–${rules.ageMaxYears} years as of ${DateFormat('d MMM y').format(rules.ageCutoffDate)} • Minimum height ${rules.minHeightCm} cm • ${rules.maritalStatusRule.replaceAll('_', ' ')}.',
                        icon: Icons.verified_outlined,
                        tintColor: MkColors.mist,
                        iconColor: MkColors.softViolet,
                      ),
                    ),
                    const SizedBox(height: MkSpacing.md),
                    MkStaggeredEntrance(
                      index: 1,
                      child: MkGlassSurface(
                        variant: MkGlassVariant.pastelFrosted,
                        enableBlur: true,
                        borderRadius: BorderRadius.circular(24),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PERSONAL CRITERIA',
                              style: MkTypography.eyebrow,
                            ),
                            const SizedBox(height: MkSpacing.md),
                            MkGlassTextField(
                              label: 'Date of Birth',
                              readOnly: true,
                              initialValue:
                                  DateFormat('dd MMM yyyy').format(_dob),
                              key: ValueKey(_dob.toIso8601String()),
                              prefixIcon: Icons.cake_outlined,
                              suffixIcon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                              ),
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
                            MkGlassTextField(
                              label:
                                  'Height (cm) — Min ${rules.minHeightCm} cm',
                              controller: _heightCtrl,
                              keyboardType: TextInputType.number,
                              prefixIcon: Icons.height_rounded,
                              validator: (v) {
                                final parsed = int.tryParse((v ?? '').trim());
                                if (parsed == null ||
                                    parsed < 120 ||
                                    parsed > 230) {
                                  return 'Enter height between 120 and 230 cm.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: MkSpacing.md),
                            MkDropdownField<String>(
                              label: 'Marital Status Confirmation',
                              value: _maritalStatus,
                              prefixIcon: Icons.badge_outlined,
                              items: maritalOptions
                                  .map(
                                    (status) => DropdownMenuItem(
                                      value: status,
                                      child: Text(status.replaceAll('_', ' ')),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _maritalStatus = v);
                                }
                              },
                            ),
                            const SizedBox(height: MkSpacing.md),
                            MkDropdownField<String>(
                              label: 'Nationality Category',
                              value: rules.nationalityCategories
                                      .contains(_nationality)
                                  ? _nationality
                                  : (rules.nationalityCategories.isNotEmpty
                                      ? rules.nationalityCategories.first
                                      : null),
                              prefixIcon: Icons.public_rounded,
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
                            MkDropdownField<String>(
                              label: 'Karnataka Connection',
                              value: _karnatakaConnection,
                              prefixIcon: Icons.location_on_outlined,
                              items: const [
                                DropdownMenuItem(
                                  value: 'BIRTH',
                                  child: Text('Born in Karnataka'),
                                ),
                                DropdownMenuItem(
                                  value: 'NATIVE',
                                  child: Text('Native of Karnataka'),
                                ),
                                DropdownMenuItem(
                                  value: 'RESIDENCE',
                                  child: Text('Current Resident of Karnataka'),
                                ),
                                DropdownMenuItem(
                                  value: 'DOMICILE_EVIDENCE',
                                  child: Text('Domicile Evidence'),
                                ),
                                DropdownMenuItem(
                                  value: 'NONE',
                                  child: Text('None'),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _karnatakaConnection = v);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: MkSpacing.md),
                    MkStaggeredEntrance(
                      index: 2,
                      child: MkGlassSurface(
                        variant: MkGlassVariant.pastelFrosted,
                        enableBlur: true,
                        borderRadius: BorderRadius.circular(24),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'REQUIRED DECLARATIONS',
                              style: MkTypography.eyebrow,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Please read and confirm each declaration to continue.',
                              style: MkTypography.caption,
                            ),
                            const SizedBox(height: MkSpacing.xs),
                            ...rules.requiredDeclarations.map(
                              (code) => Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: MkPastelCheckTile(
                                  value: _acceptedDeclarations.contains(code),
                                  label: EligibilityRulesDomain
                                      .humanDeclarationLabel(code),
                                  onChanged: (checked) {
                                    setState(() {
                                      if (checked) {
                                        _acceptedDeclarations.add(code);
                                      } else {
                                        _acceptedDeclarations.remove(code);
                                      }
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (data?.lastEligibilityResult != null) ...[
                      const SizedBox(height: MkSpacing.md),
                      _EvaluationFeedbackCard(
                        result: data!.lastEligibilityResult!,
                      ),
                    ],
                  ],
                ),
              ),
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

    return MkGlassSurface(
      variant: MkGlassVariant.pastelFrosted,
      enableBlur: true,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.all(18),
      borderColor:
          (result.outcome == 'FAILED' ? MkColors.error : MkColors.warning)
              .withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MkStatusBadge(label: 'RESULT: ${result.outcome}', tone: tone),
          const SizedBox(height: MkSpacing.xs),
          ...result.reasonCodes.map(
            (code) => Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '• ${EligibilityRulesDomain.humanReasonCode(code)}',
                style: MkTypography.body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
