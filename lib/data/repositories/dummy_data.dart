import '../models/announcement.dart';
import '../models/reservation.dart';

/// Data contoh untuk reservasi & pengumuman sampai API Kirei tersambung.
///
/// Tanggal dibuat relatif terhadap waktu sekarang supaya selalu ada
/// "Reservasi hari ini" yang bisa langsung dicoba direkam: rapat dimulai
/// 5 menit dari sekarang, jadi tombol perekaman sudah aktif (dibuka 10 menit
/// sebelum rapat).
class DummyData {
  DummyData._();

  static DateTime _at(DateTime day, int h, int m) =>
      DateTime(day.year, day.month, day.day, h, m);

  static List<Reservation> reservations() {
    final now = DateTime.now();
    final startToday =
        DateTime(now.year, now.month, now.day, now.hour, now.minute)
            .add(const Duration(minutes: 5));
    final in2 = now.add(const Duration(days: 2));
    final in3 = now.add(const Duration(days: 3));
    final in5 = now.add(const Duration(days: 5));

    return [
      Reservation(
        id: 'R-001',
        title: 'Rapat Kerja DNCC',
        category: ReservationCategory.ruangan,
        roomType: 'Meeting Room',
        building: 'Gedung H',
        floor: '5',
        roomCode: 'H.5.1',
        start: startToday,
        end: startToday.add(const Duration(minutes: 100)),
        status: ReservationStatus.disetujui,
        organization: 'Dian Nuswantoro Computer Club',
        phone: '085712345612',
        purpose: 'Rapat organisasi',
        letterName: 'Surat Peminjaman Ruang H.5.1.pdf',
        meetingSummary: true,
      ),
      Reservation(
        id: 'R-002',
        title: 'Diskusi Kelompok',
        category: ReservationCategory.ruangan,
        roomType: 'Ruang Kelas',
        building: 'Gedung H',
        floor: '5',
        roomCode: 'H.5.2',
        start: _at(in2, 8, 0),
        end: _at(in2, 10, 0),
        status: ReservationStatus.menunggu,
        organization: 'Dian Nuswantoro Computer Club',
        phone: '085712345612',
        purpose: 'Diskusi kelompok',
        letterName: 'Surat Peminjaman Ruang H.5.2.pdf',
      ),
      Reservation(
        id: 'R-003',
        title: 'Evaluasi Bulanan Pengurus',
        category: ReservationCategory.ruangan,
        roomType: 'Meeting Room',
        building: 'Gedung H',
        floor: '5',
        roomCode: 'H.5.3',
        start: _at(in5, 9, 0),
        end: _at(in5, 11, 0),
        status: ReservationStatus.menunggu,
        organization: 'Dian Nuswantoro Computer Club',
        phone: '085712345612',
        purpose: 'Rapat organisasi',
        letterName: 'Surat Peminjaman Ruang H.5.3.pdf',
        meetingSummary: true,
      ),
      // Draft
      Reservation(
        id: 'D-001',
        title: 'Rapat Koordinasi Acara',
        category: ReservationCategory.ruangan,
        roomType: 'Meeting Room',
        building: 'Gedung H',
        floor: '5',
        roomCode: 'H.5.7',
        start: _at(in3, 10, 20),
        end: _at(in3, 12, 0),
        status: ReservationStatus.draft,
        organization: 'Dian Nuswantoro Computer Club',
        phone: '085712345612',
        purpose: 'Rapat organisasi',
        letterName: 'Surat Peminjaman Ruang H.5.7.pdf',
        meetingSummary: true,
        draftDeadline: now.add(const Duration(hours: 23, minutes: 59)),
      ),
      Reservation(
        id: 'D-002',
        title: 'Rapat Divisi Publikasi',
        category: ReservationCategory.ruangan,
        roomType: 'Meeting Room',
        building: 'Gedung H',
        floor: '5',
        roomCode: 'H.5.10',
        start: _at(in3, 13, 0),
        end: _at(in3, 14, 30),
        status: ReservationStatus.draftLocal,
        organization: 'Dian Nuswantoro Computer Club',
        phone: '085712345612',
        purpose: 'Rapat organisasi',
        meetingSummary: true,
        draftDeadline: now.add(const Duration(hours: 1, minutes: 0, seconds: 30)),
      ),
      // Riwayat
      Reservation(
        id: 'H-001',
        title: 'Seminar Prodi',
        category: ReservationCategory.ruangan,
        roomType: 'Aula',
        building: 'Gedung H',
        roomCode: 'H.4.6',
        locationLabel: 'Aula H.4.6',
        start: _at(now.subtract(const Duration(days: 40)), 10, 30),
        end: _at(now.subtract(const Duration(days: 40)), 12, 30),
        status: ReservationStatus.ditolak,
      ),
      Reservation(
        id: 'H-002',
        title: 'Kunjungan Studi',
        category: ReservationCategory.kendaraan,
        locationLabel: 'Kendaraan · Bus kampus',
        destination: 'Bali',
        participants: 12,
        start: _at(now.subtract(const Duration(days: 60)), 7, 0),
        end: _at(now.subtract(const Duration(days: 59)), 18, 0),
        status: ReservationStatus.selesai,
      ),
      Reservation(
        id: 'H-003',
        title: 'Latihan Badminton',
        category: ReservationCategory.gor,
        activity: 'Badminton',
        locationLabel: 'GOR Kampus',
        start: _at(now.subtract(const Duration(days: 70)), 16, 0),
        end: _at(now.subtract(const Duration(days: 70)), 18, 0),
        status: ReservationStatus.selesai,
      ),
    ];
  }

