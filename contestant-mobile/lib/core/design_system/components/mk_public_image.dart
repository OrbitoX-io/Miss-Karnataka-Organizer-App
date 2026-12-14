import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_environment.dart';
import '../../network/api_client.dart';

/// Cached network image wrapper that attaches the active Firebase App Check
/// token header when loading public media from the live API origin.
class MkPublicImage extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final env = ref.watch(appEnvironmentProvider);
    final appCheckToken = ref.watch(cachedAppCheckTokenProvider);
    final shouldAttachAppCheck = appCheckToken != null &&
        appCheckToken.isNotEmpty &&
        imageUrl.startsWith(env.apiOrigin);

    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      httpHeaders: shouldAttachAppCheck
          ? <String, String>{'X-Firebase-AppCheck': appCheckToken}
          : null,
      placeholder: placeholder,
      errorWidget: errorWidget,
    );
  }
}
