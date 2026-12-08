import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_bars.dart';
import '../../core/widgets/app_svg.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/page_background.dart';
import '../../data/api/api_client.dart';
import '../../data/models/kioku.dart';
import '../../data/providers.dart';
import 'notulen_list_screen.dart';
import 'processing_controller.dart';
import 'transcript_pdf.dart';

/// "HP · notulen rapat (detail)": ringkasan, transkrip, pemutar & unduh.
class NotulenDetailScreen extends ConsumerStatefulWidget {
  const NotulenDetailScreen({super.key, required this.meetingId});

  final String meetingId;

  @override
  ConsumerState<NotulenDetailScreen> createState() =>
      _NotulenDetailScreenState();
}

class _NotulenDetailScreenState extends ConsumerState<NotulenDetailScreen> {
  int _tab = 0;
  String _query = '';
  Timer? _poll;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  void _pollWhileProcessing(MeetingDetail m) {
    if (m.processing.isProcessing && _poll == null) {
      _poll = Timer.periodic(const Duration(seconds: 5), (_) {
        if (mounted) ref.invalidate(meetingDetailProvider(widget.meetingId));
      });
    } else if (!m.processing.isProcessing) {
      _poll?.cancel();
      _poll = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(meetingDetailProvider(widget.meetingId));
    ref.listen<AsyncValue<MeetingDetail>>(
        meetingDetailProvider(widget.meetingId),
        (_, next) => next.whenData(_pollWhileProcessing));

    final title = async.valueOrNull?.title ?? 'Notulen Rapat';

    return Scaffold(
      body: PageBackground(
        topGradientHeight: 232,
        child: SafeArea(
          child: Column(
            children: [
              BackTopBar(title: title.isEmpty ? 'Notulen Rapat' : title),
              Expanded(
                child: async.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => EmptyState(
                    message: ApiException.from(e).message,
                    actionLabel: 'Coba lagi',
                    onAction: () => ref
                        .invalidate(meetingDetailProvider(widget.meetingId)),
                  ),
                  data: (m) => m.deleted
                      ? const EmptyState(
                          message: 'Meeting ini telah dihapus oleh admin.')
                      : _content(m),
                ),
              ),
              if (async.valueOrNull?.processing == ProcessingStatus.completed)
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: AppColors.divider)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: AppButton(
                    label: 'Unduh Notulen, Transkrip & Audio',
                    onPressed: () => _openDownloads(async.value!),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(MeetingDetail m) {
    final children = <Widget>[
      _InfoCard(m: m),
      if (m.recording != null)
        _AudioPlayerCard(meetingId: m.id, fallbackDuration: m.recording!.duration),
    ];

    if (m.processing != ProcessingStatus.completed) {
      children.add(_StatusNotice(m: m));
    } else {
      children.add(_Tabs(
        current: _tab,
        onChanged: (i) => setState(() => _tab = i),
      ));
      children.addAll(_tab == 0 ? _summary(m) : _transcript(m));
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(meetingDetailProvider(widget.meetingId));
        ref.invalidate(meetingsListProvider);
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => children[i],
      ),
    );
  }

  List<Widget> _summary(MeetingDetail m) {
    final n = m.notes;
    final body = AppText.style(13, color: AppColors.text800, height: 1.6);
    Widget bullets(List<String> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final d in items) Text('•  $d', style: body),
          ],
        );
    return [
      Text('Ringkasan', style: AppText.semi(14, Colors.black)),
      Text(n?.tldr.isNotEmpty == true ? n!.tldr : 'Ringkasan belum tersedia.',
          style: body),
      if (n != null && n.decisions.isNotEmpty) ...[
        Text('Poin Keputusan', style: AppText.semi(14, Colors.black)),
        bullets(n.decisions),
      ],
      if (n != null && n.topics.isNotEmpty) ...[
        Text('Topik Dibahas', style: AppText.semi(14, Colors.black)),
        bullets(n.topics),
      ],
      if (m.actionItems.isNotEmpty) ...[
        Text('Action Items', style: AppText.semi(14, Colors.black)),
        for (final a in m.actionItems)
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  a.done
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  size: 18,
                  color: a.done ? AppColors.success : AppColors.text400,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.task, style: AppText.regular(13, AppColors.text800)),
                      if (a.assignee != null || a.dueDate != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (a.assignee != null) a.assignee!,
                            if (a.dueDate != null)
                              'Tenggat ${Fmt.dateCompact(a.dueDate!)}',
                          ].join(' · '),
                          style: AppText.regular(11, AppColors.text500),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ];
  }

  List<Widget> _transcript(MeetingDetail m) {
    final names = speakerNames(m.segments);
    const palette = [
      AppColors.navy,
      AppColors.success,
      AppColors.warning,
      AppColors.danger,
      Color(0xFF7C3AED),
    ];
    final order = names.keys.toList();
    final q = _query.trim().toLowerCase();
    final segs = q.isEmpty
        ? m.segments
        : m.segments.where((s) => s.text.toLowerCase().contains(q)).toList();

    return [
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            const AppSvg('ic_search', size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                style: AppText.regular(13, AppColors.text900),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'Cari di transkrip…',
                  hintStyle: AppText.regular(13, AppColors.text400),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],
        ),
      ),
      if (segs.isEmpty)
        EmptyState(
            message: m.segments.isEmpty
                ? 'Transkrip belum tersedia.'
                : 'Tidak ada hasil untuk "$_query".'),
      for (final s in segs)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusChip(
                  text: Fmt.clock(
                      Duration(milliseconds: (s.start * 1000).round())),
                  fontSize: 11,
                  radius: 4,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  background: AppColors.blueTint,
                  foreground: AppColors.navy,
                ),
                const SizedBox(width: 8),
                Text(
                  names[s.speaker] ?? s.speaker,
                  style: AppText.semi(
                      12, palette[order.indexOf(s.speaker) % palette.length]),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(s.text,
                style: AppText.style(13, color: AppColors.text800, height: 1.5)),
          ],
        ),
    ];
  }

