import '../data/models/application_models.dart';

/// Pure domain calculator mirroring `services/api/src/eligibility/eligibility.evaluator.ts`
/// for instant UX feedback without overriding backend authority.
class EligibilityRulesDomain {
  const EligibilityRulesDomain._();

  static int calculateCompletedYearsAtDate(DateTime dob, DateTime cutoff) {
    var age = cutoff.year - dob.year;
    if (cutoff.month < dob.month ||
        (cutoff.month == dob.month && cutoff.day < dob.day)) {
      age -= 1;
    }
    return age;
  }

  static List<String> previewViolations(
    EligibilityRules rules, {
    required DateTime dob,
    required int heightCm,
    required String nationalityCategory,
    required String maritalStatus,
    required String karnatakaConnection,
    required Set<String> acceptedDeclarations,
  }) {
    final codes = <String>[];
    final age = calculateCompletedYearsAtDate(dob, rules.ageCutoffDate);
    if (age < rules.ageMinYears) codes.add('AGE_BELOW_MINIMUM');
    if (age > rules.ageMaxYears) codes.add('AGE_ABOVE_MAXIMUM');
    if (heightCm < rules.minHeightCm) codes.add('HEIGHT_BELOW_MINIMUM');
    if (rules.nationalityCategories.isNotEmpty &&
        !rules.nationalityCategories.contains(nationalityCategory)) {
      codes.add('NATIONALITY_NOT_ELIGIBLE');
    }
    if (rules.maritalStatusRule.isNotEmpty &&
        maritalStatus != rules.maritalStatusRule) {
      codes.add('MARITAL_STATUS_NOT_ELIGIBLE');
    }
    if (karnatakaConnection == 'NONE') {
      codes.add('KARNATAKA_CONNECTION_REQUIRED');
    }
    for (final decl in rules.requiredDeclarations) {
      if (!acceptedDeclarations.contains(decl)) {
        codes.add('MISSING_REQUIRED_DECLARATIONS');
        break;
      }
    }
    return codes;
  }

  static String humanReasonCode(String code) {
    return switch (code) {
      'AGE_BELOW_MINIMUM' => 'Age at cutoff is below the minimum required age.',
      'AGE_ABOVE_MAXIMUM' => 'Age at cutoff exceeds the maximum allowed age.',
      'HEIGHT_BELOW_MINIMUM' => 'Height is below the minimum requirement.',
      'NATIONALITY_NOT_ELIGIBLE' =>
        'Selected nationality category is not eligible for this edition.',
      'MARITAL_STATUS_NOT_ELIGIBLE' =>
        'Marital status does not match the edition rule.',
      'KARNATAKA_CONNECTION_REQUIRED' =>
        'A valid Karnataka birth, native, residence, or domicile connection is required.',
      'KARNATAKA_DOMICILE_MANUAL_REVIEW' =>
        'Domicile evidence requires organizer manual verification.',
      'MISSING_REQUIRED_DECLARATIONS' =>
        'All edition declarations must be accepted.',
      _ => code,
    };
  }

  static String humanDeclarationLabel(String code) {
    return switch (code) {
      'ELIGIBILITY_TRUE' || 'TRUE_INFO' =>
        'I confirm all personal, age, and Karnataka origin details provided are true and verifiable.',
      'TERMS_AND_PRIVACY' || 'TERMS_ACCEPTED' =>
        'I agree to the Miss Karnataka Official Rules, Privacy Notice, and DPDP data terms.',
      'ORIGINAL_PHOTOS' =>
        'I confirm all portfolio photographs are recent, authentic, and unmanipulated.',
      _ => code.replaceAll('_', ' '),
    };
  }
}

