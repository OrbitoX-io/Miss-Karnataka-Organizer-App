import '../../../home/data/models/public_models.dart';

/// Timestamped chapter inside a Stage Academy or Replay lesson.
class VideoChapter {
  const VideoChapter({
    required this.title,
    required this.startSeconds,
    required this.endSeconds,
  });

  final String title;
  final int startSeconds;
  final int endSeconds;
}

/// Contestant video training lesson or official edition broadcast replay.
class YouTubeLesson {
  const YouTubeLesson({
    required this.id,
    required this.youtubeId,
    required this.title,
    required this.category,
    required this.instructor,
    required this.durationLabel,
    required this.totalSeconds,
    required this.views,
    required this.description,
    this.isFeatured = false,
    this.isLiveStream = false,
    this.watchProgress = 0.0,
    this.chapters = const [],
  });

  final String id;
  final String youtubeId;
  final String title;
  final String category;
  final String instructor;
  final String durationLabel;
  final int totalSeconds;
  final String views;
  final String description;
  final bool isFeatured;
  final bool isLiveStream;
  final double watchProgress;
  final List<VideoChapter> chapters;

  String get thumbnailUrl =>
      'https://img.youtube.com/vi/${youtubeId.trim()}/hqdefault.jpg';

  String get shareUrl => 'https://youtu.be/${youtubeId.trim()}';
}

/// Adapter utilities for backend Stage Academy videos & edition broadcasts.
class VideoCatalog {
  const VideoCatalog._();

  static final RegExp _youtubeIdPattern = RegExp(r'^[A-Za-z0-9_-]{11}$');

  static List<String> categoriesFor(List<YouTubeLesson> items) {
    final result = <String>['All'];
    for (final lesson in items) {
      final cat = lesson.category.trim();
      if (cat.isNotEmpty && !result.contains(cat)) {
        result.add(cat);
      }
    }
    return result;
  }

  static String _formatClock(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = safe ~/ 60;
    final secs = safe % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  /// Adapts a Stage Academy video published in the Organizer Portal into [YouTubeLesson].
  static YouTubeLesson? fromStageVideo(StageVideoItem item) {
    final ytId = item.youtubeVideoId.trim();
    if (!_youtubeIdPattern.hasMatch(ytId)) return null;

    final chapters = item.chapters.map((c) {
      final hasPrefix = RegExp(r'^\d{1,2}:\d{2}').hasMatch(c.title.trim());
      final formattedTitle =
          hasPrefix ? c.title.trim() : '${_formatClock(c.startSeconds)} — ${c.title.trim()}';
      return VideoChapter(
        title: formattedTitle,
        startSeconds: c.startSeconds,
        endSeconds: c.endSeconds,
      );
    }).toList();

    return YouTubeLesson(
      id: item.id,
      youtubeId: ytId,
      title: item.title.trim(),
      category: item.category.trim().isNotEmpty ? item.category.trim() : 'Stage Academy',
      instructor: item.instructor.trim().isNotEmpty
          ? item.instructor.trim()
          : 'Miss Karnataka Academy',
      durationLabel: item.durationLabel.trim().isNotEmpty
          ? item.durationLabel.trim()
          : _formatClock(item.totalSeconds),
      totalSeconds: item.totalSeconds > 0 ? item.totalSeconds : 600,
      views: item.viewsLabel.trim().isNotEmpty ? item.viewsLabel.trim() : 'Stage Academy',
      description: item.description.trim().isNotEmpty
          ? item.description.trim()
          : 'Curated training session published by the Miss Karnataka organizing team.',
      isFeatured: item.isFeatured,
      isLiveStream: item.isLiveStream,
      watchProgress: 0.0,
      chapters: chapters,
    );
  }

  /// Adapts a live or replay [LiveBroadcast] from the active edition into a
  /// featured [YouTubeLesson] when a valid 11-character YouTube ID is present.
  static YouTubeLesson? fromBroadcast(
    LiveBroadcast? broadcast, {
    String? editionTitle,
  }) {
    if (broadcast == null) return null;
    final ytId = broadcast.youtubeVideoId.trim();
    if (!_youtubeIdPattern.hasMatch(ytId)) return null;

    final statusLabel = broadcast.isLive
        ? 'Live Stage'
        : broadcast.hasReplay
            ? 'Official Replay'
            : 'Scheduled Stage';

    return YouTubeLesson(
      id: 'broadcast_${broadcast.id}',
      youtubeId: ytId,
      title: broadcast.title.trim().isNotEmpty
          ? broadcast.title.trim()
          : '${editionTitle ?? 'Miss Karnataka'} Live Broadcast',
      category: 'Auditions & Replays',
      instructor: editionTitle ?? 'Miss Karnataka Official',
      durationLabel: broadcast.isLive ? 'LIVE' : 'Replay',
      totalSeconds: 1800,
      views: statusLabel,
      description:
          'Official Miss Karnataka broadcast session streamed live from the pageant stage.',
      isFeatured: true,
      isLiveStream: broadcast.isLive,
    );
  }
}
