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
      'ELIGIBILITY_TRUE' ||
      'TRUE_INFO' =>
        'I confirm all personal, age, and Karnataka origin details provided are true and verifiable.',
      'TERMS_AND_PRIVACY' ||
      'TERMS_ACCEPTED' =>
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

  int get activeStepNumber {
    final idx = steps.indexWhere((s) => !s.completed);
    return idx == -1 ? totalCount : idx + 1;
  }

  ChecklistStep? get currentStep {
    for (final s in steps) {
      if (!s.completed) return s;
    }
    return null;
  }

  static String _formatFee(int totalPaise) {
    final rupees = totalPaise / 100.0;
    return totalPaise % 100 == 0
        ? '₹${rupees.toStringAsFixed(0)}'
        : '₹${rupees.toStringAsFixed(2)}';
  }

  static ApplicationChecklistSummary build(
    ApplicationModel? app,
    EligibilityRules? rules, {
    int? activeFeeTotalPaise,
  }) {
    final isFreeEdition = activeFeeTotalPaise == 0;
    final feePrefix = activeFeeTotalPaise != null && activeFeeTotalPaise > 0
        ? '${_formatFee(activeFeeTotalPaise)} • '
        : '';

    if (app == null) {
      return ApplicationChecklistSummary(
        steps: [
          const ChecklistStep(
            id: 'eligibility',
            title: 'Eligibility Check',
            subtitle: 'Verify edition rules before starting your draft',
            completed: false,
            isActionable: true,
          ),
          const ChecklistStep(
            id: 'profile',
            title: 'Personal & District Details',
            subtitle: 'Full name, DOB, height, and Karnataka district links',
            completed: false,
            isActionable: false,
          ),
          const ChecklistStep(
            id: 'portfolio',
            title: 'Portfolio Studio (4 Photos)',
            subtitle: 'Close-up, Mid-length, Full-length, and No-makeup frames',
            completed: false,
            isActionable: false,
          ),
          const ChecklistStep(
            id: 'documents',
            title: 'KYC Details',
            subtitle:
                'KYC (identity document verification) — AES-256 encrypted',
            completed: false,
            isActionable: false,
          ),
          ChecklistStep(
            id: 'payment',
            title: isFreeEdition ? 'Final Submission' : 'Registration Payment',
            subtitle: isFreeEdition
                ? 'Registration fee waived (₹0) — direct submission'
                : '${feePrefix}Official Razorpay INR checkout & receipt',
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
        title: 'KYC Details',
        subtitle: idDone
            ? 'KYC submitted & validated for organizer review'
            : 'Complete your KYC (AES-256 encrypted)',
        completed: idDone,
        isActionable: app.isEditable ||
            app.assetForSlot(AssetSlotType.identityDocument)?.needsReupload ==
                true,
      ),
      ChecklistStep(
        id: 'payment',
        title:
            isFreeEdition ? 'Final Submission (Free)' : 'Submission & Payment',
        subtitle: paymentDone
            ? '${isFreeEdition ? 'Submitted (Free Entry)' : 'Submitted'}${app.contestantCode != null ? ' • ${app.contestantCode}' : ''}'
            : app.isPaymentRequired
                ? (isFreeEdition
                    ? 'Locked — fee waived (₹0), tap to submit'
                    : '${feePrefix}Locked for payment — complete checkout')
                : isFreeEdition
                    ? 'Registration fee waived (₹0) — lock & submit directly'
                    : '${feePrefix}Lock application and complete registration fee',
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

enum ReviewStageStatus {
  completed,
  inProgress,
  actionRequired,
  rejected,
  pending,
}

class ReviewStageStep {
  const ReviewStageStep({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  final String id;
  final String title;
  final String subtitle;
  final ReviewStageStatus status;
}

class ReviewPipelineSummary {
  const ReviewPipelineSummary({required this.steps});

  final List<ReviewStageStep> steps;

  static ReviewPipelineSummary build(ApplicationModel app) {
    final portfolioAssets = AssetSlotType.portfolioSlots
        .map(app.assetForSlot)
        .whereType<ApplicationAssetModel>()
        .toList();
    final approvedCount =
        portfolioAssets.where((a) => a.reviewState == 'APPROVED').length;
    final reuploadCount = portfolioAssets.where((a) => a.needsReupload).length;
    final rejectedCount =
        portfolioAssets.where((a) => a.reviewState == 'REJECTED').length;

    final submissionStatus = app.isSubmitted
        ? ReviewStageStatus.completed
        : app.isWithdrawnOrRequested
            ? ReviewStageStatus.rejected
            : ReviewStageStatus.inProgress;
    final submissionSubtitle = app.isSubmitted
        ? 'Submitted${app.contestantCode != null ? ' • ${app.contestantCode}' : ''}'
        : app.isPaymentRequired
            ? 'Locked • awaiting final submission'
            : 'Draft in progress';

    final idStatus = switch (app.identityVerificationState) {
      'VERIFIED' => ReviewStageStatus.completed,
      'REUPLOAD_REQUESTED' => ReviewStageStatus.actionRequired,
      'REJECTED' => ReviewStageStatus.rejected,
      'PENDING_REVIEW' || 'UNDER_REVIEW' => ReviewStageStatus.inProgress,
      _ => app.isSubmitted
          ? ReviewStageStatus.inProgress
          : ReviewStageStatus.pending,
    };
    final idSubtitle = switch (app.identityVerificationState) {
      'VERIFIED' => 'KYC Verified by organizer',
      'UNDER_REVIEW' => 'Your KYC is currently under review',
      'REUPLOAD_REQUESTED' => 'Action Required — Update Your KYC',
      'REJECTED' => 'KYC Not Approved',
      'PENDING_REVIEW' => 'KYC Submitted — Pending Review',
      _ => 'Complete your KYC in My KYC Vault',
    };

    final portfolioStatus = reuploadCount > 0
        ? ReviewStageStatus.actionRequired
        : rejectedCount > 0
            ? ReviewStageStatus.rejected
            : approvedCount == AssetSlotType.portfolioSlots.length
                ? ReviewStageStatus.completed
                : (app.isSubmitted ||
                        approvedCount > 0 ||
                        app.reviewState == 'IN_REVIEW')
                    ? ReviewStageStatus.inProgress
                    : ReviewStageStatus.pending;
    final portfolioSubtitle = reuploadCount > 0
        ? 'Re-upload requested on $reuploadCount portfolio frame(s)'
        : rejectedCount > 0
            ? 'One or more portfolio frames were not approved'
            : approvedCount == AssetSlotType.portfolioSlots.length
                ? 'All 4 portfolio frames approved'
                : app.isSubmitted
                    ? '$approvedCount/4 portfolio frames approved'
                    : 'Starts after application submission';

    final overallStatus = switch (app.reviewState) {
      'VERIFIED' => ReviewStageStatus.completed,
      'ACTION_REQUIRED' => ReviewStageStatus.actionRequired,
      'NOT_APPROVED' => ReviewStageStatus.rejected,
      'IN_REVIEW' => ReviewStageStatus.inProgress,
      _ => ReviewStageStatus.pending,
    };
    final overallSubtitle = switch (app.reviewState) {
      'VERIFIED' => 'Application fully verified by organizer',
      'ACTION_REQUIRED' => 'Action needed on flagged media or profile details',
      'NOT_APPROVED' => 'Application was not approved',
      'IN_REVIEW' => 'Organizer review is currently in progress',
      _ => 'Awaits completion of ID & 4-frame portfolio review',
    };

    final hasFinal = app.finalOutcome != null && app.finalOutcome != 'NONE';
    final selectionStatus = hasFinal
        ? ((app.finalOutcome == 'ELIMINATED' ||
                app.finalOutcome == 'NOT_SELECTED')
            ? ReviewStageStatus.rejected
            : ReviewStageStatus.completed)
        : app.currentSelectionResult != null
            ? ReviewStageStatus.inProgress
            : ReviewStageStatus.pending;
    final selectionSubtitle = hasFinal
        ? 'Final outcome: ${_humanEnum(app.finalOutcome!)}'
        : app.currentSelectionResult != null
            ? 'Latest round status: ${_humanEnum(app.currentSelectionResult!)}'
            : 'Audition & shortlisting decisions appear here';

    return ReviewPipelineSummary(
      steps: [
        ReviewStageStep(
          id: 'submitted',
          title: 'Application Submitted',
          subtitle: submissionSubtitle,
          status: submissionStatus,
        ),
        ReviewStageStep(
          id: 'identity',
          title: 'KYC Verification',
          subtitle: idSubtitle,
          status: idStatus,
        ),
        ReviewStageStep(
          id: 'portfolio',
          title: 'Portfolio Review (4 Photos)',
          subtitle: portfolioSubtitle,
          status: portfolioStatus,
        ),
        ReviewStageStep(
          id: 'overall',
          title: 'Overall Verification',
          subtitle: overallSubtitle,
          status: overallStatus,
        ),
        ReviewStageStep(
          id: 'selection',
          title: 'Selection & Final Outcome',
          subtitle: selectionSubtitle,
          status: selectionStatus,
        ),
      ],
    );
  }
}

class HumanizedTimelineEvent {
  const HumanizedTimelineEvent({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final ReviewStageStatus status;
  final DateTime createdAt;

  static const _slotLabels = <String, String>{
    'CLOSE_UP': 'Close-up Portrait',
    'MID_LENGTH': 'Mid-length Portrait',
    'FULL_LENGTH': 'Full-length Frame',
    'NO_MAKEUP': 'No-Makeup Natural',
    'IDENTITY_DOCUMENT': 'KYC Document',
  };

  static List<HumanizedTimelineEvent> normalize(
    List<TimelineMilestone> raw,
  ) {
    final sorted = [...raw]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final seenMediaSlots = <String>{};
    final result = <HumanizedTimelineEvent>[];

    for (final t in sorted) {
      final detectedSlotKey = _detectSlotKey(t.publicMessage);
      if (t.dimension == 'MEDIA' &&
          t.toState == 'AVAILABLE_FOR_REVIEW' &&
          detectedSlotKey != null) {
        if (!seenMediaSlots.add(detectedSlotKey)) {
          continue;
        }
      }

      result.add(
        HumanizedTimelineEvent(
          id: t.id,
          title: _resolveTitle(t, detectedSlotKey),
          subtitle: _humanizeMessage(t),
          badgeLabel: _badgeLabel(t.dimension),
          status: _resolveStatus(t),
          createdAt: t.createdAt,
        ),
      );
    }
    return result;
  }

  static String? _detectSlotKey(String? message) {
    if (message == null) return null;
    for (final key in _slotLabels.keys) {
      if (message.contains(key)) return key;
    }
    return null;
  }

  static String _resolveTitle(TimelineMilestone t, String? slotKey) {
    final slotLabel = slotKey != null ? _slotLabels[slotKey] : null;
    return switch ((t.dimension, t.toState)) {
      ('APPLICATION', 'DRAFT') => 'Application Draft Started',
      ('APPLICATION', 'ELIGIBILITY_REVIEW_REQUIRED') =>
        'Eligibility Under Review',
      ('APPLICATION', 'PAYMENT_REQUIRED') => 'Application Locked',
      ('APPLICATION', 'SUBMITTED') => 'Application Submitted',
      ('APPLICATION', 'WITHDRAWN') => 'Application Withdrawn',
      ('APPLICATION', 'WITHDRAWAL_REQUESTED') => 'Withdrawal Requested',
      ('PAYMENT', 'CAPTURED') => 'Registration Fee Confirmed',
      ('MEDIA', 'AVAILABLE_FOR_REVIEW') =>
        slotLabel != null ? '$slotLabel Validated' : 'Media Validated',
      ('MEDIA', 'REJECTED') =>
        slotLabel != null ? '$slotLabel Rejected' : 'Media Validation Failed',
      ('IDENTITY', 'VERIFIED') => 'KYC Verified',
      ('IDENTITY', 'UNDER_REVIEW') => 'Your KYC is currently under review',
      ('IDENTITY', 'PENDING_REVIEW') => 'KYC Submitted — Pending Review',
      ('IDENTITY', 'REUPLOAD_REQUESTED') => 'Action Required — Update Your KYC',
      ('IDENTITY', 'REJECTED') => 'KYC Not Approved',
      ('REVIEW', 'APPROVED') =>
        slotLabel != null ? '$slotLabel Approved' : 'Photo Approved',
      ('REVIEW', 'REUPLOAD_REQUESTED') => slotLabel != null
          ? '$slotLabel Re-Upload Requested'
          : 'Media Re-Upload Requested',
      ('REVIEW', 'REJECTED') =>
        slotLabel != null ? '$slotLabel Rejected' : 'Media Not Approved',
      ('REVIEW', 'IN_REVIEW') => 'Organizer Review Started',
      ('REVIEW', 'ACTION_REQUIRED') => 'Organizer Action Requested',
      ('REVIEW', 'VERIFIED') => 'Application Verified',
      ('REVIEW', 'NOT_APPROVED') => 'Application Not Approved',
      _ when t.dimension == 'SELECTION' => _formatSelectionTitle(t.toState),
      _ => _humanEnum(t.toState),
    };
  }

  static String _formatSelectionTitle(String raw) {
    final parts = raw.split(':');
    if (parts.length == 2) {
      return '${_humanEnum(parts[0])} • ${_humanEnum(parts[1])}';
    }
    return _humanEnum(raw);
  }

  static String _humanizeMessage(TimelineMilestone t) {
    var msg = (t.publicMessage ?? '').trim();
    if (msg.isEmpty) {
      return '${_badgeLabel(t.dimension)} updated to ${_humanEnum(t.toState)}.';
    }
    _slotLabels.forEach((key, label) {
      msg = msg.replaceAll(key, label);
    });
    const enumReplacements = <String, String>{
      'ACTION_REQUIRED': 'action required',
      'IN_REVIEW': 'in review',
      'NOT_APPROVED': 'not approved',
      'REUPLOAD_REQUESTED': 're-upload requested',
      'AVAILABLE_FOR_REVIEW': 'ready for review',
      ' marked APPROVED.': ' approved.',
      ' marked REJECTED.': ' rejected.',
    };
    enumReplacements.forEach((key, val) {
      msg = msg.replaceAll(key, val);
    });
    return msg;
  }

  static String _badgeLabel(String dimension) {
    return switch (dimension) {
      'APPLICATION' => 'STAGE',
      'MEDIA' => 'UPLOAD',
      'IDENTITY' => 'ID CHECK',
      'REVIEW' => 'REVIEW',
      'PAYMENT' => 'PAYMENT',
      'SELECTION' => 'SELECTION',
      _ => dimension,
    };
  }

  static ReviewStageStatus _resolveStatus(TimelineMilestone t) {
    final s = t.toState;
    if (s == 'SUBMITTED' ||
        s == 'CAPTURED' ||
        s == 'VERIFIED' ||
        s == 'APPROVED' ||
        s == 'AVAILABLE_FOR_REVIEW' ||
        s.endsWith(':SHORTLISTED') ||
        s.endsWith(':SELECTED') ||
        s.endsWith(':FINALIST') ||
        s.endsWith(':WINNER')) {
      return ReviewStageStatus.completed;
    }
    if (s == 'REUPLOAD_REQUESTED' ||
        s == 'ACTION_REQUIRED' ||
        s == 'ELIGIBILITY_REVIEW_REQUIRED' ||
        s == 'PAYMENT_REQUIRED') {
      return ReviewStageStatus.actionRequired;
    }
    if (s == 'REJECTED' ||
        s == 'NOT_APPROVED' ||
        s == 'WITHDRAWN' ||
        s.endsWith(':ELIMINATED') ||
        s.endsWith(':NOT_SELECTED')) {
      return ReviewStageStatus.rejected;
    }
    return ReviewStageStatus.inProgress;
  }
}

String _humanEnum(String raw) {
  final words = raw
      .split('_')
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}');
  return words.join(' ');
}
