import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_bars.dart';
import '../../core/widgets/app_svg.dart';
import '../../core/widgets/common.dart';
import '../../data/api/api_client.dart';
import '../../data/models/kioku.dart';
import '../../data/models/reservation.dart';
import '../reservation/reservation_controller.dart';
import 'processing_controller.dart';

/// Badge status Kioku (MENUNGGU RAPAT / MEMPROSES / SIAP / GAGAL).
class KiokuBadge extends StatelessWidget {
  const KiokuBadge(this.badge, {super.key});

  final NotulenBadge badge;

  @override
  Widget build(BuildContext context) => StatusChip(
        text: badge.label,
        fontSize: 12,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        background: badge.background,
        foreground: badge.foreground,
      );
}

String _dateTime(DateTime d) =>
    '${DateFormat('EEEE, d MMM y', 'id_ID').format(d)} · ${DateFormat('HH.mm').format(d)}';

/// Tab "Kioku": daftar notulen rapat.
class NotulenListScreen extends ConsumerStatefulWidget {
  const NotulenListScreen({super.key});

  @override
  ConsumerState<NotulenListScreen> createState() => _NotulenListScreenState();
}

class _NotulenListScreenState extends ConsumerState<NotulenListScreen> {
  Timer? _refresh;

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  void _scheduleRefreshIfProcessing(List<MeetingSummaryItem> items) {
    final processing = items.any((m) => m.processing.isProcessing);
    if (processing && _refresh == null) {
      _refresh = Timer.periodic(const Duration(seconds: 10), (_) {
        if (mounted) ref.invalidate(meetingsListProvider);
      });
    } else if (!processing) {
      _refresh?.cancel();
      _refresh = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final meetings = ref.watch(meetingsListProvider);
    final reservations = ref.watch(reservationsProvider);
    final waiting = reservations
        .where((r) =>
            r.supportsRecording &&
            r.status.isActive &&
            r.kiokuMeetingId == null &&
            r.end.isAfter(DateTime.now()))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));

    ref.listen<AsyncValue<List<MeetingSummaryItem>>>(meetingsListProvider,
        (_, next) => next.whenData(_scheduleRefreshIfProcessing));

    final children = <Widget>[
      Text('Notulen Rapat', style: AppText.semi(20, Colors.black)),
      const InfoBox(
        text:
            'Hanya Anda yang dapat melihat hasil rekaman. Unduh PDF untuk membagikan ke peserta rapat.',
      ),
      for (final r in waiting) _WaitingItem(r),
      ...meetings.when(
        data: (items) => [
          if (items.isEmpty && waiting.isEmpty)
            const EmptyState(
                message:
                    'Belum ada notulen. Aktifkan Kioku pada reservasi meeting room untuk merekam rapat.'),
          for (final m in items) _MeetingItem(m),
        ],
        loading: () => [
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
        error: (e, _) => [
          EmptyState(
            message: ApiException.from(e).message,
            actionLabel: 'Coba lagi',
            onAction: () => ref.invalidate(meetingsListProvider),
          ),
        ],
      ),
    ];

    return Stack(
      children: [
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
        SafeArea(
          bottom: false,
          child: Column(
            children: [
              const MainTopBar(trailing: BellButton()),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(meetingsListProvider);
                    await ref
                        .read(meetingsListProvider.future)
                        .catchError((_) => <MeetingSummaryItem>[]);
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: children.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (_, i) => children[i],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ItemShell extends StatelessWidget {
  const _ItemShell({
    required this.badge,
    required this.title,
    required this.line1,
    required this.line2,
    required this.onTap,
    this.error,
  });

  final NotulenBadge badge;
  final String title;
  final String line1;
  final String line2;
  final VoidCallback onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KiokuBadge(badge),
                    const SizedBox(height: 4),
                    Text(title, style: AppText.semi(14, Colors.black)),
                    const SizedBox(height: 4),
                    Text(line1, style: AppText.regular(12, AppColors.text600)),
                    const SizedBox(height: 4),
                    Text(line2, style: AppText.regular(12, AppColors.text500)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const AppSvg('ic_chevron_gray', size: 18),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: 6),
            Text(error!, style: AppText.regular(11, AppColors.danger)),
          ],
        ],
      ),
    );
  }
}

class _WaitingItem extends StatelessWidget {
  const _WaitingItem(this.r);

  final Reservation r;

  @override
  Widget build(BuildContext context) => _ItemShell(
        badge: NotulenBadge.menungguRapat,
        title: r.title,
        line1: _dateTime(r.start),
        line2: r.roomCode ?? r.place,
        onTap: () => context.go('/reservasi/${r.id}'),
      );
}

class _MeetingItem extends StatelessWidget {
  const _MeetingItem(this.m);

  final MeetingSummaryItem m;

  @override
  Widget build(BuildContext context) => _ItemShell(
        badge: m.badge,
        title: m.title,
        line1: _dateTime(m.scheduledAt),
        line2: m.location ?? '-',
        error: m.processing == ProcessingStatus.failed
            ? 'Rekaman gagal diproses. Ketuk untuk melihat detail & coba lagi.'
            : null,
        onTap: () => context.push('/kioku/notulen/${m.id}'),
      );
}
