import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_svg.dart';

/// Membangun ulang anak setiap detik (untuk hitung mundur / jam rekaman).
class Ticker extends StatefulWidget {
  const Ticker({super.key, required this.builder});

  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<Ticker> createState() => _TickerState();
}

class _TickerState extends State<Ticker> {
  late Timer _t;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now);
}

/// Saklar kecil "ON/OFF" Ringkasan Rapat.
class SummaryToggle extends StatelessWidget {
  const SummaryToggle({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: SizedBox(
        width: 64,
        height: 17,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(value ? 'ON' : 'OFF',
                style: AppText.medium(11, value ? AppColors.navy : AppColors.text500)),
            const SizedBox(width: 6),
            if (value)
              const AppSvg('toggle_on', width: 37, height: 16.8)
            else
              Container(
                width: 37,
                height: 16.8,
                padding: const EdgeInsets.all(2),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Container(
                  width: 12.8,
                  height: 12.8,
                  decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Label "RINGKASAN RAPAT ⓘ" + saklar.
class SummaryToggleRow extends StatelessWidget {
  const SummaryToggleRow({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('RINGKASAN RAPAT', style: AppText.medium(11, AppColors.navy)),
        const SizedBox(width: 2),
        Tooltip(
          message:
              'Kioku merekam rapat lalu membuat transkrip, ringkasan, dan action items otomatis.',
          triggerMode: TooltipTriggerMode.tap,
          child: const AppSvg('ic_info_circle', size: 12),
        ),
        const Spacer(),
        SummaryToggle(value: value, onChanged: onChanged),
      ],
    );
  }
}

/// Kotak info Ringkasan Rapat dengan teks tebal di depan.
class SummaryInfoBox extends StatelessWidget {
  const SummaryInfoBox({super.key, required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.blueTint,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: active
                  ? 'Ringkasan Rapat aktif. '
                  : 'Ringkasan Rapat nonaktif. ',
              style: AppText.bold(12, AppColors.navy),
            ),
            TextSpan(
              text:
                  'Setelah reservasi diajukan, pilihan ini terkunci dan tidak bisa diubah.',
              style: AppText.regular(12, AppColors.navy),
            ),
          ],
        ),
      ),
    );
  }
}

/// Indikator tahapan 1 · 2 · 3 di form reservasi ruangan.
class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.current});

  /// 1, 2, atau 3.
  final int current;

  @override
  Widget build(BuildContext context) {
    const labels = ['Lokasi & waktu', 'Pilih ruang', 'Detail'];
    final children = <Widget>[];
    for (var i = 0; i < 3; i++) {
      final step = i + 1;
      final reached = step <= current;
      if (i > 0) {
        children.add(Container(
          width: 6,
          height: 2,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          color: step <= current ? AppColors.navy : AppColors.border,
        ));
      }
      children.addAll([
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: reached ? AppColors.navy : AppColors.border,
            shape: BoxShape.circle,
          ),
          child: Text('$step',
              style: AppText.semi(11, reached ? Colors.white : AppColors.text500)),
        ),
        const SizedBox(width: 4),
        Text(
          labels[i],
          style: step == current
              ? AppText.semi(10, AppColors.navy)
              : reached
                  ? AppText.regular(10, AppColors.navy)
                  : AppText.regular(10, AppColors.text400),
        ),
      ]);
    }
    return Row(children: children);
  }
}

/// Area tombol di bawah form (putih, garis atas).
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: SafeArea(top: false, child: child),
    );
  }
}
