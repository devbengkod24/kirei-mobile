import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_bars.dart';
import '../../core/widgets/app_svg.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import 'recording_controller.dart';

/// "HP · sedang merekam" + varian hitung mundur 15 menit.
class RecordingScreen extends ConsumerStatefulWidget {
  const RecordingScreen({super.key});

  @override
  ConsumerState<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends ConsumerState<RecordingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);
  bool _finishing = false;

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _confirmFinish() async {
    final ok = await showAppSheet<bool>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Selesaikan rekaman?', style: AppText.semi(18, Colors.black)),
          const SizedBox(height: 12),
          Text(
            'Rekaman akan dihentikan dan langsung diproses menjadi transkrip dan notulen. Perekaman tidak bisa dilanjutkan lagi.',
            textAlign: TextAlign.center,
            style: AppText.regular(13, AppColors.text600),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Ya, Selesaikan',
            variant: ButtonVariant.danger,
            onPressed: () => Navigator.pop(ctx, true),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Lanjutkan Merekam',
            variant: ButtonVariant.outline,
            onPressed: () => Navigator.pop(ctx, false),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _finishing = true);
    final session = ref.read(recordingControllerProvider);
    final elapsed = session?.elapsed;
    final res = await ref.read(recordingControllerProvider.notifier).finish();
    if (!mounted) return;
    if (res == null) {
      context.go('/home');
      return;
    }
    context.go('/kioku/proses/${res.reservationId}',
        extra: elapsed);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(recordingControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: Stack(
        children: [
          const Positioned.fill(
            child: RotatedBox(
              quarterTurns: 1,
              child: AppSvg('bg_record', fit: BoxFit.fill),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const BackTopBar(title: 'Perekaman Rapat'),
                Expanded(
                  child: s == null
                      ? Center(
                          child: _finishing
                              ? const CircularProgressIndicator()
                              : Text('Tidak ada rekaman yang berjalan.',
                                  style: AppText.regular(13, AppColors.text500)),
                        )
                      : _body(s),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(RecordingSession s) {
    final r = s.reservation;
    final room = r.roomCode ?? r.place;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (s.pastSchedule) ...[
            _CountdownBanner(left: s.untilAutoStop),
            const SizedBox(height: 20),
          ] else
            const SizedBox(height: 40),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, child) => Transform.scale(
                      scale: 1 + _pulse.value * 0.04,
                      child: child,
                    ),
                    child: Container(
                      width: 160,
                      height: 160,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                          color: AppColors.dangerBg, shape: BoxShape.circle),
                      child: Container(
                        width: 110,
                        height: 110,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                            color: AppColors.danger, shape: BoxShape.circle),
                        child: const AppSvg('ic_mic_white', size: 44),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  StatusChip(
                    text: '● MEREKAM',
                    fontSize: 11,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    background: AppColors.dangerBg,
                    foreground: AppColors.danger,
                  ),
                  const SizedBox(height: 12),
                  Text(Fmt.clock(s.elapsed),
                      style: AppText.semi(40, Colors.black)),
                  const SizedBox(height: 12),
                  Text('${r.title} · $room',
                      textAlign: TextAlign.center,
                      style: AppText.medium(14, AppColors.text900)),
                  const SizedBox(height: 12),
                  Text('Jadwal ${Fmt.timeRange(r.start, r.end)} WIB',
                      style: AppText.regular(12, AppColors.text500)),
                  const SizedBox(height: 20),
                  const InfoBox(
                    padding: EdgeInsets.all(12),
                    text:
                        'Anda boleh menutup aplikasi. HP ini tetap merekam sampai Anda menekan “Selesaikan Rekaman” atau waktu habis.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          AppButton(
            label: 'Selesaikan Rekaman',
            variant: ButtonVariant.danger,
            loading: _finishing,
            onPressed: _confirmFinish,
          ),
        ],
      ),
    );
  }
}

class _CountdownBanner extends StatelessWidget {
  const _CountdownBanner({required this.left});

  final Duration left;

  @override
  Widget build(BuildContext context) {
    final urgent = left <= const Duration(minutes: 5);
    final fg = urgent ? AppColors.danger : AppColors.warning;
    final bg = urgent ? AppColors.dangerBg : AppColors.warningBg;
    final t = Fmt.countdown(left);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          AppSvg('ic_timer', size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Waktu reservasi telah berakhir',
                    style: AppText.semi(13, fg)),
                const SizedBox(height: 2),
                Text('Rekaman berhenti otomatis dalam $t',
                    style: AppText.regular(12, fg)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(t, style: AppText.semi(20, fg)),
        ],
      ),
    );
  }
}