  static List<Announcement> announcements() {
    final now = DateTime.now();
    return [
      Announcement(
        id: 'A-1',
        type: AnnouncementType.informasi,
        title: 'Informasi hari libur',
        preview:
            'Berikut informasi terbaru terkait layanan reservasi selama hari libur.',
        author: 'Tim Admin',
        time: DateTime(now.year, now.month, now.day, 13, 45),
        bodyIntro:
            'Halo, berikut informasi terbaru terkait layanan reservasi selama hari libur:',
        bodyQuote:
            'Layanan reservasi ruangan, kendaraan, dan GOR tidak beroperasi pada tanggal merah. Reservasi yang sudah disetujui untuk tanggal tersebut akan dijadwalkan ulang oleh admin.',
        bodyOutro:
            'Terima kasih atas pengertiannya dan selamat berlibur.',
        unread: true,
      ),
      Announcement(
        id: 'A-2',
        type: AnnouncementType.pengingat,
        title: 'Reservasi hari ini',
        preview:
            'Anda memiliki reservasi hari ini. Jangan lupa konfirmasi maksimal 1 jam.',
        author: 'Sistem',
        time: DateTime(now.year, now.month, now.day, 8, 0),
        bodyIntro: 'Halo, Anda memiliki reservasi hari ini:',
        bodyQuote:
            'Rapat Kerja DNCC · Meeting Room H.5.1, Gedung H. Aktifkan Kioku dari halaman reservasi bila ingin merekam dan membuat notulen rapat otomatis.',
        bodyOutro: 'Jangan lupa konfirmasi kehadiran maksimal 1 jam.',
        unread: true,
      ),
      Announcement(
        id: 'A-3',
        type: AnnouncementType.pemberitahuan,
        title: 'Reservasi Anda dibatalkan',
        preview:
            'Meja-K01 akan dipakai untuk keperluan prodi pada pukul 08.00 WIB.',
        author: 'Tim Operator',
        time: now.subtract(const Duration(days: 7, hours: 2)),
        bodyIntro:
            'Halo, reservasi Anda terpaksa kami batalkan karena alasan berikut:',
        bodyQuote:
            'Meja-K01 akan dipakai untuk keperluan prodi pada pukul 08.00 WIB – selesai. Untuk berjaga-jaga, mohon pilih ruang lain.',
        bodyOutro:
            'Mohon pengertiannya dan terima kasih telah menggunakan layanan reservasi.',
      ),
      Announcement(
        id: 'A-4',
        type: AnnouncementType.pemberitahuan,
        title: 'Akun Anda terkena penalti',
        preview: 'Anda dikenakan penalti karena mengganggu ketenangan H6.',
        author: 'Tim Operator',
        time: now.subtract(const Duration(days: 12, hours: 4)),
        bodyIntro: 'Halo, akun Anda dikenakan penalti dengan alasan berikut:',
        bodyQuote: 'Mengganggu ketenangan pengguna lain di Gedung H6.',
        bodyOutro: 'Penalti berlaku selama 1 minggu.',
        isPenalty: true,
      ),
    ];
  }
}
