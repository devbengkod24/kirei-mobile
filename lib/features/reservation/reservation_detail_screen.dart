import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_bars.dart';
import '../../core/widgets/app_svg.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/page_background.dart';
import '../../data/models/reservation.dart';
import '../kioku/processing_controller.dart';
import '../kioku/recording_controller.dart';
import '../status/status_screens.dart';
import 'reservation_controller.dart';
import 'widgets.dart';

/// Kapan perekaman boleh diaktifkan untuk reservasi [r].
enum RecordWindow { notApproved, tooEarly, open, closed }

RecordWindow recordWindow(Reservation r, DateTime now) {
  if (r.status != ReservationStatus.disetujui) return RecordWindow.notApproved;
  final opens = r.start.subtract(AppConfig.recordingOpensBefore);
  final closes = r.end.add(AppConfig.recordingGraceAfterEnd);
  if (now.isBefore(opens)) return RecordWindow.tooEarly;
  if (now.isAfter(closes)) return RecordWindow.closed;
  return RecordWindow.open;
}

/// Tampilkan konfirmasi "Mulai merekam rapat?" lalu mulai merekam.
/// Kalau belum waktunya, buka halaman detail reservasi.
Future<void> startRecordingFlow(
    BuildContext context, WidgetRef ref, Reservation r) async {
  final session = ref.read(recordingControllerProvider);
  if (session != null && session.reservation.id == r.id) {
    context.push('/rekam');
    return;
  }
  if (recordWindow(r, DateTime.now()) != RecordWindow.open) {
    context.go('/reservasi/${r.id}');
    return;
  }
  final room = r.roomCode ?? r.place;
  final autoStop = r.end.add(AppConfig.recordingGraceAfterEnd);
  final start = await showAppSheet<bool>(
    context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
              color: AppColors.dangerBg, shape: BoxShape.circle),
          child: const AppSvg('ic_mic_red', size: 26),
        ),
        const SizedBox(height: 12),
        Text('Mulai merekam rapat?', style: AppText.semi(18, Colors.black)),
        const SizedBox(height: 12),
        Text(
          'HP ini akan mulai merekam rapat di ruang $room. Rekaman berhenti saat Anda menekan “Selesaikan Rekaman”, atau otomatis 15 menit setelah jadwal berakhir (${Fmt.time(autoStop)} WIB).',
          textAlign: TextAlign.center,
          style: AppText.regular(13, AppColors.text600),
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'Ya, Mulai Merekam',
          onPressed: () => Navigator.pop(ctx, true),
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'Batal',
          variant: ButtonVariant.outline,
          onPressed: () => Navigator.pop(ctx, false),
        ),
      ],
    ),
  );
  if (start != true || !context.mounted) return;
  try {
    await ref.read(recordingControllerProvider.notifier).start(r);
    if (context.mounted) context.push('/rekam');
  } on RecordingException catch (e) {
    if (context.mounted) showSnack(context, e.message);
  }
}

class ReservationDetailScreen extends ConsumerWidget {
  const ReservationDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(reservationByIdProvider(id));
    if (r == null) return const NotFoundScreen();

    return PageBackground(
      bottomDecor: 'bg_bottom_detail',
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const BackTopBar(title: 'Detail Reservasi'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _InfoCard(r: r),
                  if (r.supportsRecording) ...[
                    const SizedBox(height: 16),
                    _KiokuCard(r: r),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const AppSvg('ic_lock_small', size: 14),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Pengaturan Ringkasan Rapat tidak dapat diubah setelah reservasi diajukan.',
                            style: AppText.regular(11, AppColors.text400),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.r});

  final Reservation r;

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: Text(label, style: AppText.regular(12, AppColors.text500)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(value, style: AppText.medium(12, AppColors.text900)),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final where = switch (r.category) {
      ReservationCategory.ruangan => [
          r.roomType ?? 'Ruangan',
          [r.building, r.roomCode].whereType<String>().join(', '),
        ].where((s) => s.isNotEmpty).join(' · '),
      ReservationCategory.kendaraan => r.place,
      ReservationCategory.gor => r.place,
    };
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(r.title, style: AppText.semi(16, Colors.black))),
              StatusChip(
                text: r.status.label,
                fontSize: 11,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                background: r.status.background,
                foreground: r.status.foreground,
              ),
            ],
          ),
          _row('Tanggal', Fmt.dateLong(r.start)),
          _row('Waktu', '${Fmt.timeRange(r.start, r.end)} WIB'),
          _row(r.category == ReservationCategory.ruangan ? 'Ruangan' : 'Lokasi',
              where),
          if (r.organization != null) _row('Organisasi', r.organization!),
          if (r.purpose != null) _row('Keperluan', r.purpose!),
          if (r.letterName != null) _row('Surat', r.letterName!),
        ],
      ),
    );
  }
}

