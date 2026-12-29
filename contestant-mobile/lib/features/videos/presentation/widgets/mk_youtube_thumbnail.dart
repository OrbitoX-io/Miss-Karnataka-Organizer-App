import 'package:flutter/material.dart';
import '../../../../core/design_system/components/mk_skeleton.dart';
import '../../../../core/design_system/tokens/mk_colors.dart';
import '../../data/models/video_models.dart';

/// Displays a YouTube thumbnail with automatic multi-endpoint fallback
/// (`thumbnailUrl` from API -> `img.youtube.com/hqdefault` ->
/// `i.ytimg.com/hqdefault` -> `i.ytimg.com/mqdefault` -> `i.ytimg.com/0.jpg`)
/// and a Pastel Couture stage-gradient placeholder while loading or offline.
class MkYouTubeThumbnail extends StatefulWidget {
  const MkYouTubeThumbnail({
    super.key,
    required this.youtubeIdOrUrl,
    this.primaryThumbnailUrl,
    this.fit = BoxFit.cover,
    this.fallback,
    this.showLoadingShimmer = true,
  });

  final String youtubeIdOrUrl;
  final String? primaryThumbnailUrl;
  final BoxFit fit;
  final Widget? fallback;
  final bool showLoadingShimmer;

  @override
  State<MkYouTubeThumbnail> createState() => _MkYouTubeThumbnailState();
}

class _MkYouTubeThumbnailState extends State<MkYouTubeThumbnail> {
  late List<String> _candidates;
  int _candidateIndex = 0;
  int? _scheduledAdvanceForIndex;

  @override
  void initState() {
    super.initState();
    _rebuildCandidates();
  }

  @override
  void didUpdateWidget(covariant MkYouTubeThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.youtubeIdOrUrl != widget.youtubeIdOrUrl ||
        oldWidget.primaryThumbnailUrl != widget.primaryThumbnailUrl) {
      _rebuildCandidates();
    }
  }

  void _rebuildCandidates() {
    _candidates = VideoCatalog.thumbnailUrlsFor(
      widget.youtubeIdOrUrl,
      customThumbnailUrl: widget.primaryThumbnailUrl,
    );
    _candidateIndex = 0;
    _scheduledAdvanceForIndex = null;
  }

  void _advanceCandidate(int failedIndex) {
    if (_scheduledAdvanceForIndex == failedIndex) return;
    _scheduledAdvanceForIndex = failedIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _candidateIndex != failedIndex) return;
      setState(() {
        _candidateIndex = failedIndex + 1;
      });
    });
  }

  Widget _buildDefaultFallback() {
    return widget.fallback ??
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                MkColors.midnightIndigo,
                MkColors.deepRoyalPlum,
                MkColors.royalViolet,
              ],
            ),
          ),
          child: Center(
            child: Icon(
              Icons.ondemand_video_rounded,
              color: MkColors.pearlLavender,
              size: 28,
            ),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    if (_candidateIndex >= _candidates.length) {
      return _buildDefaultFallback();
    }

    final currentIndex = _candidateIndex;
    final url = _candidates[currentIndex];

    return Image.network(
      url,
      key: ValueKey<String>(url),
      fit: widget.fit,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) {
          return child;
        }
        if (!widget.showLoadingShimmer) {
          return _buildDefaultFallback();
        }
        return const Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [MkColors.midnightIndigo, MkColors.deepRoyalPlum],
                ),
              ),
            ),
            Opacity(
              opacity: 0.35,
              child: MkSkeletonBox(
                height: double.infinity,
                borderRadius: BorderRadius.zero,
              ),
            ),
          ],
        );
      },
      errorBuilder: (_, __, ___) {
        _advanceCandidate(currentIndex);
        return _buildDefaultFallback();
      },
    );
  }
}
