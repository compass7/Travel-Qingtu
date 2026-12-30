import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Renders one of the 5 glacier-blue vector scenic artworks matched by destination.
class QtScenicArt extends StatelessWidget {
  const QtScenicArt({
    required this.assetKey,
    super.key,
    this.fit = BoxFit.cover,
  });

  factory QtScenicArt.forDestination(String destination, {Key? key}) {
    final keyName = _inferKey(destination);
    return QtScenicArt(assetKey: keyName, key: key);
  }

  final String assetKey;
  final BoxFit fit;

  static String _inferKey(String destination) {
    if (destination.contains('京都') ||
        destination.contains('日本') ||
        destination.contains('冲绳') ||
        destination.contains('东京') ||
        destination.contains('大阪')) {
      return 'kyoto';
    }
    if (destination.contains('大理') ||
        destination.contains('丽江') ||
        destination.contains('杭州') ||
        destination.contains('西湖') ||
        destination.contains('云南')) {
      return 'dali';
    }
    if (destination.contains('冰岛') ||
        destination.contains('阿勒泰') ||
        destination.contains('新疆') ||
        destination.contains('瑞士') ||
        destination.contains('雪山')) {
      return 'iceland';
    }
    return 'custom';
  }

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/artworks/$assetKey.svg',
      fit: fit,
      width: double.infinity,
      height: double.infinity,
    );
  }
}
