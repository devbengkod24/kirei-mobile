import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_bars.dart';
import '../../core/widgets/app_svg.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/page_background.dart';
import '../../data/models/announcement.dart';
import '../../data/models/reservation.dart';
import '../auth/auth_controller.dart';
import '../kioku/recording_controller.dart';
import '../reservation/reservation_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final reservations = ref.watch(reservationsProvider);
    final announcements = ref.watch(announcementsProvider);
    final now = DateTime.now();

    final total = reservations.where((r) => !r.status.isDraft).length;
    final today = reservations
        .where((r) => r.status.isActive && Fmt.isSameDay(r.start, now))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final firstName = (user?.name ?? '').split(' ').first;

    return PageBackground(
      color: AppColors.bgPageAlt,
      topGradientHeight: 210,
      bottomDecor: 'bg_bottom_home',
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MainTopBar(
              titleColor: AppColors.textTitle,
              subtitleColor: AppColors.textMuted,
              trailing: InkWell(
                onTap: () => context.go('/akun'),
                customBorder: const CircleBorder(),
                child: InitialAvatar(name: user?.name ?? '?'),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () =>
                    ref.read(authControllerProvider.notifier).refreshProfile(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    _WelcomeCard(name: firstName.isEmpty ? 'Pengguna' : firstName),
                    const SizedBox(height: 12),
                    _StatsRow(total: total),
                    const SizedBox(height: 12),
                    Text('Menu Reservasi',
                        style: AppText.semi(14, AppColors.textTitle)),
                    const SizedBox(height: 12),
                    const _MenuReservasi(),
                    const SizedBox(height: 12),
                    Text('Reservasi hari ini',
                        style: AppText.semi(14, AppColors.textTitle)),
                    const SizedBox(height: 12),
                    if (today.isEmpty)
                      AppCard(
                        radius: 18,
                        borderColor: AppColors.borderCard,
                        shadow: true,
                        child: Text('Tidak ada reservasi hari ini.',
                            style: AppText.regular(12, AppColors.text600)),
                      )
                    else
                      for (final r in today) ...[
                        _TodayCard(reservation: r),
                        const SizedBox(height: 12),
                      ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const AppSvg('ic_bell', size: 22),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text('Pengumuman terbaru',
                              style: AppText.semi(14, AppColors.textTitle)),
                        ),
                        InkWell(
                          onTap: () => context.push('/pengumuman'),
                          child: Text('Lihat semua',
                              style: AppText.medium(12, AppColors.navyBrand)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final a in announcements.take(2)) ...[
                      _AnnouncementTile(a),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment(-0.82, -0.57),
          end: Alignment(0.82, 0.57),
          colors: [AppColors.navyDeep, AppColors.navyLight],
          stops: [0, 0.877],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
              right: -40, top: -80, child: AppSvg('orbit_160', size: 160)),
          const Positioned(
              right: -74, top: -96, child: AppSvg('orbit_220', size: 220)),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Halo, $name!',
                    style: AppText.style(22,
                        weight: FontWeight.w600,
                        color: Colors.white,
                        height: 32 / 22)),
                const SizedBox(height: 6),
                Text(
                  'Atur reservasimu dan mulai belajar tanpa gangguan.',
                  style: AppText.style(12,
                      color: AppColors.blueSoftText, height: 19 / 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.total});

  final int total;

  Widget _stat(String value, String label, Color bg, Color border, Color fg) {
    return Expanded(
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(value, style: AppText.style(22, weight: FontWeight.w600, color: fg, height: 1)),
            const SizedBox(width: 8),
            Text(label, style: AppText.semi(12, fg)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _stat('$total', 'Total Reservasi', Colors.white, AppColors.borderSoft,
            AppColors.navyBrand),
        if (AppConfig.penaltyEnabled) ...[
          const SizedBox(width: 10),
          _stat('0/3', 'Total Penalti', AppColors.warningBg2,
              AppColors.warningBorder, AppColors.warning),
        ],
      ],
    );
  }
}

class _MenuReservasi extends StatelessWidget {
  const _MenuReservasi();

  @override
  Widget build(BuildContext context) {
    Widget item(String label, String route) => Expanded(
          child: Material(
            color: AppColors.blueTint2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.blueBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push(route),
              child: SizedBox(
                height: 33.4,
                child: Center(
                  child:
                      Text(label, style: AppText.medium(11, AppColors.navyBrand)),
                ),
              ),
            ),
          ),
        );
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          item('Ruangan', '/form/ruangan'),
          const SizedBox(width: 8),
          item('Kendaraan', '/form/kendaraan'),
          const SizedBox(width: 8),
          item('GOR', '/form/gor'),
        ],
      ),
    );
  }
}

class _TodayCard extends ConsumerWidget {
  const _TodayCard({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = reservation;
    final session = ref.watch(recordingControllerProvider);
    final recordingThis = session?.reservation.id == r.id;
    final canKioku =
        r.supportsRecording && r.status == ReservationStatus.disetujui;

    return AppCard(
      radius: 18,
      borderColor: AppColors.borderCard,
      shadow: true,
      onTap: () => context.go('/reservasi/${r.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(r.title, style: AppText.semi(14, AppColors.textTitle)),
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
            icon: 'ic_clock',
            text:
                '${Fmt.timeRange(r.start, r.end)} WIB  ·  ${r.roomType ?? r.category.label} ${r.roomCode ?? ''}'
                    .trim(),
          ),
          if (canKioku) ...[
            const SizedBox(height: 8),
            Material(
              color: recordingThis ? AppColors.dangerBg : AppColors.blueTint,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => recordingThis
                    ? context.push('/rekam')
                    : context.go('/reservasi/${r.id}'),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      AppSvg(recordingThis ? 'ic_mic_red' : 'ic_mic', size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          recordingThis
                              ? 'Kioku sedang merekam · ${Fmt.clock(session!.elapsed)}'
                              : r.kiokuMeetingId != null
                                  ? 'Lihat notulen Kioku'
                                  : 'Aktifkan Kioku',
                          style: AppText.semi(13,
                              recordingThis ? AppColors.danger : AppColors.navyBrand),
                        ),
                      ),
                      const AppSvg('ic_chevron_right', size: 16),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnnouncementTile extends StatelessWidget {
  const _AnnouncementTile(this.a);

  final Announcement a;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 16,
      borderColor: AppColors.borderCard,
      shadow: true,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      onTap: () => context.push('/pengumuman/${a.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusChip(
            text: a.type.label,
            background: a.type.background,
            foreground: a.type.foreground,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          ),
          const SizedBox(height: 4),
          Text(a.title, style: AppText.semi(13, AppColors.textTitle)),
          const SizedBox(height: 4),
          Text(
            'Oleh ${a.author} · ${Fmt.dateCompact(a.time).replaceAll(RegExp(r' \d{4}$'), '')} ${Fmt.time(a.time).replaceAll('.', ':')}',
            style: AppText.regular(11, AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
