import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum AnnouncementType { informasi, pemberitahuan, pengingat }

extension AnnouncementTypeX on AnnouncementType {
  String get label => switch (this) {
        AnnouncementType.informasi => 'Informasi',
        AnnouncementType.pemberitahuan => 'Pemberitahuan',
        AnnouncementType.pengingat => 'Pengingat',
      };

  Color get foreground => switch (this) {
        AnnouncementType.informasi => AppColors.navyBrand,
        AnnouncementType.pemberitahuan => AppColors.danger,
        AnnouncementType.pengingat => AppColors.warning,
      };

  Color get background => switch (this) {
        AnnouncementType.informasi => AppColors.blueTint,
        AnnouncementType.pemberitahuan => AppColors.dangerBg2,
        AnnouncementType.pengingat => AppColors.warningBg,
      };
}

class Announcement {
  const Announcement({
    required this.id,
    required this.type,
    required this.title,
    required this.preview,
    required this.author,
    required this.time,
    this.bodyIntro,
    this.bodyQuote,
    this.bodyOutro,
    this.unread = false,
    this.isPenalty = false,
  });

  final String id;
  final AnnouncementType type;
  final String title;
  final String preview;
  final String author;
  final DateTime time;
  final String? bodyIntro;
  final String? bodyQuote;
  final String? bodyOutro;
  final bool unread;

  /// Pengumuman terkait penalti (disembunyikan saat fitur penalti nonaktif).
  final bool isPenalty;
}
