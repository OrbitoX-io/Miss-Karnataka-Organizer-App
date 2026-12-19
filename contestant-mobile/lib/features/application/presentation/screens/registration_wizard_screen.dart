import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_cards.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_progress_bar.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_text_field.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/state/async_state.dart';
import '../../../home/data/models/public_models.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../domain/eligibility_rules_domain.dart';
import '../view_models/application_view_model.dart';

class RegistrationWizardScreen extends ConsumerStatefulWidget {
  const RegistrationWizardScreen({super.key});

  @override
  ConsumerState<RegistrationWizardScreen> createState() =>
      _RegistrationWizardScreenState();
}

class _RegistrationWizardScreenState
    extends ConsumerState<RegistrationWizardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameCtrl = TextEditingController();
  final _displayNameCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _instaCtrl = TextEditingController();
  final _outsideNoteCtrl = TextEditingController();

  String? _dob;
  String? _birthDistrictId;
  String? _nativeDistrictId;
  String? _currentDistrictId;
  final Set<String> _declarations = {};
  int _step = 1;
  bool _dirty = false;
  bool _hydrated = false;

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _displayNameCtrl.dispose();
    _heightCtrl.dispose();
    _instaCtrl.dispose();
    _outsideNoteCtrl.dispose();
    super.dispose();
  }

  void _hydrateFromApplication(ApplicationDashboardData data) {
    if (_hydrated || data.application == null) return;
    final app = data.application!;
    _fullNameCtrl.text = app.fullName ?? '';
    _displayNameCtrl.text = app.preferredDisplayName ?? '';
    _heightCtrl.text = app.heightCm?.toString() ?? '';
    _instaCtrl.text = app.instagramHandle ?? '';
    _outsideNoteCtrl.text = app.outsideKarnatakaNote ?? '';
    _dob = app.dateOfBirth;
    _birthDistrictId = app.birthDistrictId;
    _nativeDistrictId = app.nativeDistrictId;
    _currentDistrictId = app.currentDistrictId;
    _declarations.addAll(app.acceptedDeclarationCodes);
    _hydrated = true;
  }

  Future<bool> _saveDraft() async {
    final data = ref.read(applicationViewModelProvider).dataOrNull;
    final app = data?.application;
    if (app == null) return false;

    final payload = <String, dynamic>{
      if (_fullNameCtrl.text.trim().isNotEmpty)
        'fullName': _fullNameCtrl.text.trim(),
      if (_displayNameCtrl.text.trim().isNotEmpty)
        'preferredDisplayName': _displayNameCtrl.text.trim(),
      if (_dob != null) 'dateOfBirth': _dob,
      if (int.tryParse(_heightCtrl.text.trim()) != null)
        'heightCm': int.parse(_heightCtrl.text.trim()),
      if (_instaCtrl.text.trim().isNotEmpty)
        'instagramHandle': _instaCtrl.text.trim(),
      if (_birthDistrictId != null) 'birthDistrictId': _birthDistrictId,
      if (_nativeDistrictId != null) 'nativeDistrictId': _nativeDistrictId,
      if (_currentDistrictId != null) 'currentDistrictId': _currentDistrictId,
      if (_outsideNoteCtrl.text.trim().isNotEmpty)
        'outsideKarnatakaNote': _outsideNoteCtrl.text.trim(),
      if (_step == 3 || _declarations.isNotEmpty)
        'acceptedDeclarations': _declarations.toList(),
    };

    final ok = await ref.read(applicationViewModelProvider.notifier).saveDraft(
          eventId: data!.eventId,
          applicationId: app.id,
          patchPayload: payload,
        );
    if (!mounted) return ok;
    if (ok) {
      setState(() => _dirty = false);
      MkDialogs.showSnackBar(context, 'Application draft saved.');
    } else {
      final st = ref.read(applicationViewModelProvider);
      if (st is RecoverableErrorState<ApplicationDashboardData>) {
        MkDialogs.showSnackBar(context, st.error.message, isError: true);
      }
    }
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(applicationViewModelProvider);
    final homeData = ref.watch(homeViewModelProvider).dataOrNull;
    final data = appState.dataOrNull;
    final districts = homeData?.districts ?? const <DistrictItem>[];

    if (data != null) _hydrateFromApplication(data);

    final app = data?.application;
    final rules = data?.rules;

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await MkDialogs.confirm(
          context,
          title: 'Unsaved Changes',
          message:
              'You have unsaved edits in your application draft. Leave without saving?',
          confirmLabel: 'Discard',
          cancelLabel: 'Keep Editing',
          destructive: true,
        );
        if (discard && context.mounted) {
          setState(() => _dirty = false);
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(RoutePaths.journey);
          }
        }
      },
      child: MkScaffold(
        appBar: const MkAppBar(
          title: 'Application Draft',
          subtitle: 'Registration Details',
        ),
        safeTop: false,
        bottomBar: app != null && app.isEditable
            ? MkFrostedBottomBar(
                child: Row(
                  children: [
                    if (_step > 1) ...[
                      Expanded(
                        child: MkSecondaryButton(
                          label: 'Back',
                          onPressed: () => setState(() => _step -= 1),
                        ),
                      ),
                      const SizedBox(width: MkSpacing.sm),
                    ],
                    Expanded(
                      flex: 2,
                      child: MkPrimaryButton(
                        label: _step < 3
                            ? 'Save & Continue'
                            : 'Save Draft & Open Portfolio',
                        icon: Icons.arrow_forward_rounded,
                        isLoading: appState.isSubmitting,
                        onPressed: () async {
                          if (!(_formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          final saved = await _saveDraft();
                          if (!saved || !context.mounted) return;
                          if (_step < 3) {
                            setState(() => _step += 1);
                          } else {
                            await MkDialogs.celebrate(
                              context,
                              title: 'Profile Details Saved!',
                              badgeLabel: 'DRAFT COMPLETE',
                              message:
                                  'Your registration details and declarations are locked in. Next up: curate your 4 editorial portfolio frames.',
                              icon: Icons.auto_awesome_rounded,
                              accentColor: MkColors.softViolet,
                              buttonLabel: 'Open Portfolio',
                            );
                            if (!context.mounted) return;
                            context.pushReplacement(RoutePaths.portfolio);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              )
            : null,
        body: app == null
            ? MkEmptyState(
                title: 'Start Eligibility First',
                message:
                    'Complete the edition eligibility check to open your application draft.',
                actionLabel: 'Check Eligibility',
                onAction: () =>
                    context.pushReplacement(RoutePaths.eligibility),
              )
            : !app.isEditable
                ? MkEmptyState(
                    title: 'Draft Locked (${app.applicationState})',
                    message:
                        'Your application profile is locked. Track status or complete payment in My Journey.',
                    actionLabel: 'Return to My Journey',
                    onAction: () => context.go(RoutePaths.journey),
                  )
                : Form(
                    key: _formKey,
                    child: MkPageScroll(
                      bottomPadding: 112,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MkStepProgressBar(
                            currentStep: _step,
                            totalSteps: 3,
                            stepTitle: switch (_step) {
                              1 => 'Personal Details',
                              2 => 'Karnataka Districts',
                              _ => 'Declarations & Review',
                            },
                          ),
                          const SizedBox(height: MkSpacing.lg),
                          if (_step == 1)
                            MkStaggeredEntrance(
                              key: const ValueKey('wizard_step_1'),
                              index: 0,
                              child: MkGlassSurface(
                                variant: MkGlassVariant.pastelFrosted,
                                enableBlur: true,
                                blurSigma: 14,
                                borderRadius: BorderRadius.circular(28),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'PERSONAL INFORMATION',
                                      style: MkTypography.eyebrow,
                                    ),
                                    const SizedBox(height: MkSpacing.md),
                                    MkGlassTextField(
                                      label: 'Full Legal Name',
                                      controller: _fullNameCtrl,
                                      hintText:
                                          'As on your government photo ID',
                                      prefixIcon: Icons.person_outline_rounded,
                                      onChanged: (_) =>
                                          setState(() => _dirty = true),
                                      validator: (v) =>
                                          (v ?? '').trim().length < 2
                                              ? 'Enter full legal name.'
                                              : null,
                                    ),
                                    const SizedBox(height: MkSpacing.md),
                                    MkGlassTextField(
                                      label: 'Stage / Preferred Display Name',
                                      controller: _displayNameCtrl,
                                      hintText: 'Optional stage name',
                                      prefixIcon: Icons.badge_outlined,
                                      onChanged: (_) =>
                                          setState(() => _dirty = true),
                                    ),
                                    if (_dob != null) ...[
                                      const SizedBox(height: MkSpacing.md),
                                      MkGlassTextField(
                                        label: 'Date of Birth (Verified)',
                                        initialValue: _dob,
                                        readOnly: true,
                                        enabled: false,
                                        prefixIcon: Icons.cake_outlined,
                                      ),
                                    ],
                                    const SizedBox(height: MkSpacing.md),
                                    MkGlassTextField(
                                      label: 'Height (cm)',
                                      controller: _heightCtrl,
                                      keyboardType: TextInputType.number,
                                      prefixIcon: Icons.height_rounded,
                                      onChanged: (_) =>
                                          setState(() => _dirty = true),
                                      validator: (v) {
                                        final n =
                                            int.tryParse((v ?? '').trim());
                                        if (n == null || n < 120 || n > 230) {
                                          return 'Height must be 120–230 cm.';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: MkSpacing.md),
                                    MkGlassTextField(
                                      label: 'Instagram Handle (optional)',
                                      controller: _instaCtrl,
                                      hintText: '@ananyarao',
                                      prefixIcon: Icons.alternate_email_rounded,
                                      onChanged: (_) =>
                                          setState(() => _dirty = true),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (_step == 2)
                            MkStaggeredEntrance(
                              key: const ValueKey('wizard_step_2'),
                              index: 0,
                              child: MkGlassSurface(
                                variant: MkGlassVariant.pastelFrosted,
                                enableBlur: true,
                                blurSigma: 14,
                                borderRadius: BorderRadius.circular(28),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'KARNATAKA ORIGIN & RESIDENCE',
                                      style: MkTypography.eyebrow,
                                    ),
                                    const SizedBox(height: MkSpacing.md),
                                    _DistrictPicker(
                                      label: 'Birth District',
                                      value: _birthDistrictId,
                                      districts: districts,
                                      onChanged: (v) => setState(() {
                                        _birthDistrictId = v;
                                        _dirty = true;
                                      }),
                                    ),
                                    const SizedBox(height: MkSpacing.md),
                                    _DistrictPicker(
                                      label: 'Native District',
                                      value: _nativeDistrictId,
                                      districts: districts,
                                      onChanged: (v) => setState(() {
                                        _nativeDistrictId = v;
                                        _dirty = true;
                                      }),
                                    ),
                                    const SizedBox(height: MkSpacing.md),
                                    _DistrictPicker(
                                      label: 'Current Residence District',
                                      value: _currentDistrictId,
                                      districts: districts,
                                      onChanged: (v) => setState(() {
                                        _currentDistrictId = v;
                                        _dirty = true;
                                      }),
                                    ),
                                    const SizedBox(height: MkSpacing.md),
                                    MkGlassTextField(
                                      label:
                                          'Outside Karnataka Note (if applicable)',
                                      controller: _outsideNoteCtrl,
                                      maxLines: 2,
                                      onChanged: (_) =>
                                          setState(() => _dirty = true),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            MkStaggeredEntrance(
                              key: const ValueKey('wizard_step_3'),
                              index: 0,
                              child: MkGlassSurface(
                                variant: MkGlassVariant.pastelFrosted,
                                enableBlur: true,
                                blurSigma: 14,
                                borderRadius: BorderRadius.circular(28),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'EDITION DECLARATIONS',
                                      style: MkTypography.eyebrow,
                                    ),
                                    const SizedBox(height: MkSpacing.xs),
                                    ...(rules?.requiredDeclarations ?? const [])
                                        .map(
                                      (code) => Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: MkPastelCheckTile(
                                          value: _declarations.contains(code),
                                          label: EligibilityRulesDomain
                                              .humanDeclarationLabel(code),
                                          onChanged: (v) => setState(() {
                                            if (v) {
                                              _declarations.add(code);
                                            } else {
                                              _declarations.remove(code);
                                            }
                                            _dirty = true;
                                          }),
                                        ),
                                      ),
                                    ),
                                    const Divider(height: MkSpacing.lg),
                                    MkInfoBanner(
                                      message: (homeData?.selectedEdition
                                                  .isFreeEntry ??
                                              false)
                                          ? 'Next: Upload your 4 studio portfolio frames and government photo ID before submitting your application.'
                                          : 'Next: Upload your 4 studio portfolio frames and government photo ID before locking for payment.',
                                    ),
                                  ],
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

class _DistrictPicker extends StatelessWidget {
  const _DistrictPicker({
    required this.label,
    required this.value,
    required this.districts,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final List<DistrictItem> districts;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final validIds = districts.map((d) => d.id).toSet();
    final safeValue = value != null && validIds.contains(value) ? value : null;

    return MkDropdownField<String>(
      label: label,
      value: safeValue,
      hintText: 'Select district',
      prefixIcon: Icons.location_city_outlined,
      items: districts
          .map(
            (d) => DropdownMenuItem<String>(
              value: d.id,
              child: Text(d.name),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: (v) => v == null ? 'Please select $label.' : null,
    );
  }
}
