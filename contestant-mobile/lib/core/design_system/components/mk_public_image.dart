import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

/// Bundled Miss Karnataka editorial assets used when backend campaign/schedule/
/// winner media IDs are not configured yet or while remote imagery loads.
class MkEditorialAssets {
  const MkEditorialAssets._();

  static const String heroEdition = 'assets/images/hero_edition.jpg';
  static const String eventAudition = 'assets/images/event_audition.jpg';
  static const String eventGala = 'assets/images/event_gala.jpg';
  static const String winnerPortrait1 = 'assets/images/winner_portrait_1.jpg';
  static const String winnerPortrait2 = 'assets/images/winner_portrait_2.jpg';

  static String forScheduleType(String scheduleType, {int seed = 0}) {
    final upper = scheduleType.toUpperCase();
    if (upper.contains('FINALE') ||
        upper.contains('GALA') ||
        upper.contains('BROADCAST')) {
      return eventGala;
    }
    if (upper.contains('AUDITION') ||
        upper.contains('ORIENTATION') ||
        upper.contains('WORKSHOP')) {
      return eventAudition;
    }
    return seed.isEven ? eventGala : eventAudition;
  }

  static String forWinner({int index = 0, String? seed}) {
    final picker = seed != null && seed.trim().isNotEmpty
        ? seed.trim().hashCode.abs()
        : index.abs();
    return picker.isEven ? winnerPortrait1 : winnerPortrait2;
  }
}

/// Bundled editorial image with safe fallback rendering if an asset fails.
class MkEditorialAssetImage extends StatelessWidget {
  const MkEditorialAssetImage({
    super.key,
    required this.assetPath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.fallback,
  });

  final String assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      errorBuilder: (_, __, ___) => fallback ?? const SizedBox.shrink(),
    );
  }
}

/// Cached network image wrapper for public edition and showcase media.
class MkPublicImage extends StatelessWidget {
  const MkPublicImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit,
    this.alignment = Alignment.center,
    this.placeholder,
    this.errorWidget,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Alignment alignment;
  final Widget Function(BuildContext context, String url)? placeholder;
  final Widget Function(BuildContext context, String url, Object error)?
      errorWidget;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      placeholder: placeholder,
      errorWidget: errorWidget,
    );
  }
}