class _KiokuCard extends ConsumerWidget {
  const _KiokuCard({required this.r});

  final Reservation r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(recordingControllerProvider);
    final pending = ref.watch(pendingUploadsProvider).valueOrNull ?? const {};
    final room = r.roomCode ?? r.place;

    return Ticker(builder: (context, now) {
      final String body;
      Widget action;
      String? note;
      Color noteColor = AppColors.warning;

      if (session != null && session.reservation.id == r.id) {
        body =
            'Rapat sedang direkam (${Fmt.clock(session.elapsed)}). Buka layar perekaman untuk menyelesaikan rekaman.';
        action = AppButton(
          label: 'Buka Perekaman',
          variant: ButtonVariant.danger,
          onPressed: () => context.push('/rekam'),
        );
      } else if (pending.containsKey(r.id)) {
        body =
            'Rekaman tersimpan di HP ini tetapi belum terunggah ke Kioku.';
        action = AppButton(
          label: 'Unggah Rekaman',
          onPressed: () => context.push('/kioku/proses/${r.id}'),
        );
      } else if (r.kiokuMeetingId != null) {
        body =
            'Rapat sudah direkam. Transkrip, ringkasan, dan action items tersedia di Notulen Rapat.';
        action = AppButton(
          label: 'Lihat Notulen Rapat',
          onPressed: () => context.push('/kioku/notulen/${r.kiokuMeetingId}'),
        );
      } else {
        final w = recordWindow(r, now);
        final opens = r.start.subtract(AppConfig.recordingOpensBefore);
        switch (w) {
          case RecordWindow.open:
            body =
                'Rapat sudah bisa direkam. Pastikan Anda sudah berada di ruangan $room sebelum mengaktifkan.';
          case RecordWindow.tooEarly:
            body =
                'Perekaman memakai mikrofon HP ini dan bisa dimulai saat rapat akan dimulai. Rekaman otomatis berhenti 15 menit setelah jadwal berakhir.';
            note =
                'Dapat diaktifkan mulai ${Fmt.time(opens)} WIB (10 menit sebelum rapat).';
          case RecordWindow.notApproved:
            body =
                'Perekaman tersedia setelah reservasi disetujui admin.';
            note = 'Menunggu persetujuan admin.';
          case RecordWindow.closed:
            body = 'Waktu perekaman untuk rapat ini sudah berakhir.';
            note = 'Rapat tidak direkam.';
            noteColor = AppColors.text500;
        }
        action = AppButton(
          label: 'Aktifkan Perekaman Sekarang',
          onPressed: w == RecordWindow.open
              ? () => startRecordingFlow(context, ref, r)
              : null,
        );
      }

      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                      color: AppColors.blueTint, shape: BoxShape.circle),
                  child: const AppSvg('ic_mic_blue', size: 20),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ringkasan Rapat aktif',
                        style: AppText.semi(14, Colors.black)),
                    const SizedBox(height: 2),
                    Text('Perekam Kioku · Ruang $room',
                        style: AppText.regular(12, AppColors.text500)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(body, style: AppText.regular(12, AppColors.text600)),
            const SizedBox(height: 12),
            action,
            if (note != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: Text(note,
                    textAlign: TextAlign.center,
                    style: AppText.medium(12, noteColor)),
              ),
            ],
          ],
        ),
      );
    });
  }
}
