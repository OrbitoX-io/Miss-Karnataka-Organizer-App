import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miss_karnataka_contestant/app/theme/app_theme.dart';
import 'package:miss_karnataka_contestant/core/design_system/tokens/mk_typography.dart';
import 'package:miss_karnataka_contestant/core/state/async_state.dart';
import 'package:miss_karnataka_contestant/core/storage/secure_storage_service.dart';
import 'package:miss_karnataka_contestant/features/home/data/models/public_models.dart';
import 'package:miss_karnataka_contestant/features/home/data/repositories/public_discovery_repository.dart';
import 'package:miss_karnataka_contestant/features/home/presentation/view_models/home_view_model.dart';
import 'package:miss_karnataka_contestant/features/videos/data/models/video_models.dart';
import 'package:miss_karnataka_contestant/features/videos/presentation/screens/video_explore_screen.dart';
import 'package:miss_karnataka_contestant/features/videos/presentation/screens/video_watch_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockPublicRepo extends Mock implements PublicDiscoveryRepository {}

class _MemStorage implements SecureStoragePort {
  final Map<String, String> _map = {};
  @override
  Future<void> delete(String key) async => _map.remove(key);
  @override
  Future<void> deleteAll() async => _map.clear();
  @override
  Future<String?> read(String key) async => _map[key];
  @override
  Future<void> write(String key, String value) async => _map[key] = value;
}

class _FixedHomeViewModel extends HomeViewModel {
  _FixedHomeViewModel(ViewState<HomeDashboardData> initial)
      : super(
          repository: _MockPublicRepo(),
          storage: SecureStorageService(_MemStorage()),
        ) {
    state = initial;
  }
}

HomeDashboardData _makeHomeData({required List<StageVideoItem> videos}) {
  const edition = EditionSummary(
    id: 'evt-1',
    title: 'Miss Karnataka 2027',
    editionLabel: '2027 Edition',
    publicSlug: 'miss-karnataka-2027',
    state: 'REGISTRATION_OPEN',
    timezone: 'Asia/Kolkata',
  );
  return HomeDashboardData(
    bootstrap: const AppBootstrapData(activeEdition: edition),
    editions: const [edition],
    selectedEdition: edition,
    homeFeed: EventHomeData(
      event: edition,
      sponsors: const [],
      upcomingSchedules: const [],
      announcements: const [],
      videos: videos,
    ),
    winners: const [],
    faqs: const [],
    districts: const [],
  );
}

