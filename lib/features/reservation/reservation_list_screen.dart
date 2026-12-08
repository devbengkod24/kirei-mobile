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
import '../../core/widgets/form_fields.dart';
import '../../core/widgets/page_background.dart';
import '../../data/models/reservation.dart';
import 'reservation_controller.dart';
import 'reservation_detail_screen.dart';
import 'widgets.dart';

enum _Tab { aktif, draft, riwayat }

class ReservationListScreen extends ConsumerStatefulWidget {
  const ReservationListScreen({super.key, this.initialTab});

  /// "draft" / "riwayat" untuk membuka tab tertentu.
  final String? initialTab;

  @override
  ConsumerState<ReservationListScreen> createState() =>
      _ReservationListScreenState();
}

class _ReservationListScreenState extends ConsumerState<ReservationListScreen> {
  late _Tab _tab = switch (widget.initialTab) {
    'draft' => _Tab.draft,
    'riwayat' => _Tab.riwayat,
    _ => _Tab.aktif,
  };
  ReservationCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(reservationsProvider);
    bool matches(Reservation r) => _filter == null || r.category == _filter;
    final drafts = all.where((r) => r.status.isDraft).toList();

    final List<Widget> body;
    switch (_tab) {
      case _Tab.aktif:
        final now = DateTime.now();
        final active = all.where((r) => r.status.isActive && matches(r)).toList()
          ..sort((a, b) => a.start.compareTo(b.start));
        final today = active.where((r) => Fmt.isSameDay(r.start, now)).toList();
        final later = active.where((r) => !Fmt.isSameDay(r.start, now)).toList();
        body = [
          if (active.isEmpty)
            const EmptyState(message: 'Belum ada reservasi aktif.'),
          if (today.isNotEmpty) ...[
            _GroupLabel('Hari ini'),
            for (final r in today) ActiveReservationCard(reservation: r),
          ],
          if (later.isNotEmpty) ...[
            _GroupLabel('Akan datang'),
            for (final r in later) ActiveReservationCard(reservation: r),
          ],
        ];
      case _Tab.draft:
        final list = drafts.where(matches).toList();
        body = [
          const InfoBox(
            text:
                'Email konfirmasi telah dikirim. Lengkapi dan ajukan draft sebelum tenggat waktu habis.',
          ),
          if (list.isEmpty) const EmptyState(message: 'Tidak ada draft.'),
          for (final r in list) _DraftCard(reservation: r),
        ];
      case _Tab.riwayat:
        final list = all.where((r) => r.status.isHistory && matches(r)).toList()
          ..sort((a, b) => b.start.compareTo(a.start));
        body = [
          if (list.isEmpty) const EmptyState(message: 'Belum ada riwayat.'),
          for (final r in list) _HistoryCard(reservation: r),
        ];
    }

