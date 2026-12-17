import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/video_models.dart';
import '../providers/videos_provider.dart';

/// Full-screen Pastel Couture video watch experience backed by
/// [YoutubePlayerController] (with safe test-environment fallback).
class VideoWatchScreen extends ConsumerStatefulWidget {
  const VideoWatchScreen({
    super.key,
    required this.initialLesson,
    required this.playlist,
  });

  final YouTubeLesson initialLesson;
  final List<YouTubeLesson> playlist;

  @override
  ConsumerState<VideoWatchScreen> createState() => _VideoWatchScreenState();
}

class _VideoWatchScreenState extends ConsumerState<VideoWatchScreen> {
  static const Color _youtubeRed = Color(0xFFFF0033);

  late YouTubeLesson _current;
  late int _currentSeconds;
  bool _isPlaying = true;
  bool _completed = false;
  bool _fullscreen = false;
  Timer? _timer;
  YoutubePlayerController? _ytController;

  @override
  void initState() {
    super.initState();
    _current = widget.initialLesson;
    final storedRatio =
        ref.read(videosControllerProvider).progressFor(_current);
    _currentSeconds = (_current.totalSeconds * storedRatio).round();
    _completed = storedRatio >= 0.99;

    _initYouTubeController();
    _startTicker();
  }

  void _initYouTubeController() {
    try {
      _ytController = YoutubePlayerController.fromVideoId(
        videoId: _current.youtubeId,
        autoPlay: true,
        startSeconds: _currentSeconds > 0 ? _currentSeconds.toDouble() : null,
        params: const YoutubePlayerParams(
          showFullscreenButton: true,
          showControls: true,
          mute: false,
        ),
      );
    } catch (_) {
      // Headless widget tests without WebViewPlatform cleanly use the fallback canvas.
      _ytController = null;
    }
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      final yt = _ytController;
      if (yt != null) {
        try {
          final t = await yt.currentTime;
          if (!mounted) return;
          final sec = t.round().clamp(0, _current.totalSeconds);
          if (sec != _currentSeconds) {
            setState(() {
              _currentSeconds = sec;
              _completed = sec >= _current.totalSeconds;
            });
            ref
                .read(videosControllerProvider.notifier)
                .updateProgress(_current.id, sec, _current.totalSeconds);
          }
        } catch (_) {}
        return;
      }

      if (!_isPlaying) return;
      setState(() {
        if (_currentSeconds < _current.totalSeconds) {
          _currentSeconds++;
        } else {
          _isPlaying = false;
          _completed = true;
        }
      });
      ref
          .read(videosControllerProvider.notifier)
          .updateProgress(_current.id, _currentSeconds, _current.totalSeconds);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ytController?.close();
    super.dispose();
  }

  void _switchLesson(YouTubeLesson lesson) {
    HapticFeedback.selectionClick();
    final ratio = ref.read(videosControllerProvider).progressFor(lesson);
    final resumeSec = (lesson.totalSeconds * ratio).round();
    setState(() {
      _current = lesson;
      _currentSeconds = resumeSec;
      _isPlaying = true;
      _completed = ratio >= 0.99;
    });
    _ytController?.loadVideoById(
      videoId: lesson.youtubeId,
      startSeconds: resumeSec > 0 ? resumeSec.toDouble() : null,
    );
    _startTicker();
  }

  void _seekTo(int seconds) {
    final target = seconds.clamp(0, _current.totalSeconds);
    setState(() {
      _currentSeconds = target;
      _completed = false;
    });
    _ytController?.seekTo(seconds: target.toDouble(), allowSeekAhead: true);
    ref
        .read(videosControllerProvider.notifier)
        .updateProgress(_current.id, target, _current.totalSeconds);
  }

