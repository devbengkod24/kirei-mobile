/// Konfigurasi aplikasi SIMPUL.
///
/// Alamat backend Kioku bisa diganti saat build/run tanpa mengubah kode:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
///
/// Default-nya `localhost:8000`, dipakai bersama `adb reverse tcp:8000 tcp:8000`
/// sehingga emulator maupun HP lewat USB bisa memakai alamat yang sama.
class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );

  /// Fitur penalti sementara dinonaktifkan. Ubah ke `true` untuk menampilkan
  /// kembali kartu "Total Penalti", kotak "Peringatan Penalti", aturan yang
  /// menyebut penalti, dan pengumuman penalti.
  static const bool penaltyEnabled = false;

  /// Perekaman bisa diaktifkan mulai sekian menit sebelum jadwal rapat.
  static const Duration recordingOpensBefore = Duration(minutes: 10);

  /// Rekaman otomatis berhenti sekian menit setelah jadwal berakhir.
  static const Duration recordingGraceAfterEnd = Duration(minutes: 15);

  /// Interval pengecekan status pemrosesan notulen di Kioku.
  static const Duration processingPollInterval = Duration(seconds: 3);
}