    return PageBackground(
      fullGradient: true,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const MainTopBar(trailing: BellButton()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Reservasi',
                            style: AppText.semi(20, Colors.black)),
                      ),
                      TextButton.icon(
                        onPressed: () => context.go('/buat'),
                        icon: const Icon(Icons.add, size: 18, color: AppColors.navy),
                        label: Text('Buat',
                            style: AppText.semi(13, AppColors.navy)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Segmented(
                    current: _tab,
                    draftCount: drafts.length,
                    onChanged: (t) => setState(() => _tab = t),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChipPill(
                          label: 'Semua',
                          selected: _filter == null,
                          onTap: () => setState(() => _filter = null),
                        ),
                        for (final c in ReservationCategory.values) ...[
                          const SizedBox(width: 8),
                          ChoiceChipPill(
                            label: c.label,
                            selected: _filter == c,
                            onTap: () => setState(() => _filter = c),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final w in body) ...[w, const SizedBox(height: 12)],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppText.semi(12, AppColors.text500));
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.current,
    required this.draftCount,
    required this.onChanged,
  });

  final _Tab current;
  final int draftCount;
  final ValueChanged<_Tab> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget seg(_Tab t, String label) {
      final sel = t == current;
      return Expanded(
        child: Material(
          color: sel ? AppColors.navy : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onChanged(t),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: Text(
                  label,
                  style: sel
                      ? AppText.semi(13, Colors.white)
                      : AppText.regular(13, AppColors.text600),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          seg(_Tab.aktif, 'Aktif'),
          const SizedBox(width: 4),
          seg(_Tab.draft, 'Draft ($draftCount)'),
          const SizedBox(width: 4),
          seg(_Tab.riwayat, 'Riwayat'),
        ],
      ),
    );
  }
}

/// Kartu reservasi aktif (Hari ini / Akan datang).
class ActiveReservationCard extends ConsumerWidget {
  const ActiveReservationCard({super.key, required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = reservation;
    final approved = r.status == ReservationStatus.disetujui;
    return AppCard(
      onTap: () => context.go('/reservasi/${r.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(r.title, style: AppText.semi(14, Colors.black)),
              ),
              StatusChip(
                text: r.status.label,
                background: r.status.background,
                foreground: r.status.foreground,
              ),
            ],
          ),
          const SizedBox(height: 8),
          IconLine(
            icon: 'ic_clock_gray',
            text:
                '${Fmt.dateShort(r.start)} · ${Fmt.timeRange(r.start, r.end)} WIB',
          ),
          const SizedBox(height: 6),
          IconLine(icon: 'ic_pin_small', text: r.place),
          if (r.supportsRecording) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.blueTint,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppSvg('ic_mic_small', size: 13),
                  const SizedBox(width: 4),
                  Text('Ringkasan rapat aktif',
                      style: AppText.medium(11, AppColors.navy)),
                ],
              ),
            ),
          ],
          if (r.status == ReservationStatus.menunggu) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const AppSvg('ic_alert_small', size: 13),
                const SizedBox(width: 6),
                Text('Menunggu persetujuan admin',
                    style: AppText.regular(12, AppColors.warning)),
              ],
            ),
          ],
          if (approved && r.supportsRecording) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Detail',
                    variant: ButtonVariant.outline,
                    onPressed: () => context.go('/reservasi/${r.id}'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: r.kiokuMeetingId != null
                        ? 'Lihat Notulen'
                        : 'Aktifkan Perekaman',
                    onPressed: () {
                      if (r.kiokuMeetingId != null) {
                        context.push('/kioku/notulen/${r.kiokuMeetingId}');
                      } else {
                        startRecordingFlow(context, ref, r);
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DraftCard extends ConsumerWidget {
  const _DraftCard({required this.reservation});

  final Reservation reservation;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Batalkan draft?', style: AppText.semi(16, Colors.black)),
        content: Text('Draft "${reservation.title}" akan dihapus.',
            style: AppText.regular(13, AppColors.text600)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Tidak', style: AppText.medium(13, AppColors.navy))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Ya, hapus', style: AppText.medium(13, AppColors.danger))),
        ],
      ),
    );
    if (ok == true) {
      ref.read(reservationsProvider.notifier).remove(reservation.id);
      if (context.mounted) showSnack(context, 'Draft dihapus.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = reservation;
    final local = r.status == ReservationStatus.draftLocal;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (local) ...[
            InfoBox(
              radius: 8,
              child: Text('Tersimpan di perangkat, ruang belum di pesan',
                  style: AppText.bold(12, AppColors.navy)),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: Text(r.title, style: AppText.semi(16, Colors.black)),
              ),
              if (r.draftDeadline != null)
                Ticker(builder: (context, now) {
                  final left = r.draftDeadline!.difference(now);
                  final urgent = local || left < const Duration(hours: 2);
                  return StatusChip(
                    text: Fmt.clock(left.isNegative ? Duration.zero : left),
                    fontSize: 20,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    background:
                        urgent ? const Color(0xFFFFE5E5) : AppColors.blueTint,
                    foreground: urgent ? AppColors.danger : AppColors.navy,
                  );
                }),
            ],
          ),
          const SizedBox(height: 8),
          Text(
              '${Fmt.dateMedium(r.start)} · ${Fmt.timeRange(r.start, r.end)} WIB',
              style: AppText.regular(12, AppColors.text600)),
          const SizedBox(height: 8),
          Text(r.place, style: AppText.regular(12, AppColors.text600)),
          if (r.purpose != null) ...[
            const SizedBox(height: 8),
            Text('Keperluan: ${r.purpose}',
                style: AppText.regular(12, AppColors.text600)),
          ],
          if (r.isMeetingRoom) ...[
            const SizedBox(height: 8),
            SummaryToggleRow(
              value: r.meetingSummary,
              onChanged: (v) => ref
                  .read(reservationsProvider.notifier)
                  .upsert(r.copyWith(meetingSummary: v)),
            ),
            const SizedBox(height: 8),
            SummaryInfoBox(active: r.meetingSummary),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.divider)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Batal',
                    height: 33,
                    variant: ButtonVariant.dangerOutline,
                    onPressed: () => _cancel(context, ref),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Edit',
                    height: 33,
                    variant: ButtonVariant.outline,
                    onPressed: () => context.push('/form/detail', extra: r),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Pesan',
                    height: 33,
                    variant: ButtonVariant.outline,
                    onPressed: () {
                      ref.read(reservationsProvider.notifier).submit(r.id);
                      context.push('/status/berhasil');
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final dateText = r.category == ReservationCategory.kendaraan
        ? '${Fmt.dateCompact(r.start)} · ${r.destination ?? ''}'
        : '${Fmt.dateCompact(r.start)} · ${Fmt.timeRange(r.start, r.end)}';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(r.title, style: AppText.semi(14, Colors.black)),
              ),
              StatusChip(
                text: r.status.label,
                background: r.status.background,
                foreground: r.status.foreground,
              ),
            ],
          ),
          const SizedBox(height: 8),
          IconLine(icon: 'ic_clock_gray', text: dateText),
          const SizedBox(height: 6),
          IconLine(icon: 'ic_pin_small', text: r.place),
          if (r.kiokuMeetingId != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () => context.push('/kioku/notulen/${r.kiokuMeetingId}'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Lihat notulen rapat',
                      style: AppText.semi(12, AppColors.navy)),
                  const SizedBox(width: 4),
                  const AppSvg('ic_chevron_right', size: 14),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
