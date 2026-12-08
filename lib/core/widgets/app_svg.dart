import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Ikon/ilustrasi SVG dari folder `assets/figma/`.
class AppSvg extends StatelessWidget {
  const AppSvg(
    this.name, {
    super.key,
    this.size,
    this.width,
    this.height,
    this.color,
    this.fit = BoxFit.contain,
  });

  /// Nama file tanpa ekstensi, mis. `ic_mic`.
  final String name;
  final double? size;
  final double? width;
  final double? height;
  final Color? color;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/figma/$name.svg',
      width: width ?? size,
      height: height ?? size,
      fit: fit,
      colorFilter:
          color == null ? null : ColorFilter.mode(color!, BlendMode.srcIn),
    );
  }
}

/// Gambar PNG dari folder `assets/figma/`.
class AppImage extends StatelessWidget {
  const AppImage(this.name, {super.key, this.width, this.height, this.fit});

  final String name;
  final double? width;
  final double? height;
  final BoxFit? fit;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/figma/$name.png',
        width: width,
        height: height,
        fit: fit,
      );
}
