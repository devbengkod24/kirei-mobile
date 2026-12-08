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
import '../../data/models/kioku.dart';
import '../reservation/reservation_controller.dart';
import 'processing_controller.dart';

/// "HP · rekaman selesai": unggah ke Kioku lalu pantau pemrosesan.
class ProcessingScreen extends ConsumerStatefulWidget {
  const ProcessingScreen(
      {super.key, required this.reservationId, this.duration});

  final String reservationId;
  final Duration? duration;

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(processingControllerProvider(widget.reservationId).notifier)
          .startOnce();
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(processingControllerProvider(widget.reservationId));
    final r = ref.watch(reservationByIdProvider(widget.reservationId));
    final title = r?.title ?? 'Rapat';
    final done = st.phase == UploadPhase.completed;
    final failed = st.phase == UploadPhase.failed;

    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: Stack(
        children: [
          const Positioned.fill(
            child: RotatedBox(
              quarterTurns: 2,
              child: AppSvg('bg_done', fit: BoxFit.fill),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                BackTopBar(
                  title: 'Perekaman Rapat',
                  onBack: () => context.go('/home'),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const SizedBox(height: 32),
                      Center(
                        child: failed
                            ? Container(
                                width: 72,
                                height: 72,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                    color: AppColors.dangerBg,
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.priority_high_rounded,
                                    color: AppColors.danger, size: 40),
                              )
                            : const AppSvg('ic_check_big', size: 72),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: Text(
                          failed ? 'Ada kendala' : 'Rekaman selesai',
                          style: AppText.semi(20, Colors.black),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: Text(
                          widget.duration == null
                              ? title
                              : '$title · Durasi ${Fmt.humanDuration(widget.duration!)}',
                          textAlign: TextAlign.center,
                          style: AppText.regular(13, AppColors.text600),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _StepsCard(state: st),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    children: [
                      if (failed && st.canRetryUpload) ...[
                        AppButton(
                          label: 'Coba Unggah Lagi',
                          onPressed: () => ref
                              .read(processingControllerProvider(
                                      widget.reservationId)
                                  .notifier)
                              .upload(),
                        ),
                        const SizedBox(height: 16),
                      ] else ...[
                        AppButton(
                          label: 'Lihat di Notulen Rapat',
                          onPressed: st.meetingId == null
                              ? () => context.go('/kioku')
                              : () => context
                                  .push('/kioku/notulen/${st.meetingId}'),
                        ),
                        const SizedBox(height: 16),
                      ],
                      AppButton(
                        label: 'Kembali ke Beranda',
                        variant: ButtonVariant.outline,
                        onPressed: () => context.go('/home'),
                      ),
                      if (done) const SizedBox.shrink(),
                    ],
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

enum _StepState { done, active, pending, failed }

class _StepsCard extends StatelessWidget {
  const _StepsCard({required this.state});

  final ProcessingUiState state;

  @override
  Widget build(BuildContext context) {
    final phase = state.phase;
    final s = state.status;

    // Urutan pipeline Kioku → index langkah aktif.
    int activeIndex;
    if (phase == UploadPhase.uploading || phase == UploadPhase.idle) {
      activeIndex = 0;
    } else if (phase == UploadPhase.completed) {
      activeIndex = 4;
    } else {
      activeIndex = switch (s) {
        ProcessingStatus.none ||
        ProcessingStatus.queued ||
        ProcessingStatus.transcribing =>
          1,
        ProcessingStatus.diarizing => 2,
        ProcessingStatus.extracting || ProcessingStatus.sendingEmail => 3,
        ProcessingStatus.completed => 4,
        ProcessingStatus.failed => 1,
      };
      if (phase == UploadPhase.failed && state.meetingId == null) {
        activeIndex = 0;
      }
    }

    final labels = [
      phase == UploadPhase.uploading
          ? 'Mengunggah rekaman… ${(state.progress * 100).toStringAsFixed(0)}%'
          : 'Rekaman diterima',
      'Mentranskrip audio',
      'Mengenali pembicara',
      'Menyusun ringkasan & action items',
    ];

    _StepState stateOf(int i) {
      if (i < activeIndex) return _StepState.done;
      if (i == activeIndex) {
        return phase == UploadPhase.failed ? _StepState.failed : _StepState.active;
      }
      return _StepState.pending;
    }

    final heading = switch (phase) {
      UploadPhase.completed => 'Notulen siap',
      UploadPhase.failed => 'Proses terhenti',
      UploadPhase.uploading => 'Mengunggah rekaman',
      _ => 'Sedang diproses',
    };

    return AppCard(
      padding: const EdgeInsets.all(16),
      shadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading, style: AppText.semi(14, Colors.black)),
          for (var i = 0; i < labels.length; i++) ...[
            const SizedBox(height: 12),
            _StepRow(label: labels[i], state: stateOf(i)),
          ],
          if (phase == UploadPhase.uploading) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: state.progress == 0 ? null : state.progress,
                minHeight: 5,
                backgroundColor: AppColors.border,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            state.error ??
                (phase == UploadPhase.completed
                    ? 'Transkrip, ringkasan, dan action items sudah tersedia.'
                    : 'Halaman ini diperbarui otomatis. Notulen biasanya siap dalam 5–15 menit.'),
            style: AppText.regular(
                12, state.error != null ? AppColors.danger : AppColors.text500),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.label, required this.state});

  final String label;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final Widget icon = switch (state) {
      _StepState.done => const AppSvg('ic_step_done', size: 20),
      _StepState.active => const AppSvg('ic_step_active', size: 20),
      _StepState.pending => const AppSvg('ic_step_pending', size: 20),
      _StepState.failed =>
        const Icon(Icons.error_rounded, size: 20, color: AppColors.danger),
    };
    final style = switch (state) {
      _StepState.active => AppText.semi(13, AppColors.text900),
      _StepState.done => AppText.regular(13, AppColors.text900),
      _StepState.failed => AppText.semi(13, AppColors.danger),
      _StepState.pending => AppText.regular(13, AppColors.text400),
    };
    return Row(
      children: [
        icon,
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: style)),
      ],
    );
  }
}
