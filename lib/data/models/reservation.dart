import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

enum ReservationCategory { ruangan, kendaraan, gor }

extension ReservationCategoryX on ReservationCategory {
  String get label => switch (this) {
        ReservationCategory.ruangan => 'Ruangan',
        ReservationCategory.kendaraan => 'Kendaraan',
        ReservationCategory.gor => 'GOR',
      };
}

enum ReservationStatus {
  /// Draft yang sudah dikirim (menunggu diajukan sebelum tenggat).
  draft,

  /// Draft yang hanya tersimpan di perangkat, ruang belum dipesan.
  draftLocal,
  menunggu,
  disetujui,
  ditolak,
  selesai,
  dibatalkan,
}

extension ReservationStatusX on ReservationStatus {
  String get label => switch (this) {
        ReservationStatus.draft || ReservationStatus.draftLocal => 'DRAFT',
        ReservationStatus.menunggu => 'MENUNGGU',
        ReservationStatus.disetujui => 'DISETUJUI',
        ReservationStatus.ditolak => 'DITOLAK',
        ReservationStatus.selesai => 'SELESAI',
        ReservationStatus.dibatalkan => 'DIBATALKAN',
      };

  Color get foreground => switch (this) {
        ReservationStatus.disetujui ||
        ReservationStatus.selesai =>
          AppColors.success,
        ReservationStatus.menunggu => AppColors.warning,
        ReservationStatus.ditolak ||
        ReservationStatus.dibatalkan =>
          AppColors.danger,
        _ => AppColors.navy,
      };

  Color get background => switch (this) {
        ReservationStatus.disetujui ||
        ReservationStatus.selesai =>
          AppColors.successBg,
        ReservationStatus.menunggu => AppColors.warningBg,
        ReservationStatus.ditolak ||
        ReservationStatus.dibatalkan =>
          AppColors.dangerBg2,
        _ => AppColors.blueTint,
      };

  bool get isDraft =>
      this == ReservationStatus.draft || this == ReservationStatus.draftLocal;
  bool get isActive =>
      this == ReservationStatus.menunggu || this == ReservationStatus.disetujui;
  bool get isHistory =>
      this == ReservationStatus.ditolak ||
      this == ReservationStatus.selesai ||
      this == ReservationStatus.dibatalkan;
}

/// Reservasi fasilitas (ruangan / kendaraan / GOR).
///
/// Untuk saat ini datanya contoh (lihat `DummyReservationRepository`), sampai
/// API Kirei tersambung.
class Reservation {
  const Reservation({
    required this.id,
    required this.title,
    required this.category,
    required this.start,
    required this.end,
    required this.status,
    this.roomType,
    this.building,
    this.floor,
    this.roomCode,
    this.locationLabel,
    this.organization,
    this.phone,
    this.purpose,
    this.letterName,
    this.meetingSummary = false,
    this.draftDeadline,
    this.destination,
    this.participants,
    this.activity,
    this.kiokuMeetingId,
  });

  final String id;
  final String title;
  final ReservationCategory category;
  final DateTime start;
  final DateTime end;
  final ReservationStatus status;

  // Ruangan
  final String? roomType; // Ruang Kelas / Aula / Meeting Room
  final String? building; // "Gedung H"
  final String? floor; // "5"
  final String? roomCode; // "H.5.1"

  /// Teks lokasi siap tampil, mis. "Meeting Room H.5.1 · Gedung H".
  final String? locationLabel;

  final String? organization;
  final String? phone;
  final String? purpose;
  final String? letterName;

  /// "Ringkasan Rapat" (perekaman Kioku) aktif untuk reservasi ini.
  final bool meetingSummary;

  /// Batas waktu draft harus diajukan.
  final DateTime? draftDeadline;

  // Kendaraan
  final String? destination;
  final int? participants;

  // GOR
  final String? activity;

  /// ID meeting di backend Kioku setelah rapat direkam.
  final String? kiokuMeetingId;

  bool get isMeetingRoom => roomType == 'Meeting Room';

  /// Reservasi meeting room dengan Ringkasan Rapat → bisa direkam Kioku.
  bool get supportsRecording =>
      category == ReservationCategory.ruangan &&
      isMeetingRoom &&
      meetingSummary;

  String get place {
    if (locationLabel != null) return locationLabel!;
    switch (category) {
      case ReservationCategory.ruangan:
        return [
          if (roomType != null && roomCode != null) '$roomType $roomCode',
          ?building,
        ].join(' · ');
      case ReservationCategory.kendaraan:
        return 'Kendaraan · ${destination ?? '-'}';
      case ReservationCategory.gor:
        return 'GOR Kampus';
    }
  }

  Reservation copyWith({
    String? title,
    DateTime? start,
    DateTime? end,
    ReservationStatus? status,
    String? roomType,
    String? building,
    String? floor,
    String? roomCode,
    String? organization,
    String? phone,
    String? purpose,
    String? letterName,
    bool? meetingSummary,
    DateTime? draftDeadline,
    String? kiokuMeetingId,
  }) {
    return Reservation(
      id: id,
      title: title ?? this.title,
      category: category,
      start: start ?? this.start,
      end: end ?? this.end,
      status: status ?? this.status,
      roomType: roomType ?? this.roomType,
      building: building ?? this.building,
      floor: floor ?? this.floor,
      roomCode: roomCode ?? this.roomCode,
      locationLabel: locationLabel,
      organization: organization ?? this.organization,
      phone: phone ?? this.phone,
      purpose: purpose ?? this.purpose,
      letterName: letterName ?? this.letterName,
      meetingSummary: meetingSummary ?? this.meetingSummary,
      draftDeadline: draftDeadline ?? this.draftDeadline,
      destination: destination,
      participants: participants,
      activity: activity,
      kiokuMeetingId: kiokuMeetingId ?? this.kiokuMeetingId,
    );
  }
}
