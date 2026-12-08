import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config.dart';
import '../../data/api/api_client.dart';
import '../../data/local/local_store.dart';
import '../../data/models/kioku.dart';
import '../../data/providers.dart';
import '../../data/repositories/kioku_repository.dart';
import '../reservation/reservation_controller.dart';

enum UploadPhase { idle, uploading, processing, completed, failed }

class ProcessingUiState {
  const ProcessingUiState({
    this.phase = UploadPhase.idle,
    this.progress = 0,
    this.status = ProcessingStatus.none,
    this.meetingId,
    this.error,
    this.canRetryUpload = false,
  });

  final UploadPhase phase;
  final double progress;
  final ProcessingStatus status;
  final String? meetingId;
  final String? error;

  /// File rekaman lokal masih ada → unggah bisa dicoba ulang.
  final bool canRetryUpload;

  ProcessingUiState copyWith({
    UploadPhase? phase,
    double? progress,
    ProcessingStatus? status,
    String? meetingId,
    String? error,
    bool clearError = false,
    bool? canRetryUpload,
  }) =>
      ProcessingUiState(
        phase: phase ?? this.phase,
        progress: progress ?? this.progress,
        status: status ?? this.status,
        meetingId: meetingId ?? this.meetingId,
        error: clearError ? null : (error ?? this.error),
        canRetryUpload: canRetryUpload ?? this.canRetryUpload,
      );
}

/// Mengunggah rekaman suatu reservasi ke Kioku lalu memantau status
/// pemrosesan (transkrip Gemini → ringkasan → action items).
class ProcessingController extends StateNotifier<ProcessingUiState> {
  ProcessingController(this._reservationId, this._repo, this._store, this._ref)
      : super(const ProcessingUiState());

  final String _reservationId;
  final KiokuRepository _repo;
  final LocalStore _store;
  final Ref _ref;
  Timer? _poll;
  bool _started = false;

  /// Mulai sekali: unggah bila ada file tertunda, atau langsung pantau status.
  Future<void> startOnce() async {
    if (_started) return;
    _started = true;
    final pending = (await _store.pendingUploads())[_reservationId];
    if (pending != null && File(pending).existsSync()) {
      await upload();
    } else {
      final r = _ref.read(reservationsProvider.notifier).byId(_reservationId);
      final id = r?.kiokuMeetingId;
      if (id == null) {
        state = state.copyWith(
          phase: UploadPhase.failed,
          error: 'Rekaman untuk reservasi ini tidak ditemukan di perangkat.',
        );
        return;
      }
      state = state.copyWith(meetingId: id, phase: UploadPhase.processing);
      _startPolling();
    }
  }

  Future<void> upload() async {
    final pending = (await _store.pendingUploads())[_reservationId];
    if (pending == null || !File(pending).existsSync()) {
      state = state.copyWith(
        phase: UploadPhase.failed,
        error: 'File rekaman tidak ditemukan di perangkat.',
        canRetryUpload: false,
      );
      return;
    }
    state = state.copyWith(
        phase: UploadPhase.uploading, progress: 0, clearError: true);
    try {
      final reservations = _ref.read(reservationsProvider.notifier);
      final r = reservations.byId(_reservationId);
      if (r == null) throw ApiException(ApiErrorKind.other, 'Reservasi tidak ditemukan.');

      var meetingId = r.kiokuMeetingId;
      if (meetingId == null) {
        meetingId = await _repo.createMeetingFor(r);
        await reservations.linkMeeting(r.id, meetingId);
      }
      state = state.copyWith(meetingId: meetingId);

      await _repo.uploadRecording(
        meetingId,
        pending,
        onProgress: (p) {
          if (mounted) state = state.copyWith(progress: p);
        },
      );
      await _store.setPendingUpload(_reservationId, null);
      // File lokal tidak lagi dibutuhkan setelah tersimpan di server.
      try {
        File(pending).deleteSync();
      } catch (_) {}

      state = state.copyWith(
        phase: UploadPhase.processing,
        status: ProcessingStatus.queued,
        canRetryUpload: false,
      );
      _startPolling();
    } catch (e) {
      final err = ApiException.from(e);
      state = state.copyWith(
        phase: UploadPhase.failed,
        error: 'Rekaman gagal diunggah. ${err.message}',
        canRetryUpload: true,
      );
    }
  }

  void _startPolling() {
    _poll?.cancel();
    _checkStatus();
    _poll = Timer.periodic(
        AppConfig.processingPollInterval, (_) => _checkStatus());
  }

  Future<void> _checkStatus() async {
    final id = state.meetingId;
    if (id == null) return;
    try {
      final s = await _repo.processingStatus(id);
      if (!mounted) return;
      if (s.status == ProcessingStatus.completed) {
        _poll?.cancel();
        state = state.copyWith(
            phase: UploadPhase.completed, status: s.status, clearError: true);
      } else if (s.status == ProcessingStatus.failed) {
        _poll?.cancel();
        state = state.copyWith(
          phase: UploadPhase.failed,
          status: s.status,
          error: s.error ?? 'Rekaman gagal diproses oleh Kioku.',
        );
      } else {
        state = state.copyWith(
            phase: UploadPhase.processing, status: s.status, clearError: true);
      }
    } catch (e) {
      // Gangguan jaringan sementara: tampilkan pesan tapi tetap mencoba.
      if (mounted) {
        state = state.copyWith(error: ApiException.from(e).message);
      }
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}

final processingControllerProvider = StateNotifierProvider.autoDispose
    .family<ProcessingController, ProcessingUiState, String>(
  (ref, reservationId) => ProcessingController(
    reservationId,
    ref.watch(kiokuRepositoryProvider),
    ref.watch(localStoreProvider),
    ref,
  ),
);

/// Reservasi yang punya rekaman belum terunggah (untuk tombol "unggah ulang").
final pendingUploadsProvider = FutureProvider.autoDispose<Map<String, String>>(
  (ref) => ref.watch(localStoreProvider).pendingUploads(),
);

final meetingsListProvider =
    FutureProvider.autoDispose<List<MeetingSummaryItem>>(
  (ref) => ref.watch(kiokuRepositoryProvider).listMeetings(),
);

final meetingDetailProvider =
    FutureProvider.autoDispose.family<MeetingDetail, String>(
  (ref, id) => ref.watch(kiokuRepositoryProvider).getMeeting(id),
);