class ChecklistStep {
  const ChecklistStep({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.completed,
    required this.isActionable,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool completed;
  final bool isActionable;
}

class ApplicationChecklistSummary {
  const ApplicationChecklistSummary({
    required this.steps,
    required this.completedCount,
    required this.totalCount,
    required this.progress,
    required this.readyToSubmit,
  });

  final List<ChecklistStep> steps;
  final int completedCount;
  final int totalCount;
  final double progress;
  final bool readyToSubmit;

  static ApplicationChecklistSummary build(
    ApplicationModel? app,
    EligibilityRules? rules,
  ) {
    if (app == null) {
      return const ApplicationChecklistSummary(
        steps: [
          ChecklistStep(
            id: 'eligibility',
            title: 'Eligibility Check',
            subtitle: 'Verify edition rules before starting your draft',
            completed: false,
            isActionable: true,
          ),
          ChecklistStep(
            id: 'profile',
            title: 'Personal & District Details',
            subtitle: 'Full name, DOB, height, and Karnataka district links',
            completed: false,
            isActionable: false,
          ),
          ChecklistStep(
            id: 'portfolio',
            title: 'Portfolio Studio (4 Photos)',
            subtitle: 'Close-up, Mid-length, Full-length, and No-makeup frames',
            completed: false,
            isActionable: false,
          ),
          ChecklistStep(
            id: 'documents',
            title: 'Identity Document',
            subtitle: 'Encrypted government photo ID verification',
            completed: false,
            isActionable: false,
          ),
          ChecklistStep(
            id: 'payment',
            title: 'Registration Payment',
            subtitle: 'Official Razorpay INR checkout & receipt',
            completed: false,
            isActionable: false,
          ),
        ],
        completedCount: 0,
        totalCount: 5,
        progress: 0,
        readyToSubmit: false,
      );
    }

    final eligibilityDone = app.eligibilityState == 'PASSED';
    final profileDone = (app.fullName?.isNotEmpty ?? false) &&
        app.dateOfBirth != null &&
        app.heightCm != null &&
        app.birthDistrictId != null &&
        app.nativeDistrictId != null &&
        app.currentDistrictId != null;

    final requiredDecls = rules?.requiredDeclarations ?? const <String>[];
    final declsDone = requiredDecls.isEmpty ||
        requiredDecls.every(app.acceptedDeclarationCodes.contains);

    final portfolioDone = AssetSlotType.portfolioSlots.every(
      (slot) => app.assetForSlot(slot)?.isReadyForSubmission == true,
    );
    final idDone = app
            .assetForSlot(AssetSlotType.identityDocument)
            ?.isReadyForSubmission ==
        true;
    final paymentDone = app.isSubmitted;

    final steps = [
      ChecklistStep(
        id: 'eligibility',
        title: 'Eligibility Verified',
        subtitle: eligibilityDone
            ? 'Passed edition criteria'
            : 'Status: ${app.eligibilityState}',
        completed: eligibilityDone,
        isActionable: !eligibilityDone,
      ),
      ChecklistStep(
        id: 'profile',
        title: 'Personal & District Profile',
        subtitle: profileDone && declsDone
            ? 'All required fields & declarations saved'
            : 'Complete name, height, and 3 Karnataka district fields',
        completed: profileDone && declsDone,
        isActionable: app.isEditable,
      ),
      ChecklistStep(
        id: 'portfolio',
        title: 'Portfolio Studio (4 Slots)',
        subtitle: portfolioDone
            ? 'All 4 portfolio photos validated'
            : 'Upload & validate Close-up, Mid, Full, and Natural frames',
        completed: portfolioDone,
        isActionable: app.isEditable ||
            app.assets.any((a) => a.slot.isPortfolioSlot && a.needsReupload),
      ),
      ChecklistStep(
        id: 'documents',
        title: 'Identity Document',
        subtitle: idDone
            ? 'ID uploaded & validated for verification'
            : 'Upload government photo ID (AES-256 encrypted)',
        completed: idDone,
        isActionable: app.isEditable ||
            app.assetForSlot(AssetSlotType.identityDocument)?.needsReupload ==
                true,
      ),
      ChecklistStep(
        id: 'payment',
        title: 'Submission & Payment',
        subtitle: paymentDone
            ? 'Submitted${app.contestantCode != null ? ' • ${app.contestantCode}' : ''}'
            : app.isPaymentRequired
                ? 'Locked for payment — complete checkout'
                : 'Lock application and complete registration fee',
        completed: paymentDone,
        isActionable: app.isPaymentRequired ||
            (app.isEditable &&
                profileDone &&
                declsDone &&
                portfolioDone &&
                idDone),
      ),
    ];

    final completedCount = steps.where((s) => s.completed).length;
    return ApplicationChecklistSummary(
      steps: steps,
      completedCount: completedCount,
      totalCount: steps.length,
      progress: completedCount / steps.length,
      readyToSubmit:
          app.isEditable && profileDone && declsDone && portfolioDone && idDone,
    );
  }
}