  void _openDownloads(MeetingDetail m) {
    showAppSheet<void>(
      context,
      center: false,
      builder: (ctx) => _DownloadSheet(meeting: m),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.m});

  final MeetingDetail m;

  @override
  Widget build(BuildContext context) {
    final dur = m.recording?.duration;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Fmt.dateMedium(m.scheduledAt)} · ${Fmt.timeRange(m.scheduledAt, m.endAt)}',
                  style: AppText.regular(12, AppColors.text600),
                ),
                const SizedBox(height: 8),
                Text(m.placeLabel, style: AppText.regular(12, AppColors.text600)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          KiokuBadge(m.badge),
          if (dur != null) ...[
            const SizedBox(width: 8),
            Text(Fmt.humanDuration(dur),
                style: AppText.regular(12, AppColors.text500)),
          ],
        ],
      ),
    );
  }
}

class _StatusNotice extends ConsumerWidget {
  const _StatusNotice({required this.m});

  final MeetingDetail m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String text;
    Color color = AppColors.navy;
    switch (m.processing) {
      case ProcessingStatus.none:
        text = 'Rekaman belum diunggah untuk rapat ini.';
      case ProcessingStatus.failed:
        text =
            'Rekaman gagal diproses oleh Kioku. Coba rekam ulang atau hubungi admin.';
        color = AppColors.danger;
      default:
        text =
            'Kioku sedang memproses rekaman (${_label(m.processing)}). Halaman ini diperbarui otomatis.';
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: m.processing == ProcessingStatus.failed
            ? AppColors.dangerBg
            : AppColors.blueTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          if (m.processing.isProcessing) ...[
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(child: Text(text, style: AppText.regular(12, color))),
        ],
      ),
    );
  }

  static String _label(ProcessingStatus s) => switch (s) {
        ProcessingStatus.queued => 'dalam antrean',
        ProcessingStatus.transcribing => 'mentranskrip audio',
        ProcessingStatus.diarizing => 'mengenali pembicara',
        ProcessingStatus.extracting => 'menyusun ringkasan',
        ProcessingStatus.sendingEmail => 'mengirim notulen',
        _ => '',
      };
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.current, required this.onChanged});

  final int current;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(int i, String label) {
      final sel = i == current;
      return Expanded(
        child: InkWell(
          onTap: () => onChanged(i),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              border: Border(
                bottom: sel
                    ? const BorderSide(color: AppColors.navy, width: 2)
                    : const BorderSide(color: AppColors.tabLine),
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: sel
                    ? AppText.semi(14, AppColors.navy)
                    : AppText.regular(14, AppColors.text500),
              ),
            ),
          ),
        ),
      );
    }

    return Row(children: [tab(0, 'Ringkasan'), tab(1, 'Transkrip')]);
  }
}

