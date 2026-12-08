import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Gaya teks Poppins sesuai Figma. Pakai `AppText.style(...)` atau helper singkat.
class AppText {
  AppText._();

  static TextStyle style(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.text900,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle regular(double size, [Color color = AppColors.text900]) =>
      style(size, color: color);
  static TextStyle medium(double size, [Color color = AppColors.text900]) =>
      style(size, weight: FontWeight.w500, color: color);
  static TextStyle semi(double size, [Color color = AppColors.text900]) =>
      style(size, weight: FontWeight.w600, color: color);
  static TextStyle bold(double size, [Color color = AppColors.text900]) =>
      style(size, weight: FontWeight.w700, color: color);

  /// Label kecil huruf kapital di atas field form (mis. "GEDUNG").
  static TextStyle fieldLabel() => medium(11, AppColors.navy);
}
