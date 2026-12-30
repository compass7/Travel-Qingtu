import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/widgets/qt_scenic_art.dart';

/// Display slot variant controlling aspect framing, memory decode budget, and legibility scrim.
enum QtCoverVariant {
  /// ~3:1 wide banner for Home "最近定制" Hero card (960x360 WebP + top pill scrim).
  hero,

  /// 1:1 compact thumbnail for Home "已保存计划", Profile inspirations, and Confirm preview.
  thumb,
}

/// Resolves relative backend media paths (e.g. `/v1/media/covers/...`) against [kApiBaseUrl].
String? resolveQtMediaUrl(String? rawUrl) {
  final trimmed = rawUrl?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  final base = kApiBaseUrl.endsWith('/')
      ? kApiBaseUrl.substring(0, kApiBaseUrl.length - 1)
      : kApiBaseUrl;
  final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
  return '$base$path';
}

/// Unified destination landmark cover renderer supporting dual-size Hero & Thumb variants,
/// smooth fade-in over [QtScenicArt] placeholder, and zero-flicker offline fallback.
class QtDestinationCover extends StatelessWidget {
  const QtDestinationCover.hero({
    required this.destination,
    this.imageUrl,
    this.fallbackAssetKey,
    this.showTopScrim = true,
    super.key,
  }) : variant = QtCoverVariant.hero;

  const QtDestinationCover.thumb({
    required this.destination,
    this.imageUrl,
    this.fallbackAssetKey,
    super.key,
  })  : variant = QtCoverVariant.thumb,
        showTopScrim = false;

  final String destination;
  final String? imageUrl;
  final String? fallbackAssetKey;
  final QtCoverVariant variant;
  final bool showTopScrim;

  @override
  Widget build(BuildContext context) {
    final fallback = (fallbackAssetKey != null && fallbackAssetKey!.isNotEmpty)
        ? QtScenicArt(assetKey: fallbackAssetKey!)
        : QtScenicArt.forDestination(destination);
    final resolvedUrl = resolveQtMediaUrl(imageUrl);
    if (resolvedUrl == null) {
      return fallback;
    }

    final isHero = variant == QtCoverVariant.hero;
    final imageWidget = Image.network(
      resolvedUrl,
      fit: BoxFit.cover,
      alignment: isHero ? const Alignment(0, -0.15) : Alignment.center,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: isHero ? 960 : 162,
      cacheHeight: isHero ? null : 162,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return Stack(
          fit: StackFit.expand,
          children: [
            fallback,
            AnimatedOpacity(
              opacity: frame == null ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOut,
              child: child,
            ),
          ],
        );
      },
      errorBuilder: (context, error, stackTrace) => fallback,
    );

    if (!isHero || !showTopScrim) {
      return imageWidget;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        imageWidget,
        // Subtle top scrim keeps frosted QtGlassPill labels legible over bright sky/snow photos.
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 62,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x470F172A),
                    Color(0x000F172A),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
