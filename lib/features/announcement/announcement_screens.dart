import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_bars.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../core/widgets/page_background.dart';
import '../../data/models/announcement.dart';
import '../reservation/reservation_controller.dart';
import '../status/status_screens.dart';

class AnnouncementListScreen extends ConsumerStatefulWidget {
  const AnnouncementListScreen({super.key});

  @override
  ConsumerState<AnnouncementListScreen> createState() =>
      _AnnouncementListScreenState();
}

class _AnnouncementListScreenState
    extends ConsumerState<AnnouncementListScreen> {
  AnnouncementType? _filter;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(announcementsProvider);
    final list =
        all.where((a) => _filter == null || a.type == _filter).toList();

    return Scaffold(
      body: PageBackground(
        fullGradient: true,
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'Pengumuman'),
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  children: [
                    ChoiceChipPill(
                      label: 'Semua',
                      selected: _filter == null,
                      onTap: () => setState(() => _filter = null),
                    ),
                    for (final t in AnnouncementType.values) ...[
                      const SizedBox(width: 8),
                      ChoiceChipPill(
                        label: t.label,
                        selected: _filter == t,
                        onTap: () => setState(() => _filter = t),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const EmptyState(message: 'Belum ada pengumuman.')
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (_, i) => _AnnouncementCard(list[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard(this.a);

  final Announcement a;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/pengumuman/${a.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusChip(
                text: a.type.label,
                background: a.type.background,
                foreground: a.type.foreground,
              ),
              const Spacer(),
              Text(Fmt.announcementTime(a.time),
                  style: AppText.regular(11, AppColors.text400)),
              if (a.unread) ...[
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                      color: AppColors.danger, shape: BoxShape.circle),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(a.title, style: AppText.semi(15, Colors.black)),
          const SizedBox(height: 6),
          Text(a.preview, style: AppText.regular(12, AppColors.text700)),
          const SizedBox(height: 8),
          Text('Oleh ${a.author}', style: AppText.regular(11, AppColors.text400)),
        ],
      ),
    );
  }
}

class AnnouncementDetailScreen extends ConsumerWidget {
  const AnnouncementDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(announcementsProvider);
    final a = list.where((e) => e.id == id).firstOrNull;
    if (a == null) return const NotFoundScreen();

    final when =
        DateFormat("d MMM y, HH:mm 'WIB'", 'id_ID').format(a.time);
    final body = AppText.style(14, color: AppColors.text900, height: 1.55);

    return Scaffold(
      body: PageBackground(
        fullGradient: true,
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'Pengumuman'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: StatusChip(
                        text: a.type.label,
                        background: a.type.background,
                        foreground: a.type.foreground,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(a.title, style: AppText.semi(22, Colors.black)),
                    const SizedBox(height: 8),
                    Text('Oleh ${a.author} · $when',
                        style: AppText.regular(12, AppColors.text400)),
                    const SizedBox(height: 12),
                    const Divider(color: AppColors.border, height: 1),
                    const SizedBox(height: 12),
                    if (a.bodyIntro != null) Text(a.bodyIntro!, style: body),
                    if (a.bodyQuote != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F3F6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(a.bodyQuote!,
                            style: AppText.style(14,
                                color: AppColors.text600, height: 1.55)),
                      ),
                    ],
                    if (a.bodyOutro != null) ...[
                      const SizedBox(height: 16),
                      Text(a.bodyOutro!, style: body),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