/// Pemutar "Rekaman asli" — streaming dari Kioku dengan header Bearer.
class _AudioPlayerCard extends ConsumerStatefulWidget {
  const _AudioPlayerCard({required this.meetingId, this.fallbackDuration});

  final String meetingId;
  final Duration? fallbackDuration;

  @override
  ConsumerState<_AudioPlayerCard> createState() => _AudioPlayerCardState();
}

class _AudioPlayerCardState extends ConsumerState<_AudioPlayerCard> {
  final AudioPlayer _player = AudioPlayer();
  bool _loaded = false;
  bool _loading = false;
  static const _speeds = [1.0, 1.5, 2.0];
  int _speedIndex = 0;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_player.playing) {
      await _player.pause();
      return;
    }
    if (!_loaded) {
      setState(() => _loading = true);
      try {
        final repo = ref.read(kiokuRepositoryProvider);
        await _player.setAudioSource(AudioSource.uri(
          Uri.parse(repo.audioUrl(widget.meetingId)),
          headers: repo.authHeaders,
        ));
        _loaded = true;
      } catch (e) {
        if (mounted) showSnack(context, 'Audio tidak dapat diputar: $e');
        return;
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    }
    unawaited(_player.play());
  }

  void _cycleSpeed() {
    setState(() => _speedIndex = (_speedIndex + 1) % _speeds.length);
    _player.setSpeed(_speeds[_speedIndex]);
  }

  @override
  Widget build(BuildContext context) {
    final speed = _speeds[_speedIndex];
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: StreamBuilder<Duration>(
        stream: _player.positionStream,
        builder: (context, posSnap) {
          final pos = posSnap.data ?? Duration.zero;
          final total =
              _player.duration ?? widget.fallbackDuration ?? Duration.zero;
          final frac = total.inMilliseconds == 0
              ? 0.0
              : (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
          return Row(
            children: [
              StreamBuilder<PlayerState>(
                stream: _player.playerStateStream,
                builder: (context, snap) {
                  final playing = snap.data?.playing ?? false;
                  return InkWell(
                    onTap: _loading ? null : _toggle,
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                          color: AppColors.navy, shape: BoxShape.circle),
                      child: _loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : playing
                              ? const Icon(Icons.pause_rounded,
                                  color: Colors.white, size: 20)
                              : const AppSvg('ic_play', size: 16),
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rekaman asli',
                        style: AppText.medium(12, AppColors.text900)),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, c) => GestureDetector(
                        onTapDown: (d) {
                          if (!_loaded || total == Duration.zero) return;
                          final f = (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
                          _player.seek(Duration(
                              milliseconds: (total.inMilliseconds * f).round()));
                        },
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: frac == 0 ? 0.0001 : frac,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.navy,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(Fmt.clock(pos),
                            style: AppText.regular(11, AppColors.text500)),
                        Text(Fmt.clock(total),
                            style: AppText.regular(11, AppColors.text500)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: _cycleSpeed,
                child: StatusChip(
                  text: '${speed == speed.roundToDouble() ? speed.toInt() : speed}x',
                  fontSize: 11,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  background: AppColors.blueTint,
                  foreground: AppColors.navy,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Bottom sheet "Unduh hasil rapat".
class _DownloadSheet extends ConsumerStatefulWidget {
  const _DownloadSheet({required this.meeting});

  final MeetingDetail meeting;

  @override
  ConsumerState<_DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends ConsumerState<_DownloadSheet> {
  final Set<String> _busy = {};

  String get _safeTitle => widget.meeting.title
      .replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '_')
      .trim()
      .replaceAll(' ', '_');

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/notulen');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  Future<void> _run(String key, Future<String> Function(Directory dir) job) async {
    if (_busy.contains(key)) return;
    setState(() => _busy.add(key));
    try {
      final path = await job(await _dir());
      final res = await OpenFilex.open(path);
      if (res.type != ResultType.done && mounted) {
        showSnack(context, 'File tersimpan di $path');
      }
    } catch (e) {
      if (mounted) showSnack(context, ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _busy.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.meeting;
    final repo = ref.read(kiokuRepositoryProvider);
    final rec = m.recording;

    Widget row({
      required String key,
      required String badge,
      required Color badgeFg,
      required Color badgeBg,
      required String title,
      required String subtitle,
      required Future<String> Function(Directory dir) job,
    }) {
      final busy = _busy.contains(key);
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: AppCard(
          padding: const EdgeInsets.all(12),
          onTap: busy ? null : () => _run(key, job),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(badge, style: AppText.semi(10, badgeFg)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.semi(14, Colors.black)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppText.regular(12, AppColors.text500)),
                  ],
                ),
              ),
              busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const AppSvg('ic_download', size: 20),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Unduh hasil rapat', style: AppText.semi(18, Colors.black)),
        const SizedBox(height: 10),
        Text('Bagikan file ini ke peserta rapat lainnya.',
            style: AppText.regular(13, AppColors.text600)),
        row(
          key: 'notulen',
          badge: 'PDF',
          badgeFg: AppColors.danger,
          badgeBg: AppColors.dangerBg,
          title: 'Notulen (PDF)',
          subtitle: 'Ringkasan, poin keputusan & action items',
          job: (dir) async {
            final path = '${dir.path}/Notulen_$_safeTitle.pdf';
            await repo.downloadNotulenPdf(m.id, path);
            return path;
          },
        ),
        row(
          key: 'transkrip',
          badge: 'PDF',
          badgeFg: AppColors.danger,
          badgeBg: AppColors.dangerBg,
          title: 'Transkrip (PDF)',
          subtitle:
              'Transkrip lengkap dengan pembicara · ${m.segments.length} bagian',
          job: (dir) async {
            final path = '${dir.path}/Transkrip_$_safeTitle.pdf';
            await writeTranscriptPdf(m, path);
            return path;
          },
        ),
        if (rec != null)
          row(
            key: 'audio',
            badge: 'M4A',
            badgeFg: AppColors.navy,
            badgeBg: AppColors.blueTint,
            title: 'Audio rekaman (M4A)',
            subtitle: [
              'Rekaman asli',
              if (rec.duration != null) Fmt.humanDuration(rec.duration!),
              if (rec.size > 0) Fmt.fileSize(rec.size),
            ].join(' · '),
            job: (dir) async {
              final tmp = '${dir.path}/Audio_$_safeTitle.part';
              final type = await repo.downloadAudio(m.id, tmp);
              final ext = switch (type) {
                'audio/mpeg' => 'mp3',
                'audio/wav' || 'audio/x-wav' => 'wav',
                _ => 'm4a',
              };
              final path = '${dir.path}/Audio_$_safeTitle.$ext';
              await File(tmp).rename(path);
              return path;
            },
          ),
      ],
    );
  }
}
