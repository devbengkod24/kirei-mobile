import 'dart:async';
import 'dart:io';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../core/config.dart';
import '../../data/local/local_store.dart';
import '../../data/models/reservation.dart';
import '../../data/providers.dart';

/// Sesi perekaman yang sedang berjalan.
class RecordingSession {
  const RecordingSession({
    required this.reservation,
    required this.startedAt,
    required this.path,
    required this.now,
  });

  final Reservation reservation;
  final DateTime startedAt;
  final String path;

  /// Waktu "sekarang" terakhir (diperbarui tiap detik untuk UI).
  final DateTime now;

  Duration get elapsed => now.difference(startedAt);

  /// Batas rekaman berhenti otomatis: jadwal selesai + 15 menit.
  DateTime get autoStopAt =>
      reservation.end.add(AppConfig.recordingGraceAfterEnd);

  /// Jadwal reservasi sudah lewat → tampilkan banner hitung mundur.
  bool get pastSchedule => now.isAfter(reservation.end);

  Duration get untilAutoStop => autoStopAt.difference(now);

  RecordingSession tick(DateTime t) => RecordingSession(
      reservation: reservation, startedAt: startedAt, path: path, now: t);
}

class RecordingException implements Exception {
  RecordingException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Mengelola perekaman audio rapat di HP (format m4a/AAC, diterima Kioku).
///
/// Layanan latar depan (notifikasi "Sedang merekam") menjaga rekaman tetap
/// berjalan saat aplikasi ditutup atau layar mati.
class RecordingController extends StateNotifier<RecordingSession?> {
  RecordingController(this._store) : super(null);

  final LocalStore _store;
  final AudioRecorder _recorder = AudioRecorder();
  Timer? _ticker;

  /// Dipanggil saat rekaman berhenti otomatis (waktu habis). Berisi id
  /// reservasi supaya UI bisa membuka layar proses.
  final _autoStopped = StreamController<String>.broadcast();
  Stream<String> get onAutoStopped => _autoStopped.stream;

  static bool _fgInitialized = false;

  static void _initForegroundTask() {
    if (_fgInitialized) return;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'kioku_recording',
        channelName: 'Perekaman Kioku',
        channelDescription: 'Notifikasi saat rapat sedang direkam',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        allowWakeLock: true,
      ),
    );
    _fgInitialized = true;
  }

  bool get isRecording => state != null;

  Future<void> start(Reservation reservation) async {
    if (state != null) {
      throw RecordingException('Masih ada rapat lain yang sedang direkam.');
    }

    // `hasPermission()` sekaligus memunculkan dialog izin mikrofon bila perlu.
    final micGranted = await _recorder.hasPermission();
    if (!micGranted) {
      throw RecordingException(
          'Izin mikrofon dibutuhkan untuk merekam rapat. Aktifkan di Pengaturan.');
    }
    // Izin notifikasi (Android 13+) untuk notifikasi "Sedang merekam".
    if (Platform.isAndroid) {
      final notif = await FlutterForegroundTask.checkNotificationPermission();
      if (notif != NotificationPermission.granted) {
        await FlutterForegroundTask.requestNotificationPermission();
      }
    }

    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/rekaman');
    if (!folder.existsSync()) folder.createSync(recursive: true);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final path = '${folder.path}/kioku_${reservation.id}_$stamp.m4a';

    if (Platform.isAndroid) {
      _initForegroundTask();
      await FlutterForegroundTask.startService(
        serviceTypes: [ForegroundServiceTypes.microphone],
        notificationTitle: 'Kioku sedang merekam',
        notificationText:
            '${reservation.title} · ${reservation.roomCode ?? reservation.place}',
      );
    }

    try {
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );
    } catch (e) {
      await _stopService();
      throw RecordingException('Perekaman gagal dimulai: $e');
    }

    final now = DateTime.now();
    state = RecordingSession(
        reservation: reservation, startedAt: now, path: path, now: now);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void _onTick() {
    final s = state;
    if (s == null) return;
    final now = DateTime.now();
    state = s.tick(now);
    if (!now.isBefore(s.autoStopAt)) {
      final id = s.reservation.id;
      finish().then((_) => _autoStopped.add(id));
    }
  }

  /// Hentikan rekaman. Mengembalikan path file audio dan menandainya sebagai
  /// "menunggu diunggah" supaya bisa dicoba ulang bila unggahan gagal.
  Future<({String reservationId, String path})?> finish() async {
    final s = state;
    if (s == null) return null;
    _ticker?.cancel();
    _ticker = null;
    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {}
    await _stopService();
    state = null;
    final finalPath = path ?? s.path;
    await _store.setPendingUpload(s.reservation.id, finalPath);
    return (reservationId: s.reservation.id, path: finalPath);
  }

  Future<void> _stopService() async {
    if (Platform.isAndroid && await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _recorder.dispose();
    _autoStopped.close();
    super.dispose();
  }
}

final recordingControllerProvider =
    StateNotifierProvider<RecordingController, RecordingSession?>(
  (ref) => RecordingController(ref.watch(localStoreProvider)),
);
