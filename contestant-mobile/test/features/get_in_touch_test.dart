import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/app/theme/app_theme.dart';
import 'package:miss_karnataka_contestant/core/authentication/auth_service.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/home/presentation/widgets/get_in_touch_card.dart';
import 'package:miss_karnataka_contestant/features/profile/presentation/screens/profile_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MemStorage implements SecureStoragePort {
  final Map<String, String> _data = {};
  @override
  Future<void> delete(String key) async => _data.remove(key);
  @override
  Future<void> deleteAll() async => _data.clear();
  @override
  Future<String?> read(String key) async => _data[key];
  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}

class _MockAuthGateway extends Mock implements AuthGateway {}

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
  });

  testWidgets(
      'GetInTouchCard displays official Helpline and Email defaults',
      (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: GetInTouchCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Get in Touch'), findsOneWidget);
    expect(find.text('Helpline'), findsOneWidget);
    expect(find.text('+91 63644 66243'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('info@feminamissindiakarnataka.com'), findsOneWidget);
  });

  testWidgets(
      'ProfileScreen guest view shows Get in Touch Helpline and Email',
      (tester) async {
    final gateway = _MockAuthGateway();
    when(() => gateway.isFirebaseAvailable).thenReturn(false);
    when(() => gateway.idTokenChanges())
        .thenAnswer((_) => const Stream<String?>.empty());
    when(() => gateway.getCurrentToken(forceRefresh: false))
        .thenAnswer((_) async => null);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageProvider
              .overrideWithValue(SecureStorageService(_MemStorage())),
          authGatewayProvider.overrideWithValue(gateway),
        ],
        child: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const ProfileScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Get in Touch'), findsOneWidget);
    expect(find.text('+91 63644 66243'), findsOneWidget);
    expect(find.text('info@feminamissindiakarnataka.com'), findsOneWidget);
  });

  testWidgets(
      'Tapping helpline and email text triggers fallback copy and toast',
      (tester) async {
    String? copiedText;
    final launcherCalls = <MethodCall>[];
    const urlLauncherChannel =
        MethodChannel('plugins.flutter.io/url_launcher');

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      urlLauncherChannel,
      (call) async {
        launcherCalls.add(call);
        return false;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(urlLauncherChannel, null);
    });

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: GetInTouchCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap directly on the phone number text (previously swallowed by SelectableText)
    await tester.tap(find.text('+91 63644 66243'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(launcherCalls, isNotEmpty);
    expect(
      (launcherCalls.last.arguments as Map)['url'],
      'tel:+916364466243',
    );
    expect(copiedText, '+91 63644 66243');
    expect(
      find.text('Could not open Phone — helpline number copied'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 4));

    // Tap directly on the email text
    await tester.tap(find.text('info@feminamissindiakarnataka.com'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      (launcherCalls.last.arguments as Map)['url'],
      'mailto:info@feminamissindiakarnataka.com',
    );
    expect(copiedText, 'info@feminamissindiakarnataka.com');
    expect(
      find.text('Could not open Mail — email address copied'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('Copy button copies helpline directly without launching url',
      (tester) async {
    String? copiedText;
    final launcherCalls = <MethodCall>[];
    const urlLauncherChannel =
        MethodChannel('plugins.flutter.io/url_launcher');

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      urlLauncherChannel,
      (call) async {
        launcherCalls.add(call);
        return true;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(urlLauncherChannel, null);
    });

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: GetInTouchCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Copy helpline number'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(launcherCalls, isEmpty);
    expect(copiedText, '+91 63644 66243');
    expect(find.text('Helpline number copied to clipboard'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
  });
}
