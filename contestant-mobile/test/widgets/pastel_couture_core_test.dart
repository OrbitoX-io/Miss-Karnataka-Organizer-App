import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:miss_karnataka_contestant/app/theme/app_theme.dart';
import 'package:miss_karnataka_contestant/core/design_system/animations/mk_page_transitions.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_bottom_nav.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_dialogs.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_floating_background.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_luminous_surfaces.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_media_preview.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_pastel_dialogs.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_scaffold.dart';
import 'package:miss_karnataka_contestant/core/design_system/components/mk_text_field.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_spacing.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
  });

  testWidgets('MkScaffold renders MkFloatingBackground and MkFloatingBottomNav',
      (tester) async {
    var tappedIndex = -1;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: MkScaffold(
            currentTabIndex: 2,
            showBottomNav: true,
            onTabTap: (i) => tappedIndex = i,
            destinations: const [
              MkNavDestination(
                label: 'Home',
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
              ),
              MkNavDestination(
                label: 'Journey',
                icon: Icons.route_outlined,
                selectedIcon: Icons.route_rounded,
              ),
              MkNavDestination(
                label: 'Events',
                icon: Icons.calendar_month_outlined,
                selectedIcon: Icons.calendar_month_rounded,
              ),
              MkNavDestination(
                label: 'Alerts',
                icon: Icons.notifications_none_rounded,
                selectedIcon: Icons.notifications_rounded,
                badgeCount: 3,
              ),
            ],
            body: Center(
              child: MkGlassSurface(
                variant: MkGlassVariant.pastelFrosted,
                enableBlur: true,
                borderRadius: MkRadii.organicTopLeft,
                child: const Text('Pastel Surface'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MkFloatingBackground), findsOneWidget);
    expect(find.byType(MkFloatingBottomNav), findsOneWidget);
    expect(find.text('Pastel Surface'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pump();
    expect(tappedIndex, 3);
  });

  testWidgets(
      'MkPastelDialog, MkCelebrationDialog, MkPastelToast, MkPastelTicket render cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const MkPastelTicket(
                      eventTitle: 'Bengaluru City Auditions',
                      date: '15 MAR',
                      venue: 'Palace Grounds',
                      ticketId: 'MK27-042',
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => MkPastelDialog.confirm(
                        context,
                        title: 'Sign Out?',
                        message: 'Confirm sign out.',
                        destructive: true,
                      ),
                      child: const Text('Open Confirm'),
                    ),
                    ElevatedButton(
                      onPressed: () => MkCelebrationDialog.show(
                        context,
                        title: 'Shortlisted!',
                        message: 'Welcome to the finale.',
                      ),
                      child: const Text('Open Celebrate'),
                    ),
                    ElevatedButton(
                      onPressed: () => MkPastelToast.show(
                        context,
                        message: 'Saved changes',
                        duration: const Duration(milliseconds: 50),
                      ),
                      child: const Text('Show Toast'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Bengaluru City Auditions'), findsOneWidget);
    expect(find.text('CONFIRMED'), findsOneWidget);

    await tester.tap(find.text('Open Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Sign Out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Celebrate'));
    await tester.pumpAndSettle();
    expect(find.text('Shortlisted!'), findsOneWidget);
    await tester.tap(find.text('Wonderful!'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Show Toast'));
    await tester.pump();
    expect(find.text('Saved changes'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets(
      'MkDialogs, MkPastelMediaPreview, MkPastelCheckTile, and MkDropdownField work cleanly',
      (tester) async {
    bool? confirmOutcome;
    var checked = false;
    var dropdownValue = 'AADHAAR';

    final pngBytes = Uint8List.fromList(const [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
      0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
      0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
      0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
    ]);
    final pdfBytes = Uint8List.fromList(
      const [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34],
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: StatefulBuilder(
            builder: (ctx, setState) => Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    MkDropdownField<String>(
                      label: 'ID Type',
                      value: dropdownValue,
                      items: const [
                        DropdownMenuItem(
                          value: 'AADHAAR',
                          child: Text('Aadhaar'),
                        ),
                        DropdownMenuItem(
                          value: 'PASSPORT',
                          child: Text('Passport'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => dropdownValue = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    MkPastelCheckTile(
                      value: checked,
                      label: 'Consent to encrypted KYC storage',
                      onChanged: (v) => setState(() => checked = v),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () async {
                        confirmOutcome = await MkDialogs.confirm(
                          ctx,
                          title: 'Replace Verified KYC?',
                          message: 'Proceed with upload?',
                          confirmLabel: 'Proceed',
                        );
                      },
                      child: const Text('Trigger Confirm'),
                    ),
                    ElevatedButton(
                      onPressed: () => MkDialogs.showSheet<void>(
                        ctx,
                        eyebrow: 'UPLOAD',
                        title: 'Select Source',
                        child: const Text('Sheet Body'),
                      ),
                      child: const Text('Trigger Sheet'),
                    ),
                    ElevatedButton(
                      onPressed: () => MkDialogs.showSnackBar(
                        ctx,
                        'Pastel SnackBar Toast',
                      ),
                      child: const Text('Trigger ToastBar'),
                    ),
                    ElevatedButton(
                      onPressed: () => MkPastelMediaPreview.show(
                        ctx,
                        title: 'KYC Preview',
                        bytes: pngBytes,
                        secondaryBytes: pdfBytes,
                      ),
                      child: const Text('Trigger Preview'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Consent to encrypted KYC storage'));
    await tester.pump();
    expect(checked, isTrue);

    await tester.tap(find.text('Aadhaar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Passport').last);
    await tester.pumpAndSettle();
    expect(dropdownValue, 'PASSPORT');

    await tester.tap(find.text('Trigger Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Replace Verified KYC?'), findsOneWidget);
    await tester.tap(find.text('Proceed'));
    await tester.pumpAndSettle();
    expect(confirmOutcome, isTrue);

    await tester.tap(find.text('Trigger Sheet'));
    await tester.pumpAndSettle();
    expect(find.text('Select Source'), findsOneWidget);
    expect(find.text('Sheet Body'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trigger ToastBar'));
    await tester.pump();
    expect(find.text('Pastel SnackBar Toast'), findsOneWidget);

    await tester.tap(find.text('Trigger Preview'));
    await tester.pumpAndSettle();
    expect(find.text('KYC Preview'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.text('Back Side'));
    await tester.pumpAndSettle();
    expect(find.text('Encrypted PDF Document'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'MkPageTransitions.modalSheet opens nested GoRouter screen as bottom sheet without navbar overlap',
      (tester) async {
    final rootKey = GlobalKey<NavigatorState>(debugLabel: 'testRoot');
    var sheetCtaTapped = false;

    final router = GoRouter(
      navigatorKey: rootKey,
      initialLocation: '/tab',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, __, shell) => Scaffold(
            extendBody: true,
            body: Stack(
              fit: StackFit.expand,
              children: [
                shell,
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: MkFloatingBottomNav(
                    currentIndex: shell.currentIndex,
                    onTap: (_) {},
                    destinations: const [
                      MkNavDestination(
                        label: 'Home',
                        icon: Icons.home_outlined,
                        selectedIcon: Icons.home_rounded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/tab',
                  builder: (ctx, _) => Center(
                    child: ElevatedButton(
                      onPressed: () => ctx.push('/tab/detail'),
                      child: const Text('Open Nested Sheet'),
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'detail',
                      parentNavigatorKey: rootKey,
                      pageBuilder: (_, state) => MkPageTransitions.modalSheet(
                        key: state.pageKey,
                        child: MkScaffold(
                          bottomBar: MkFrostedBottomBar(
                            child: ElevatedButton(
                              onPressed: () => sheetCtaTapped = true,
                              child: const Text('Sheet Bottom CTA'),
                            ),
                          ),
                          body: const Center(child: Text('Detail Inside Sheet')),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Nested Sheet'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Inside Sheet'), findsOneWidget);
    await tester.tap(find.text('Sheet Bottom CTA'));
    await tester.pump();
    expect(sheetCtaTapped, isTrue);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Detail Inside Sheet'), findsNothing);
  });

  testWidgets(
      'Native navigation supports predictive back/Cupertino transitions and system back across shell tabs',
      (tester) async {
    final theme = AppTheme.light();
    expect(
      theme.pageTransitionsTheme.builders[TargetPlatform.android],
      isA<PredictiveBackPageTransitionsBuilder>(),
    );
    expect(
      theme.pageTransitionsTheme.builders[TargetPlatform.iOS],
      isA<CupertinoPageTransitionsBuilder>(),
    );
    expect(
      theme.pageTransitionsTheme.builders[TargetPlatform.macOS],
      isA<CupertinoPageTransitionsBuilder>(),
    );

    final nativePage = MkPageTransitions.native<void>(
      key: const ValueKey('native'),
      child: const SizedBox.shrink(),
    );
    expect(nativePage, isA<MaterialPage<void>>());

    final rootKey = GlobalKey<NavigatorState>(debugLabel: 'nativeNavRoot');
    final router = GoRouter(
      navigatorKey: rootKey,
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, __, shell) => PopScope(
            canPop: shell.currentIndex == 0,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && shell.currentIndex != 0) {
                shell.goBranch(0);
              }
            },
            child: Scaffold(
              body: Column(
                children: [
                  Expanded(child: shell),
                  ElevatedButton(
                    onPressed: () => shell.goBranch(1),
                    child: const Text('Go Tab 2'),
                  ),
                ],
              ),
            ),
          ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (_, __) => const Center(child: Text('Home Tab')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/second',
                  builder: (ctx, _) => Center(
                    child: ElevatedButton(
                      onPressed: () => ctx.push('/second/form'),
                      child: const Text('Open Form'),
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'form',
                      parentNavigatorKey: rootKey,
                      pageBuilder: (_, state) => MkPageTransitions.native(
                        key: state.pageKey,
                        child: const Scaffold(
                          body: Center(child: Text('Native Form Page')),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp.router(
          theme: theme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Home Tab'), findsOneWidget);

    await tester.tap(find.text('Go Tab 2'));
    await tester.pumpAndSettle();
    expect(find.text('Open Form'), findsOneWidget);

    await tester.tap(find.text('Open Form'));
    await tester.pumpAndSettle();
    expect(find.text('Native Form Page'), findsOneWidget);

    // 1st system back pops pushed native page.
    await router.routerDelegate.popRoute();
    await tester.pumpAndSettle();
    expect(find.text('Native Form Page'), findsNothing);
    expect(find.text('Open Form'), findsOneWidget);

    // 2nd system back on non-home tab returns cleanly to Home Tab.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Home Tab'), findsOneWidget);
  });
}
