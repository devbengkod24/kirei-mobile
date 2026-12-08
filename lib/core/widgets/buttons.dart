import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

enum ButtonVariant { primary, outline, danger, dangerOutline }

/// "Kioku/Button" — tombol persegi membulat (radius 8).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ButtonVariant.primary,
    this.loading = false,
    this.height,
    this.radius = 8,
    this.expand = true,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final bool loading;
  final double? height;
  final double radius;
  final bool expand;

  /// Warna utama khusus (mis. navy beranda `AppColors.navyBrand`).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final main = color ??
        (variant == ButtonVariant.danger ||
                variant == ButtonVariant.dangerOutline
            ? AppColors.danger
            : AppColors.navy);
    final filled =
        variant == ButtonVariant.primary || variant == ButtonVariant.danger;
    final disabled = onPressed == null || loading;

    final child = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: filled ? Colors.white : main,
            ),
          )
        : Text(
            label,
            textAlign: TextAlign.center,
            style: AppText.medium(14, filled ? Colors.white : main),
          );

    final button = Opacity(
      opacity: onPressed == null && !loading ? 0.4 : 1,
      child: Material(
        color: filled ? main : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: filled ? BorderSide.none : BorderSide(color: main),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled ? null : onPressed,
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(
                horizontal: 16, vertical: height == null ? 12 : 0),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Tombol pil (radius penuh) yang dipakai di login & halaman status.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outline = false,
    this.loading = false,
    this.height = 48,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool outline;
  final bool loading;
  final double height;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: label,
      onPressed: onPressed,
      loading: loading,
      height: height,
      radius: 999,
      color: AppColors.navyBrand,
      variant: outline ? ButtonVariant.outline : ButtonVariant.primary,
    );
  }
}
