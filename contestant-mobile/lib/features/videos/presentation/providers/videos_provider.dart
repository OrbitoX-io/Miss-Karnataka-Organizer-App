import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../home/presentation/view_models/home_view_model.dart';
import '../../data/models/video_models.dart';

@immutable
class VideosState {
  const VideosState({
    this.bookmarkedIds = const {},
    this.progressById = const {},
  });

  final Set<String> bookmarkedIds;
  final Map<String, double> progressById;

  bool isBookmarked(String lessonId) => bookmarkedIds.contains(lessonId);

  double progressFor(YouTubeLesson lesson) =>
      (progressById[lesson.id] ?? lesson.watchProgress).clamp(0.0, 1.0);

  VideosState copyWith({
    Set<String>? bookmarkedIds,
    Map<String, double>? progressById,
  }) {
    return VideosState(
      bookmarkedIds: bookmarkedIds ?? this.bookmarkedIds,
      progressById: progressById ?? this.progressById,
    );
  }
}

/// Manages Stage Academy bookmarks and per-lesson watch progress across tabs.
class VideosNotifier extends StateNotifier<VideosState> {
  VideosNotifier() : super(const VideosState());

  void toggleBookmark(String lessonId) {
    final next = Set<String>.from(state.bookmarkedIds);
    if (!next.add(lessonId)) {
      next.remove(lessonId);
    }
    state = state.copyWith(bookmarkedIds: next);
  }

  void updateProgress(String lessonId, int currentSeconds, int totalSeconds) {
    if (totalSeconds <= 0) return;
    final ratio = (currentSeconds / totalSeconds).clamp(0.0, 1.0);
    final prev = state.progressById[lessonId] ?? 0.0;
    if ((ratio - prev).abs() < 0.02 && ratio < 1.0) return;
    final next = Map<String, double>.from(state.progressById);
    next[lessonId] = ratio > prev ? ratio : prev;
    state = state.copyWith(progressById: next);
  }

  void markCompleted(String lessonId) {
    final next = Map<String, double>.from(state.progressById);
    next[lessonId] = 1.0;
    state = state.copyWith(progressById: next);
  }

  void clear() {
    state = const VideosState();
  }
}

final videosControllerProvider =
    StateNotifierProvider<VideosNotifier, VideosState>((ref) {
  return VideosNotifier();
});

/// Backend-driven Stage Academy lessons & active edition broadcast playlist.
final videoLessonsProvider = Provider<List<YouTubeLesson>>((ref) {
  final homeData = ref.watch(homeViewModelProvider).dataOrNull;
  final liveLesson = VideoCatalog.fromBroadcast(
    homeData?.homeFeed.broadcast,
    editionTitle: homeData?.selectedEdition.title,
  );
  final backendLessons = (homeData?.homeFeed.videos ?? const [])
      .map(VideoCatalog.fromStageVideo)
      .whereType<YouTubeLesson>()
      .where((item) => liveLesson == null || item.youtubeId != liveLesson.youtubeId)
      .toList();

  if (backendLessons.isEmpty) {
    return liveLesson == null ? const [] : [liveLesson];
  }

  final hasExplicitFeatured =
      liveLesson != null || backendLessons.any((lesson) => lesson.isFeatured);
  return [
    if (liveLesson != null) liveLesson,
    for (int i = 0; i < backendLessons.length; i++)
      if (i == 0 && !hasExplicitFeatured)
        YouTubeLesson(
          id: backendLessons[i].id,
          youtubeId: backendLessons[i].youtubeId,
          title: backendLessons[i].title,
          category: backendLessons[i].category,
          instructor: backendLessons[i].instructor,
          durationLabel: backendLessons[i].durationLabel,
          totalSeconds: backendLessons[i].totalSeconds,
          views: backendLessons[i].views,
          description: backendLessons[i].description,
          customThumbnailUrl: backendLessons[i].customThumbnailUrl,
          isFeatured: true,
          isLiveStream: backendLessons[i].isLiveStream,
          watchProgress: backendLessons[i].watchProgress,
          chapters: backendLessons[i].chapters,
        )
      else
        backendLessons[i],
  ];
});
