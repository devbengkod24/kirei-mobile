import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_svg.dart';

/// Latar halaman: warna dasar + gradasi biru + ornamen orbit di bawah,
/// mengikuti frame dekorasi di Figma.
class PageBackground extends StatelessWidget {
  const PageBackground({
    super.key,
    required this.child,
    this.color = AppColors.bgPage,
    this.topGradientHeight,
    this.fullGradient = false,
    this.bottomDecor,
    this.bottomDecorHeight = 214,
  });

  final Widget child;
  final Color color;

  /// Gradasi biru (#B4CCFF → transparan) dari atas setinggi nilai ini.
  final double? topGradientHeight;

  /// Gradasi putih → #CEDDFF sepanjang halaman (halaman daftar).
  final bool fullGradient;

  /// Nama SVG ornamen bawah, mis. `bg_bottom_detail`.
  final String? bottomDecor;
  final double bottomDecorHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color,
      child: Stack(
        children: [
          if (fullGradient)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, AppColors.gradientSoft],
                  ),
                ),
              ),
            ),
          if (topGradientHeight != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topGradientHeight,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.gradientTop, Color(0x00FFFFFF)],
                  ),
                ),
              ),
            ),
          if (bottomDecor != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: bottomDecorHeight,
              child: IgnorePointer(
                child: AppSvg(bottomDecor!, fit: BoxFit.fill),
              ),
            ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}
