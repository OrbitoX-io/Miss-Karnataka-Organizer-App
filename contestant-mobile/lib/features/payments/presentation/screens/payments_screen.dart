import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/router/route_paths.dart';
// import '../../../../core/authentication/auth_provider.dart'; // Razorpay disabled
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_app_bar.dart';
import '../../../../core/design_system/components/mk_buttons.dart';
import '../../../../core/design_system/components/mk_dialogs.dart';
import '../../../../core/design_system/components/mk_layout.dart';
import '../../../../core/design_system/components/mk_luminous_surfaces.dart';
import '../../../../core/design_system/components/mk_media_preview.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_state_views.dart';
import '../../../../core/design_system/components/mk_status_badge.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_shadows.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../../../core/state/async_state.dart';
import '../../../application/presentation/view_models/application_view_model.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../view_models/payments_view_model.dart';

class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  final _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initOrderIfNeeded());
  }

  Future<void> _initOrderIfNeeded() async {
    final appData = ref.read(applicationViewModelProvider).dataOrNull;
    final app = appData?.application;
    final edition = ref.read(homeViewModelProvider).dataOrNull?.selectedEdition;
    final isFreeEdition =
        (edition?.isFreeEntry ?? false) || (appData?.isFreeEdition ?? false);
    if (app != null && app.isPaymentRequired && !isFreeEdition) {
      await ref.read(paymentsViewModelProvider.notifier).prepareOrder(
            eventId: appData!.eventId,
            applicationId: app.id,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appData = ref.watch(applicationViewModelProvider).dataOrNull;
    final app = appData?.application;
    final homeData = ref.watch(homeViewModelProvider).dataOrNull;
    final selectedEdition = homeData?.selectedEdition;
    // final editionTitle = selectedEdition?.title ?? 'Miss Karnataka'; // Razorpay disabled
    final isFreeEdition = (selectedEdition?.isFreeEntry ?? false) ||
        (appData?.isFreeEdition ?? false);
    final payState = ref.watch(paymentsViewModelProvider);
    final payData = payState.dataOrNull;
    // final auth = ref.watch(authProvider); // Razorpay disabled

    return MkScaffold(
      safeTop: false,
      appBar: const MkAppBar(
        title: 'Registration Payment',
        subtitle: 'INR Checkout',
      ),
      body: app == null
          ? MkEmptyState(
              title: 'No Active Application',
              message:
                  'Complete your application draft and media uploads before initiating payment.',
              actionLabel: 'Go to My Journey',
              onAction: () => context.go(RoutePaths.journey),
            )
          : MkPageScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MkStaggeredEntrance(
                    index: 0,
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            MkColors.deepRoyalPlum,
                            MkColors.primaryInk,
                          ],
                        ),
                        borderRadius: MkRadii.organicTopLeft,
                        boxShadow: MkShadows.pastelLifted,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AUTHORITATIVE SERVER CHECKOUT',
                            style: MkTypography.eyebrow.copyWith(
                              color: MkColors.champagne,
                              letterSpacing: 1.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isFreeEdition
                                ? '₹0.00 (Free Entry)'
                                : payData?.authoritativeAmountPaise != null
                                    ? _inrFormat.format(
                                        payData!.authoritativeAmountPaise! /
                                            100.0,
                                      )
                                    : (selectedEdition?.formattedFeeLabel ??
                                        'Fee Locked on Server'),
                            style: MkTypography.heroDisplay.copyWith(
                              color: MkColors.ivory,
                              fontSize: 32,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isFreeEdition
                                ? 'Registration fee is waived (₹0) for this edition. Submitting your completed application assigns your contestant code immediately.'
                                : payData?.authoritativeAmountPaise != null
                                    ? 'Total registration fee in INR (inclusive of applicable edition tax rules). Final payment state is verified exclusively by Miss Karnataka servers.'
                                    : 'Exact INR registration fee and applicable GST are fetched directly from the edition’s active fee version when your payment order is prepared.',
                            style: MkTypography.body.copyWith(
                              color: MkColors.inkOnDarkMuted,
                            ),
                          ),
                          const SizedBox(height: MkSpacing.sm),
                          MkStatusBadge(
                            label: app.isSubmitted
                                ? (isFreeEdition
                                    ? 'SUBMITTED · FEE WAIVED'
                                    : 'CAPTURED & SUBMITTED')
                                : (payData?.status?.state ??
                                        app.applicationState)
                                    .replaceAll('_', ' '),
                            tone: app.isSubmitted || payData?.isCaptured == true
                                ? MkBadgeTone.success
                                : payData?.status?.isFailed == true
                                    ? MkBadgeTone.error
                                    : MkBadgeTone.gold,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: MkSpacing.md),
                  if (payState is RecoverableErrorState<PaymentFlowData>)
                    Padding(
                      padding: const EdgeInsets.only(bottom: MkSpacing.md),
                      child: MkGlassSurface(
                        variant: MkGlassVariant.pastelFrosted,
                        enableBlur: true,
                        borderRadius: BorderRadius.circular(20),
                        padding: const EdgeInsets.all(18),
                        borderColor: MkColors.error.withValues(alpha: 0.45),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              payState.error.message,
                              style: MkTypography.body.copyWith(
                                color: MkColors.error,
                              ),
                            ),
                            if (payState.error.requestId != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Ref: ${payState.error.requestId}',
                                  style: MkTypography.caption,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (app.isEditable) ...[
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
                              isFreeEdition
                                  ? 'No Payment Required'
                                  : 'Application Not Yet Locked',
                              style: MkTypography.cardTitle,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isFreeEdition
                                  ? 'Complete your profile, 4 portfolio photos, and ID document in My Journey, then submit directly without payment.'
                                  : 'Please complete all checklist steps in My Journey and lock your application before initiating payment.',
                              style: MkTypography.body.copyWith(
                                color: MkColors.secondaryInk,
                              ),
                            ),
                            const SizedBox(height: MkSpacing.md),
                            MkPrimaryButton(
                              label: isFreeEdition
                                  ? 'Complete & Submit in My Journey'
                                  : 'Review & Lock in My Journey',
                              onPressed: () => context.go(RoutePaths.journey),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else if (app.isPaymentRequired && isFreeEdition) ...[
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
                              'Fee Waived — Ready to Submit',
                              style: MkTypography.cardTitle,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'The organizer set this edition’s registration fee to ₹0. Submit now to receive your contestant code without payment.',
                              style: MkTypography.body.copyWith(
                                color: MkColors.secondaryInk,
                              ),
                            ),
                            const SizedBox(height: MkSpacing.md),
                            MkPrimaryButton(
                              label: 'Complete Free Submission',
                              icon: Icons.check_circle_outline_rounded,
                              isLoading: ref
                                  .watch(applicationViewModelProvider)
                                  .isSubmitting,
                              onPressed: () async {
                                final ok = await ref
                                    .read(applicationViewModelProvider.notifier)
                                    .submitForPayment(
                                      eventId: appData!.eventId,
                                      applicationId: app.id,
                                    );
                                if (!context.mounted) return;
                                if (ok) {
                                  final latestApp = ref
                                      .read(applicationViewModelProvider)
                                      .dataOrNull
                                      ?.application;
                                  final code =
                                      latestApp?.contestantCode?.trim();
                                  await MkDialogs.celebrate(
                                    context,
                                    title: 'Application Submitted!',
                                    badgeLabel: code != null && code.isNotEmpty
                                        ? 'ENTRY · $code'
                                        : 'FEE WAIVER ENTRY',
                                    message:
                                        'Your Miss Karnataka entry has been submitted without payment and your contestant code has been issued.',
                                    icon: Icons.workspace_premium_rounded,
                                    accentColor: MkColors.champagne,
                                    buttonLabel: 'View My Journey',
                                  );
                                  if (context.mounted) {
                                    context.go(RoutePaths.journey);
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else if (app.isPaymentRequired &&
                      payData?.isCaptured != true) ...[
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
                              'RAZORPAY ORDER DETAILS',
                              style: MkTypography.eyebrow,
                            ),
                            const SizedBox(height: MkSpacing.sm),
                            _kvRow(
                              'Order ID',
                              payData?.order?.providerOrderId ?? 'Preparing...',
                            ),
                            _kvRow('Currency', payData?.currency ?? 'INR'),
                            _kvRow(
                              'Status',
                              (payData?.status?.state ?? 'READY')
                                  .replaceAll('_', ' '),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: MkSpacing.md),
                    /* Razorpay checkout disabled — payments not required.
                    MkPrimaryButton(
                      label: payData?.status?.isFailed == true
                          ? 'Retry Razorpay Payment'
                          : 'Pay with Razorpay',
                      icon: Icons.lock_outline_rounded,
                      isLoading: payState.isSubmitting,
                      onPressed: () async {
                        final ok = await ref
                            .read(paymentsViewModelProvider.notifier)
                            .launchAndVerifyCheckout(
                              eventId: appData!.eventId,
                              applicationId: app.id,
                              editionTitle: editionTitle,
                              prefillContact: auth.phoneNumber,
                              prefillEmail: auth.email,
                            );
                        if (!context.mounted) return;
                        if (ok) {
                          await ref
                              .read(applicationViewModelProvider.notifier)
                              .loadForEvent(
                                appData.eventId,
                                isAuthenticated: true,
                              );
                          if (!context.mounted) return;
                          final latestApp = ref
                              .read(applicationViewModelProvider)
                              .dataOrNull
                              ?.application;
                          final code = latestApp?.contestantCode?.trim();
                          await MkDialogs.celebrate(
                            context,
                            title: 'Registration Confirmed!',
                            badgeLabel: code != null && code.isNotEmpty
                                ? 'ENTRY · $code'
                                : 'PAYMENT VERIFIED',
                            message:
                                'Your registration payment was verified and your Miss Karnataka contestant code has been issued.',
                            icon: Icons.verified_rounded,
                            accentColor: MkColors.success,
                            buttonLabel: 'View My Journey',
                          );
                          if (context.mounted) {
                            context.go(RoutePaths.journey);
                          }
                        }
                      },
                    ),
                    */
                    MkGlassSurface(
                      variant: MkGlassVariant.pastelFrosted,
                      enableBlur: true,
                      borderRadius: BorderRadius.circular(20),
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Online payment checkout is not required in this app build. Please contact the organizer if payment assistance is needed.',
                        style: MkTypography.body.copyWith(
                          color: MkColors.secondaryInk,
                        ),
                      ),
                    ),
                    if (payData?.order != null) ...[
                      const SizedBox(height: MkSpacing.sm),
                      MkSecondaryButton(
                        label: 'Refresh Server Payment Status',
                        icon: Icons.refresh_rounded,
                        onPressed: payState.isSubmitting
                            ? null
                            : () => ref
                                .read(paymentsViewModelProvider.notifier)
                                .refreshStatus(payData!.order!.paymentId),
                      ),
                    ],
                  ] else if (app.isSubmitted ||
                      payData?.isCaptured == true) ...[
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
                            Row(
                              children: [
                                const Icon(
                                  Icons.receipt_long_outlined,
                                  color: MkColors.success,
                                ),
                                const SizedBox(width: MkSpacing.xs),
                                Text(
                                  isFreeEdition && payData?.status?.id == null
                                      ? 'Free Edition Submission Confirmed'
                                      : 'Official Payment Receipt',
                                  style: MkTypography.cardTitle,
                                ),
                              ],
                            ),
                            const SizedBox(height: MkSpacing.sm),
                            _kvRow(
                              'Contestant Code',
                              app.contestantCode ?? 'Allocated',
                            ),
                            if (payData?.status?.receipt != null)
                              _kvRow(
                                'Receipt Number',
                                payData!.status!.receipt!.receiptNumber,
                              ),
                            const SizedBox(height: MkSpacing.md),
                            if (payData?.status?.id != null)
                              MkPrimaryButton(
                                label: 'Fetch Official PDF Receipt',
                                icon: Icons.picture_as_pdf_outlined,
                                onPressed: () async {
                                  final bytes = await ref
                                      .read(paymentsViewModelProvider.notifier)
                                      .fetchReceipt(payData!.status!.id);
                                  if (!context.mounted) return;
                                  if (bytes != null && bytes.isNotEmpty) {
                                    await MkPastelMediaPreview.show(
                                      context,
                                      title: 'Official Payment Receipt',
                                      eyebrow: 'VERIFIED RECEIPT PDF',
                                      subtitle:
                                          payData.status?.receipt?.receiptNumber,
                                      bytes: bytes,
                                    );
                                  } else {
                                    MkDialogs.showSnackBar(
                                      context,
                                      'Receipt is still being generated by worker. Try again shortly.',
                                      isError: true,
                                    );
                                  }
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _kvRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: MkTypography.caption),
          const Spacer(),
          Text(
            value,
            style:
                MkTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