void main() {
  setUpAll(() {
    MkTypography.useSystemFonts = true;
  });

  testWidgets(
      'VideoExploreScreen renders API-sourced videos, filters categories, opens playlists, and launches VideoWatchScreen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 892));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final apiVideos = [
      StageVideoItem.fromJson({
        'id': 'api-v1',
        'youtubeVideoId': 'M7lc1UVf-VE',
        'title': 'Runway Walk Masterclass: Posture & Turns',
        'category': 'Runway & Poise',
        'instructor': 'Kavya Menon',
        'durationLabel': '14:20',
        'totalSeconds': 860,
        'viewsLabel': 'Featured Coaching',
        'description': 'Official ramp posture guide',
        'isFeatured': true,
        'chapters': [
          {'title': 'Warm-up & Posture', 'startSeconds': 0, 'endSeconds': 180},
          {'title': '3-Point Pivot', 'startSeconds': 180, 'endSeconds': 860},
        ],
      }),
      StageVideoItem.fromJson({
        'id': 'api-v2',
        'youtubeVideoId': 'aqz-KE-bpKQ',
        'title': 'Answering Judges: 60-Second Q&A Confidence',
        'category': 'Judges Q&A',
        'instructor': 'Nandini Rao',
        'durationLabel': '09:45',
        'totalSeconds': 585,
        'viewsLabel': 'Mentor Panel',
        'description': 'Crisp stage answers',
        'isFeatured': false,
        'chapters': [
          {'title': 'Opening Hook', 'startSeconds': 0, 'endSeconds': 585},
        ],
      }),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeViewModelProvider.overrideWith(
            (_) => _FixedHomeViewModel(
              LoadedState(_makeHomeData(videos: apiVideos)),
            ),
          ),
        ],
        child: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const VideoExploreScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Explore Videos'), findsOneWidget);
    expect(find.text('FEATURED MASTERCLASS'), findsOneWidget);
    expect(find.text('2 videos'), findsOneWidget);

    // Filter by API category pill.
    await tester.tap(find.text('Runway & Poise').first);
    await tester.pumpAndSettle();
    expect(find.text('1 video'), findsOneWidget);

    // Reset back to All & search.
    await tester.tap(find.text('All').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search videos'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Runway Walk');
    await tester.pumpAndSettle();
    expect(find.text('1 video'), findsOneWidget);
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(find.text('2 videos'), findsOneWidget);

    // Open dynamic Playlists sheet & launch lesson into VideoWatchScreen.
    await tester.tap(find.text('Playlists'));
    await tester.pumpAndSettle();
    expect(find.text('Curated Playlists'), findsOneWidget);
    await tester.tap(find.text('Runway & Poise').last);
    await tester.pumpAndSettle();

    expect(find.byType(VideoWatchScreen), findsOneWidget);
    expect(find.text('NOW PLAYING · IN-APP YOUTUBE'), findsOneWidget);
    expect(find.text('Chapters'), findsOneWidget);

    // Mark lesson complete and pop cleanly -> Continue Watching appears with real 100% progress.
    await tester.ensureVisible(find.text('Mark Complete'));
    await tester.tap(find.text('Mark Complete'));
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(VideoWatchScreen), findsNothing);
    expect(find.text('Continue Watching'), findsOneWidget);
    expect(find.text('100% watched'), findsOneWidget);
  });

  testWidgets(
      'VideoExploreScreen shows clean empty state with zero fake videos when API returns none',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 892));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeViewModelProvider.overrideWith(
            (_) => _FixedHomeViewModel(
              LoadedState(_makeHomeData(videos: const [])),
            ),
          ),
        ],
        child: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const VideoExploreScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No Stage Videos Yet'), findsOneWidget);
    expect(find.text('Refresh Videos'), findsOneWidget);
    expect(find.text('FEATURED MASTERCLASS'), findsNothing);
  });

  test(
      'VideoCatalog adapts active LiveBroadcast and StageVideoItem cleanly',
      () {
    const broadcast = LiveBroadcast(
      id: 'b1',
      eventId: 'evt-1',
      title: 'Grand Finale Stream',
      youtubeVideoId: 'aqz-KE-bpKQ',
      state: 'LIVE',
    );
    final lesson = VideoCatalog.fromBroadcast(
      broadcast,
      editionTitle: 'Miss Karnataka 2027',
    );
    expect(lesson, isNotNull);
    expect(lesson!.isLiveStream, isTrue);
    expect(lesson.youtubeId, 'aqz-KE-bpKQ');
    expect(lesson.title, 'Grand Finale Stream');

    final item = StageVideoItem.fromJson({
      'id': 'vid-101',
      'youtubeVideoId': 'M7lc1UVf-VE',
      'title': 'Audition Walk Breakdown',
      'category': 'Regional Round Briefings',
      'instructor': 'Kavya Menon',
      'durationLabel': '08:40',
      'totalSeconds': 520,
      'viewsLabel': 'Official Guide',
      'description': 'Step-by-step posture cues',
      'isFeatured': true,
      'isLiveStream': false,
      'chapters': [
        {'title': 'Stage Entry', 'startSeconds': 0, 'endSeconds': 180},
        {'title': '03:00 — Pivot Turns', 'startSeconds': 180, 'endSeconds': 520},
      ],
    });

    final adapted = VideoCatalog.fromStageVideo(item);
    expect(adapted, isNotNull);
    expect(adapted!.youtubeId, 'M7lc1UVf-VE');
    expect(adapted.chapters.first.title, '00:00 — Stage Entry');
    expect(VideoCatalog.categoriesFor([adapted]), contains('Regional Round Briefings'));
  });
}
