import 'dart:async';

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
import 'package:miss_karnataka_contestant/features/live/presentation/screens/live_experience_screen.dart';
import 'package:miss_karnataka_contestant/features/videos/data/models/video_models.dart';
import 'package:miss_karnataka_contestant/features/videos/presentation/screens/video_explore_screen.dart';
import 'package:miss_karnataka_contestant/features/videos/presentation/screens/video_watch_screen.dart';
import 'package:miss_karnataka_contestant/features/videos/presentation/widgets/mk_youtube_thumbnail.dart';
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
  _FixedHomeViewModel(
    ViewState<HomeDashboardData> initial, {
    PublicDiscoveryRepository? repository,
  }) : super(
          repository: repository ?? _MockPublicRepo(),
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

    // Seek to second chapter and pop cleanly -> Continue Watching appears with real watched progress.
    await tester.ensureVisible(find.textContaining('3-Point Pivot'));
    await tester.tap(find.textContaining('3-Point Pivot'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(VideoWatchScreen), findsNothing);
    expect(find.text('Continue Watching'), findsOneWidget);
    expect(find.textContaining('% watched'), findsOneWidget);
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

  testWidgets(
      'LiveExperienceScreen opens VideoWatchScreen in-app instead of leaving for YouTube app',
      (tester) async {
    final publicRepo = _MockPublicRepo();
    const broadcast = LiveBroadcast(
      id: 'b-live-1',
      eventId: 'evt-1',
      title: 'Miss Karnataka 2027 Grand Finale',
      youtubeVideoId: 'aqz-KE-bpKQ',
      state: 'LIVE',
    );
    when(() => publicRepo.getBroadcast('evt-1'))
        .thenAnswer((_) async => broadcast);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
          selectedEditionIdProvider.overrideWith((ref) => 'evt-1'),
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
            home: const LiveExperienceScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Watch Official Live Stream'), findsOneWidget);
    await tester.tap(find.text('Watch Official Live Stream'));
    await tester.pumpAndSettle();

    expect(find.byType(VideoWatchScreen), findsOneWidget);
    expect(find.text('Miss Karnataka 2027 Grand Finale'), findsOneWidget);
  });

  testWidgets(
      'VideoWatchScreen shows loading effect when reloading the YouTube player',
      (tester) async {
    const lesson = YouTubeLesson(
      id: 'v-reload-1',
      youtubeId: 'M7lc1UVf-VE',
      title: 'Stage Posture Walkthrough',
      category: 'Runway & Poise',
      instructor: 'Kavya Menon',
      durationLabel: '06:00',
      totalSeconds: 360,
      views: 'Official Coaching',
      description: 'Official runway posture guide',
      chapters: [
        VideoChapter(title: '00:00 — Intro', startSeconds: 0, endSeconds: 360),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const VideoWatchScreen(
              initialLesson: lesson,
              playlist: [lesson],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Reload player'), findsOneWidget);
    expect(find.text('Reloading YouTube player…'), findsNothing);

    await tester.tap(find.byTooltip('Reload player'));
    await tester.pump();

    expect(find.text('Reloading YouTube player…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Reloading YouTube player…'), findsNothing);
  });

  testWidgets(
      'VideoExploreScreen shows loading banner while reloading video catalog',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 892));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final publicRepo = _MockPublicRepo();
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
      }),
    ];

    Completer<List<StageVideoItem>>? pendingRefresh;
    when(() => publicRepo.listVideos('evt-1')).thenAnswer((_) {
      return pendingRefresh?.future ?? Future.value(apiVideos);
    });
    when(() => publicRepo.getBroadcast('evt-1'))
        .thenAnswer((_) async => null);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeViewModelProvider.overrideWith(
            (_) => _FixedHomeViewModel(
              LoadedState(_makeHomeData(videos: apiVideos)),
              repository: publicRepo,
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

    expect(find.byTooltip('Reload videos'), findsOneWidget);
    expect(find.text('Reloading videos…'), findsNothing);

    pendingRefresh = Completer<List<StageVideoItem>>();
    await tester.tap(find.byTooltip('Reload videos'));
    await tester.pump();

    expect(find.text('Reloading videos…'), findsOneWidget);

    pendingRefresh.complete(apiVideos);
    await tester.pumpAndSettle();

    expect(find.text('Reloading videos…'), findsNothing);
    expect(find.text('1 video'), findsOneWidget);
  });

  test(
      'VideoCatalog resolves custom StageVideo thumbnailUrl and ordered fallback mirrors',
      () {
    final itemWithCustomThumb = StageVideoItem.fromJson({
      'id': 'vid-thumb-1',
      'youtubeVideoId': 'https://www.youtube.com/watch?v=M7lc1UVf-VE',
      'title': 'Gala Lighting Brief',
      'thumbnailUrl': 'https://i.ytimg.com/vi/M7lc1UVf-VE/sddefault.jpg',
    });

    final lesson = VideoCatalog.fromStageVideo(itemWithCustomThumb);
    expect(lesson, isNotNull);
    expect(
      lesson!.thumbnailUrl,
      'https://i.ytimg.com/vi/M7lc1UVf-VE/sddefault.jpg',
    );
    expect(lesson.thumbnailCandidates, [
      'https://i.ytimg.com/vi/M7lc1UVf-VE/sddefault.jpg',
      'https://img.youtube.com/vi/M7lc1UVf-VE/hqdefault.jpg',
      'https://i.ytimg.com/vi/M7lc1UVf-VE/hqdefault.jpg',
      'https://i.ytimg.com/vi/M7lc1UVf-VE/mqdefault.jpg',
      'https://i.ytimg.com/vi/M7lc1UVf-VE/0.jpg',
    ]);
  });

  testWidgets(
      'LiveExperienceScreen mounts MkYouTubeThumbnail for full YouTube broadcast URLs',
      (tester) async {
    final publicRepo = _MockPublicRepo();
    const broadcast = LiveBroadcast(
      id: 'b-live-thumb',
      eventId: 'evt-1',
      title: 'Miss Karnataka Runway Preview',
      youtubeVideoId: 'https://youtu.be/aqz-KE-bpKQ',
      state: 'LIVE',
    );
    when(() => publicRepo.getBroadcast('evt-1'))
        .thenAnswer((_) async => broadcast);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publicDiscoveryRepositoryProvider.overrideWithValue(publicRepo),
          selectedEditionIdProvider.overrideWith((ref) => 'evt-1'),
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
            home: const LiveExperienceScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MkYouTubeThumbnail), findsOneWidget);
  });
}
