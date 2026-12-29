import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../../../../core/design_system/animations/mk_animations.dart';
import '../../../../core/design_system/components/mk_scaffold.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../../../core/design_system/tokens/mk_spacing.dart';
import '../../../../core/design_system/tokens/mk_typography.dart';
import '../../data/models/video_models.dart';
import '../providers/videos_provider.dart';
import '../widgets/mk_youtube_thumbnail.dart';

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
  bool _fullscreen = false;
  bool _isPlayerLoading = false;
  bool _isReloading = false;
  String? _playerError;
  String _loadingMessage = 'Loading YouTube player…';
  int _playerEpoch = 0;
  Timer? _timer;
  Timer? _loadingTimeoutTimer;
  Timer? _fallbackReloadTimer;
  StreamSubscription<YoutubePlayerValue>? _playerSub;
  YoutubePlayerController? _ytController;

  @override
  void initState() {
    super.initState();
    _current = widget.initialLesson;
    final storedRatio =
        ref.read(videosControllerProvider).progressFor(_current);
    _currentSeconds = (_current.totalSeconds * storedRatio).round();

    _initYouTubeController();
    _startTicker();
  }

  void _armLoadingTimeout({
    Duration duration = const Duration(seconds: 10),
  }) {
    _loadingTimeoutTimer?.cancel();
    _loadingTimeoutTimer = Timer(duration, () {
      if (!mounted) return;
      if (_isPlayerLoading || _isReloading) {
        setState(() {
          _isPlayerLoading = false;
          _isReloading = false;
        });
      }
    });
  }

  void _initYouTubeController() {
    _playerSub?.cancel();
    _playerSub = null;
    final previousController = _ytController;
    _ytController = null;
    if (previousController != null) {
      unawaited(previousController.close());
    }

    try {
      final controller = YoutubePlayerController.fromVideoId(
        videoId: _current.youtubeId,
        autoPlay: true,
        startSeconds: _currentSeconds > 0 ? _currentSeconds.toDouble() : null,
        params: const YoutubePlayerParams(
          showFullscreenButton: true,
          showControls: true,
          mute: false,
          strictRelatedVideos: true,
        ),
      );
      // Prevent player chrome taps (title, YouTube logo, share, watch later)
      // from invoking external url_launcher and jumping out to the YouTube app.
      controller.webViewController.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) => _decideInAppNavigation(
            controller,
            Uri.tryParse(request.url),
          ),
        ),
      );
      _playerSub = controller.stream.listen((value) {
        if (!mounted) return;
        if (value.hasError) {
          _loadingTimeoutTimer?.cancel();
          setState(() {
            _isPlayerLoading = false;
            _isReloading = false;
            _playerError = 'Unable to load this YouTube video right now.';
          });
          return;
        }
        switch (value.playerState) {
          case PlayerState.playing:
          case PlayerState.paused:
          case PlayerState.cued:
          case PlayerState.ended:
            _loadingTimeoutTimer?.cancel();
            if (_isPlayerLoading || _isReloading || _playerError != null) {
              setState(() {
                _isPlayerLoading = false;
                _isReloading = false;
                _playerError = null;
              });
            }
          case PlayerState.buffering:
            if (!_isPlayerLoading || _playerError != null) {
              setState(() {
                _isPlayerLoading = true;
                _playerError = null;
                _loadingMessage = _isReloading
                    ? 'Reloading YouTube player…'
                    : 'Buffering stream…';
              });
            }
            _armLoadingTimeout();
          case PlayerState.unknown:
          case PlayerState.unStarted:
            break;
        }
      });
      _ytController = controller;
      _isPlayerLoading = true;
      _playerError = null;
      _loadingMessage = _isReloading
          ? 'Reloading YouTube player…'
          : 'Loading YouTube player…';
      _armLoadingTimeout();
    } catch (_) {
      // Headless widget tests without WebViewPlatform cleanly use the fallback canvas.
      _ytController = null;
      if (!_isReloading) {
        _isPlayerLoading = false;
      }
    }
  }

  void _reloadPlayer() {
    HapticFeedback.lightImpact();
    _fallbackReloadTimer?.cancel();
    _loadingTimeoutTimer?.cancel();
    setState(() {
      _playerEpoch++;
      _isReloading = true;
      _isPlayerLoading = true;
      _playerError = null;
      _loadingMessage = 'Reloading YouTube player…';
    });
    _initYouTubeController();
    if (_ytController == null) {
      _fallbackReloadTimer = Timer(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        setState(() {
          _isPlayerLoading = false;
          _isReloading = false;
        });
      });
    }
  }

  NavigationDecision _decideInAppNavigation(
    YoutubePlayerController controller,
    Uri? uri,
  ) {
    if (uri == null) return NavigationDecision.prevent;

    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'vnd.youtube' || scheme == 'youtube') {
      return NavigationDecision.prevent;
    }

    final queryParams = uri.queryParameters;
    final host = uri.host.toLowerCase();
    final path = uri.path;
    final featureName = queryParams['feature'];

    if (featureName == 'emb_rel_pause' ||
        featureName == 'emb_rel_end' ||
        featureName == 'emb_info' ||
        path == '/watch') {
      final nextId =
          queryParams['v'] ?? VideoCatalog.extractYoutubeId(uri.toString());
      if (nextId != null && nextId.isNotEmpty) {
        controller.loadVideoById(videoId: nextId);
      }
      return NavigationDecision.prevent;
    }

    if (featureName == 'emb_title' ||
        featureName == 'emb_logo' ||
        featureName == 'social' ||
        featureName == 'wl_button' ||
        host.contains('facebook') ||
        host.contains('twitter') ||
        host == 'youtu.be') {
      return NavigationDecision.prevent;
    }

    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS) &&
        !uri.path.startsWith('/watch')) {
      return NavigationDecision.navigate;
    }

    if (uri.scheme == 'about' ||
        uri.scheme == 'data' ||
        uri.path.contains('/embed/')) {
      return NavigationDecision.navigate;
    }

    return NavigationDecision.prevent;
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
    _loadingTimeoutTimer?.cancel();
    _fallbackReloadTimer?.cancel();
    _playerSub?.cancel();
    final controller = _ytController;
    _ytController = null;
    if (controller != null) {
      unawaited(controller.close());
    }
    super.dispose();
  }

  void _switchLesson(YouTubeLesson lesson) {
    HapticFeedback.selectionClick();
    final ratio = ref.read(videosControllerProvider).progressFor(lesson);
    final resumeSec = (lesson.totalSeconds * ratio).round();
    final hasEmbeddedPlayer = _ytController != null;
    setState(() {
      _current = lesson;
      _currentSeconds = resumeSec;
      _isPlaying = true;
      _isReloading = false;
      _playerError = null;
      _isPlayerLoading = hasEmbeddedPlayer;
      _loadingMessage = 'Loading next video…';
    });
    if (hasEmbeddedPlayer) {
      _armLoadingTimeout();
      _ytController?.loadVideoById(
        videoId: lesson.youtubeId,
        startSeconds: resumeSec > 0 ? resumeSec.toDouble() : null,
      );
    }
    _startTicker();
  }

  void _seekTo(int seconds) {
    final target = seconds.clamp(0, _current.totalSeconds);
    setState(() {
      _currentSeconds = target;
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
                  MkPressScale(
                    onTap: _isReloading ? null : _reloadPlayer,
                    child: Tooltip(
                      message: 'Reload player',
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _isPlayerLoading
                              ? MkColors.primaryInk
                              : MkColors.pureWhite,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  MkColors.softViolet.withValues(alpha: 0.12),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: _buildSpinnerOrIcon(
                          active: _isPlayerLoading,
                          icon: Icons.refresh_rounded,
                          activeIcon: Icons.sync_rounded,
                          color: _isPlayerLoading
                              ? MkColors.pureWhite
                              : MkColors.primaryInk,
                          size: 20,
                        ),
                      ),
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
                            // '${_current.instructor} · ${_current.views}',
                            _current.instructor,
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
                                        child: MkYouTubeThumbnail(
                                          youtubeIdOrUrl: l.youtubeId,
                                          primaryThumbnailUrl:
                                              l.customThumbnailUrl,
                                          fit: BoxFit.cover,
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
                                            l.instructor,
                                            // '${l.instructor} · ${l.durationLabel}',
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

  Widget _buildSpinnerOrIcon({
    required bool active,
    required IconData icon,
    required IconData activeIcon,
    required Color color,
    required double size,
  }) {
    if (!active) {
      return Icon(icon, color: color, size: size);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      return Icon(activeIcon, color: color, size: size);
    }
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        strokeWidth: 2.2,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }

  Widget _buildPlayerStage({
    required Widget mediaChild,
    double aspectRatio = 16 / 9,
  }) {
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
          aspectRatio: aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              mediaChild,
              if (_isPlayerLoading) _buildPlayerLoadingOverlay(),
              if (!_isPlayerLoading && _playerError != null)
                _buildPlayerErrorOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerLoadingOverlay() {
    final animationsDisabled = MediaQuery.disableAnimationsOf(context);
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          MkYouTubeThumbnail(
            youtubeIdOrUrl: _current.youtubeId,
            primaryThumbnailUrl: _current.customThumbnailUrl,
            fit: BoxFit.cover,
            showLoadingShimmer: false,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  MkColors.primaryInk.withValues(alpha: 0.78),
                  MkColors.royalViolet.withValues(alpha: 0.68),
                ],
              ),
            ),
          ),
          const Opacity(
            opacity: 0.24,
            child: MkSkeletonBox(
              height: double.infinity,
              borderRadius: BorderRadius.zero,
            ),
          ),
          Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: MkColors.primaryInk.withValues(alpha: 0.82),
                  borderRadius: MkRadii.lgAll,
                  border: Border.all(
                    color: MkColors.pureWhite.withValues(alpha: 0.24),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: MkColors.pureWhite.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: animationsDisabled
                          ? const Icon(
                              Icons.sync_rounded,
                              color: MkColors.champagne,
                              size: 24,
                            )
                          : const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  MkColors.champagne,
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _loadingMessage,
                      textAlign: TextAlign.center,
                      style: MkTypography.label.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: MkColors.pureWhite,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _current.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: MkTypography.caption.copyWith(
                        fontSize: 11,
                        color: MkColors.pureWhite.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
  }

  Widget _buildPlayerErrorOverlay() {
    return Positioned.fill(
      child: Container(
        color: MkColors.primaryInk.withValues(alpha: 0.88),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              color: MkColors.champagne,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              _playerError ?? 'Unable to load player.',
              textAlign: TextAlign.center,
              style: MkTypography.label.copyWith(
                fontSize: 13,
                color: MkColors.pureWhite,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            MkPressScale(
              onTap: _reloadPlayer,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: MkColors.pureWhite,
                  borderRadius: MkRadii.pillAll,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 16,
                      color: MkColors.primaryInk,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Reload Player',
                      style: MkTypography.label.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: MkColors.primaryInk,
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
      return _buildPlayerStage(
        mediaChild: KeyedSubtree(
          key: ValueKey<int>(_playerEpoch),
          child: YoutubePlayer(
            controller: _ytController!,
            aspectRatio: 16 / 9,
          ),
        ),
      );
    }

    final progress = _current.totalSeconds > 0
        ? _currentSeconds / _current.totalSeconds
        : 0.0;

    return _buildPlayerStage(
      aspectRatio: _fullscreen ? 16 / 11 : 16 / 9,
      mediaChild: Stack(
        fit: StackFit.expand,
        children: [
          MkYouTubeThumbnail(
            youtubeIdOrUrl: _current.youtubeId,
            primaryThumbnailUrl: _current.customThumbnailUrl,
            fit: BoxFit.cover,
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
    );
  }
}
