import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_svg.dart';
import 'auth_controller.dart';

/// Layar "Loading" dengan logo SIMPUL. Memulihkan sesi lalu router
/// mengarahkan ke beranda atau login.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.wait([
      ref.read(authControllerProvider.notifier).restore(),
      Future<void>.delayed(const Duration(milliseconds: 1200)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    TextStyle logoStyle;
    try {
      logoStyle = GoogleFonts.getFont('Special Gothic Expanded One',
          fontSize: 28.35, color: AppColors.navyBrand);
    } catch (_) {
      logoStyle = GoogleFonts.poppins(
          fontSize: 28.35,
          fontWeight: FontWeight.w800,
          color: AppColors.navyBrand);
    }
    return Scaffold(
      backgroundColor: AppColors.bgPageAlt,
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 431,
            child: RotatedBox(
              quarterTurns: 2,
              child: AppSvg('bg_top_tall', fit: BoxFit.fill),
            ),
          ),
          const Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 431,
            child: AppSvg('bg_bottom_tall', fit: BoxFit.fill),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppSvg('simpul_mark', width: 134, height: 126.6),
                const SizedBox(height: 10),
                Text('SIMPUL', style: logoStyle),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, c) => Stack(
              children: [
                Positioned(
                  left: c.maxWidth * 0.641,
                  top: c.maxHeight * 0.5628,
                  width: c.maxWidth * 0.0594,
                  height: c.maxHeight * 0.0278,
                  child: const AppSvg('simpul_sparkle'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