  String _fmt(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return MkScaffold(
      showBottomNav: false,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  MkPressScale(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Tooltip(
                      message: 'Back',
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: MkColors.pureWhite,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: MkColors.softViolet.withValues(alpha: 0.1),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: MkColors.primaryInk,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NOW PLAYING · IN-APP YOUTUBE',
                          style: MkTypography.eyebrow.copyWith(
                            color: _youtubeRed,
                          ),
                        ),
                        Text(
                          _current.category,
                          style: MkTypography.caption.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: MkColors.secondaryInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // MkPressScale(
                  //   onTap: () {
                  //     HapticFeedback.selectionClick();
                  //     ref
                  //         .read(videosControllerProvider.notifier)
                  //         .toggleBookmark(_current.id);
                  //   },
                  //   child: Tooltip(
                  //     message: isBookmarked ? 'Remove bookmark' : 'Bookmark',
                  //     child: Container(
                  //       padding: const EdgeInsets.all(10),
                  //       decoration: BoxDecoration(
                  //         color: isBookmarked
                  //             ? MkColors.primaryInk
                  //             : MkColors.pureWhite,
                  //         shape: BoxShape.circle,
                  //         boxShadow: [
                  //           BoxShadow(
                  //             color: MkColors.softViolet.withValues(alpha: 0.1),
                  //             blurRadius: 12,
                  //             offset: const Offset(0, 4),
                  //           ),
                  //         ],
                  //       ),
                  //       child: Icon(
                  //         isBookmarked
                  //             ? Icons.bookmark_rounded
                  //             : Icons.bookmark_border_rounded,
                  //         color: isBookmarked
                  //             ? MkColors.pureWhite
                  //             : MkColors.primaryInk,
                  //         size: 20,
                  //       ),
                  //     ),
                  //   ),
                  // ),
                ],
              ),
            ),
            _buildPlayerCanvas(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _current.title,
                      style: MkTypography.serifDisplayFont(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: MkColors.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: _youtubeRed,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${_current.instructor} · ${_current.views}',
                            style: MkTypography.caption.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: MkColors.secondaryInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _current.description,
                      style: MkTypography.body.copyWith(
                        fontSize: 13.5,
                        color: MkColors.secondaryInk,
                        height: 1.5,
                      ),
                    ),
                    // const SizedBox(height: 18),
                    // Row(
                    //   children: [
                    //     Expanded(
                    //       child: _actionChip(
                    //         _completed
                    //             ? Icons.check_circle_rounded
                    //             : Icons.done_all_rounded,
                    //         _completed ? 'Completed' : 'Mark Complete',
                    //         MkColors.success,
                    //         () {
                    //           setState(() {
                    //             _completed = true;
                    //             _currentSeconds = _current.totalSeconds;
                    //             _isPlaying = false;
                    //           });
                    //           ref
                    //               .read(videosControllerProvider.notifier)
                    //               .markCompleted(_current.id);
                    //         },
                    //       ),
                    //     ),
                    //     const SizedBox(width: 10),
                    //     Expanded(
                    //       child: _actionChip(
                    //         Icons.share_outlined,
                    //         'Share Lesson',
                    //         MkColors.softViolet,
                    //         () {
                    //           Clipboard.setData(
                    //             ClipboardData(text: _current.shareUrl),
                    //           );
                    //           ScaffoldMessenger.of(context).showSnackBar(
                    //             SnackBar(
                    //               behavior: SnackBarBehavior.floating,
                    //               backgroundColor: MkColors.primaryInk,
                    //               content: Text(
                    //                 'YouTube link copied',
                    //                 style: MkTypography.body.copyWith(
                    //                   color: MkColors.pureWhite,
                    //                   fontSize: 13,
                    //                 ),
                    //               ),
                    //             ),
                    //           );
                    //         },
                    //       ),
                    //     ),
                    //   ],
                    // ),
                    // const SizedBox(height: 24),
                    if (_current.chapters.isNotEmpty) ...[
                      Text(
                        'Chapters',
                        style: MkTypography.serifDisplayFont(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: MkColors.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._current.chapters.map((ch) {
                        final active = _currentSeconds >= ch.startSeconds &&
                            _currentSeconds < ch.endSeconds;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: MkPressScale(
                            onTap: () => _seekTo(ch.startSeconds),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: active
                                    ? MkColors.pureWhite
                                    : MkColors.pureWhite
                                        .withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: active
                                      ? MkColors.softViolet
                                          .withValues(alpha: 0.45)
                                      : MkColors.pureWhite,
                                  width: 1.5,
                                ),
                                boxShadow: active
                                    ? [
                                        BoxShadow(
                                          color: MkColors.softViolet
                                              .withValues(alpha: 0.12),
                                          blurRadius: 18,
                                          offset: const Offset(0, 8),
                                        ),
                                      ]
                                    : [],
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    active
                                        ? Icons.graphic_eq_rounded
                                        : Icons.play_circle_outline_rounded,
                                    color: active
                                        ? MkColors.softViolet
                                        : MkColors.secondaryInk,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      ch.title,
                                      style: MkTypography.bodyMedium.copyWith(
                                        fontSize: 13.5,
                                        fontWeight: active
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _fmt(ch.startSeconds),
                                    style: MkTypography.label.copyWith(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: MkColors.champagne,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 20),
                    // Text(
                    //   'Up Next in Playlist',
                    //   style: MkTypography.serifDisplayFont(
                    //     fontSize: 21,
                    //     fontWeight: FontWeight.w700,
                    //     color: MkColors.primaryInk,
                    //   ),
                    // ),
                    const SizedBox(height: 10),
                    ...widget.playlist
                        .where((l) => l.id != _current.id)
                        .take(4)
                        .map(
                          (l) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: MkPressScale(
                              onTap: () => _switchLesson(l),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: MkColors.pureWhite
                                      .withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: MkColors.pureWhite),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: SizedBox(
                                        width: 88,
                                        height: 58,
                                        child: Image.network(
                                          l.thumbnailUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                            color: MkColors.primaryInk,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                                MkTypography.cardTitle.copyWith(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${l.instructor} · ${l.durationLabel}',
                                            style:
                                                MkTypography.caption.copyWith(
                                              fontSize: 11,
                                              color: MkColors.secondaryInk,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerCanvas() {
    if (_ytController != null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: MkColors.primaryInk,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: MkColors.primaryInk.withValues(alpha: 0.28),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: YoutubePlayer(
              controller: _ytController!,
              aspectRatio: 16 / 9,
            ),
          ),
        ),
      );
    }

    final progress = _current.totalSeconds > 0
        ? _currentSeconds / _current.totalSeconds
        : 0.0;

    return Container(
      height: _fullscreen ? 260 : 232,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: MkColors.primaryInk,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: MkColors.primaryInk.withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              _current.thumbnailUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [MkColors.primaryInk, MkColors.royalViolet],
                  ),
                ),
              ),
            ),
            Container(
              color: Colors.black.withValues(alpha: _isPlaying ? 0.35 : 0.52),
            ),
            Center(
              child: MkPressScale(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (_currentSeconds >= _current.totalSeconds) {
                      _currentSeconds = 0;
                    }
                    _isPlaying = !_isPlaying;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: MkColors.pureWhite.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: MkColors.pureWhite.withValues(alpha: 0.65),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: MkColors.pureWhite,
                    size: 34,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: MkRadii.pillAll,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.play_circle_fill_rounded,
                      color: _youtubeRed,
                      size: 16,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      "YouTube · ${_isPlaying ? 'Playing' : 'Paused'}",
                      style: MkTypography.label.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: MkColors.pureWhite,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: MkPressScale(
                onTap: () => setState(() => _fullscreen = !_fullscreen),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _fullscreen
                        ? Icons.fullscreen_exit_rounded
                        : Icons.fullscreen_rounded,
                    color: MkColors.pureWhite,
                    size: 18,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Column(
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3.5,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 12,
                      ),
                      activeTrackColor: MkColors.champagne,
                      inactiveTrackColor:
                          MkColors.pureWhite.withValues(alpha: 0.28),
                      thumbColor: MkColors.pureWhite,
                    ),
                    child: Slider(
                      value: progress.clamp(0.0, 1.0),
                      onChanged: (v) {
                        _seekTo((v * _current.totalSeconds).round());
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _fmt(_currentSeconds),
                          style: MkTypography.label.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: MkColors.pureWhite,
                          ),
                        ),
                        Text(
                          _current.durationLabel,
                          style: MkTypography.label.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: MkColors.pureWhite.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionChip(
    IconData icon,
    String label,
    Color accent,
    VoidCallback onTap,
  ) {
    return MkPressScale(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: accent),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MkTypography.label.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: MkColors.primaryInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
