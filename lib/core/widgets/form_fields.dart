import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'app_svg.dart';

/// Label huruf kapital + isi field (gaya form reservasi Figma).
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.fieldLabel()),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

/// Kotak field putih (radius 10) berisi teks yang bisa diketuk (dropdown,
/// tanggal, jam, upload).
class TapField extends StatelessWidget {
  const TapField({
    super.key,
    required this.text,
    this.placeholder = false,
    this.trailingIcon,
    this.trailing,
    this.onTap,
    this.subtitle,
  });

  final String text;
  final bool placeholder;
  final String? trailingIcon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      style: AppText.regular(
                        14,
                        placeholder ? AppColors.text400 : AppColors.text900,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(subtitle!,
                          style: AppText.regular(12, AppColors.text600)),
                    ],
                  ],
                ),
              ),
              ?trailing,
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                AppSvg(trailingIcon!, size: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Input teks gaya form reservasi (radius 10, border #E5E7EB).
class BoxTextField extends StatelessWidget {
  const BoxTextField({
    super.key,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.obscure = false,
    this.suffix,
    this.radius = 10,
    this.borderColor = AppColors.border,
    this.validator,
    this.onChanged,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? minLines;
  final bool obscure;
  final Widget? suffix;
  final double radius;
  final Color borderColor;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: c),
        );
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      maxLines: obscure ? 1 : maxLines,
      minLines: minLines,
      validator: validator,
      onChanged: onChanged,
      textInputAction: textInputAction,
      style: AppText.regular(14, AppColors.text900),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        hintText: hint,
        hintStyle: AppText.regular(14, AppColors.text400),
        contentPadding: const EdgeInsets.all(12),
        suffixIcon: suffix,
        suffixIconConstraints:
            const BoxConstraints(minWidth: 40, minHeight: 20),
        border: border(borderColor),
        enabledBorder: border(borderColor),
        focusedBorder: border(AppColors.navy),
        errorBorder: border(AppColors.danger),
        focusedErrorBorder: border(AppColors.danger),
        errorStyle: AppText.regular(11, AppColors.danger),
      ),
    );
  }
}

/// Chip pilihan pil (Semua / Ruangan / Kendaraan / GOR, jenis ruangan, dll).
class ChoiceChipPill extends StatelessWidget {
  const ChoiceChipPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.filledWhenSelected = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// true → navy penuh saat dipilih (jenis ruangan); false → outline biru muda
  /// (filter daftar).
  final bool filledWhenSelected;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color border;
    final TextStyle style;
    if (selected && filledWhenSelected) {
      bg = AppColors.navy;
      border = AppColors.navy;
      style = AppText.semi(12, Colors.white);
    } else if (selected) {
      bg = AppColors.blueTint;
      border = AppColors.navy;
      style = AppText.semi(12, AppColors.navy);
    } else {
      bg = Colors.white;
      border = filledWhenSelected ? AppColors.borderStrong : AppColors.border;
      style = AppText.regular(
          12, filledWhenSelected ? AppColors.text700 : AppColors.text600);
    }
    return Material(
      color: bg,
      shape: StadiumBorder(side: BorderSide(color: border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
              horizontal: 12, vertical: filledWhenSelected ? 8 : 6),
          child: Text(label, style: style),
        ),
      ),
    );
  }
}

/// Pilihan dari daftar lewat bottom sheet sederhana.
Future<String?> pickOption(
  BuildContext context, {
  required String title,
  required List<String> options,
  String? selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(title, style: AppText.semi(16, Colors.black)),
          ),
          for (final o in options)
            ListTile(
              title: Text(o, style: AppText.regular(14, AppColors.text900)),
              trailing: o == selected
                  ? const Icon(Icons.check, color: AppColors.navy, size: 20)
                  : null,
              onTap: () => Navigator.of(ctx).pop(o),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
