import 'package:intl/intl.dart';

/// Format tanggal & waktu gaya Indonesia, mengikuti teks di Figma.
class Fmt {
  Fmt._();

  static const _locale = 'id_ID';

  /// "Selasa, 20 Oktober 2026"
  static String dateLong(DateTime d) =>
      DateFormat('EEEE, d MMMM y', _locale).format(d);

  /// "Selasa, 20 Okt 2026"
  static String dateMedium(DateTime d) =>
      DateFormat('EEEE, d MMM y', _locale).format(d);

  /// "Sel, 20 Okt"
  static String dateShort(DateTime d) =>
      DateFormat('E, d MMM', _locale).format(d);

  /// "20 Okt 2026"
  static String dateCompact(DateTime d) =>
      DateFormat('d MMM y', _locale).format(d);

  /// "20/10/2026"
  static String dateSlash(DateTime d) => DateFormat('dd/MM/y').format(d);

  /// "10.20"
  static String time(DateTime d) => DateFormat('HH.mm').format(d);

  /// "10.20 – 12.00"
  static String timeRange(DateTime start, DateTime end) =>
      '${time(start)} – ${time(end)}';

  /// "SEN", "SEL", ...
  static String weekdayShortUpper(DateTime d) =>
      DateFormat('E', _locale).format(d).toUpperCase().substring(0, 3);

  /// "25 Feb 13:45" atau "Hari ini · 13:45"
  static String announcementTime(DateTime d, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final sameDay = n.year == d.year && n.month == d.month && n.day == d.day;
    final hm = DateFormat('HH:mm').format(d);
    if (sameDay) return 'Hari ini · $hm';
    return '${DateFormat('d MMM', _locale).format(d)} · $hm';
  }

  /// Durasi rekaman: "01:38:20"
  static String clock(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  /// Hitung mundur pendek: "04:12" (mm:ss) atau "1:04:12" kalau lebih dari 1 jam.
  static String countdown(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    if (d.inHours > 0) return '${d.inHours}:$m:$s';
    return '$m:$s';
  }

  /// Durasi manusiawi: "1 j 38 m", "52 m"
  static String humanDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '$h j $m m';
    if (d.inMinutes > 0) return '$m m';
    return '${d.inSeconds} d';
  }

  /// Ukuran file: "45 MB"
  static String fileSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(bytes > 10 * 1024 * 1024 ? 0 : 1)} MB';
    }
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  /// Inisial nama: "Nurudin Wafiq Mustaqim" → "NW"
  static String initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
