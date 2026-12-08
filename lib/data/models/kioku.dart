import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Pengguna yang login ke backend Kioku.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.role,
    this.jobTitle,
  });

  final String id;
  final String name;
  final String email;
  final String? role;
  final String? jobTitle;

  /// Label status yang tampil di profil ("Dosen", "Mahasiswa", ...).
  String get statusLabel {
    if (jobTitle != null && jobTitle!.trim().isNotEmpty) return jobTitle!;
    final e = email.toLowerCase();
    if (e.contains('@mhs.')) return 'Mahasiswa';
    if (e.startsWith('dosen') || e.contains('@dosen.')) return 'Dosen';
    return 'Pengguna';
  }

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'].toString(),
        name: (j['name'] ?? '').toString(),
        email: (j['email'] ?? '').toString(),
        role: j['role']?.toString(),
        jobTitle: j['job_title']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'job_title': jobTitle,
      };
}

/// Status pipeline pemrosesan rekaman di Kioku.
enum ProcessingStatus {
  none,
  queued,
  transcribing,
  diarizing,
  extracting,
  sendingEmail,
  completed,
  failed;

  static ProcessingStatus parse(String? s) => switch (s) {
        'queued' => queued,
        'transcribing' => transcribing,
        'diarizing' => diarizing,
        'extracting' => extracting,
        'sending_email' => sendingEmail,
        'completed' => completed,
        'failed' => failed,
        _ => none,
      };

  bool get isProcessing =>
      this == queued ||
      this == transcribing ||
      this == diarizing ||
      this == extracting ||
      this == sendingEmail;
}

/// "Kioku/Badge Status" di daftar notulen.
enum NotulenBadge { menungguRapat, memproses, siap, gagal }

extension NotulenBadgeX on NotulenBadge {
  String get label => switch (this) {
        NotulenBadge.menungguRapat => 'MENUNGGU RAPAT',
        NotulenBadge.memproses => 'MEMPROSES',
        NotulenBadge.siap => 'SIAP',
        NotulenBadge.gagal => 'GAGAL',
      };
  Color get foreground => switch (this) {
        NotulenBadge.menungguRapat => AppColors.navy,
        NotulenBadge.memproses => AppColors.warning,
        NotulenBadge.siap => AppColors.success,
        NotulenBadge.gagal => AppColors.danger,
      };
  Color get background => switch (this) {
        NotulenBadge.menungguRapat => AppColors.blueTint,
        NotulenBadge.memproses => AppColors.warningBg,
        NotulenBadge.siap => AppColors.successBg,
        NotulenBadge.gagal => AppColors.dangerBg2,
      };

  static NotulenBadge from(ProcessingStatus s) => switch (s) {
        ProcessingStatus.none => NotulenBadge.menungguRapat,
        ProcessingStatus.completed => NotulenBadge.siap,
        ProcessingStatus.failed => NotulenBadge.gagal,
        _ => NotulenBadge.memproses,
      };
}

DateTime _parseDate(dynamic v) =>
    DateTime.tryParse(v?.toString() ?? '')?.toLocal() ?? DateTime.now();

/// Satu baris di `GET /meetings`.
class MeetingSummaryItem {
  const MeetingSummaryItem({
    required this.id,
    required this.title,
    required this.scheduledAt,
    this.location,
    required this.hasRecording,
    required this.processing,
  });

  final String id;
  final String title;
  final DateTime scheduledAt;
  final String? location;
  final bool hasRecording;
  final ProcessingStatus processing;

  NotulenBadge get badge => NotulenBadgeX.from(processing);

  factory MeetingSummaryItem.fromJson(Map<String, dynamic> j) =>
      MeetingSummaryItem(
        id: j['id'].toString(),
        title: (j['title'] ?? '').toString(),
        scheduledAt: _parseDate(j['scheduled_at']),
        location: j['location']?.toString(),
        hasRecording: j['has_recording'] == true,
        processing: ProcessingStatus.parse(j['processing_status']?.toString()),
      );
}

class TranscriptSegment {
  const TranscriptSegment({
    required this.speaker,
    required this.start,
    required this.end,
    required this.text,
  });

  final String speaker;
  final double start;
  final double end;
  final String text;

  factory TranscriptSegment.fromJson(Map<String, dynamic> j) =>
      TranscriptSegment(
        speaker: (j['speaker'] ?? 'SPEAKER_00').toString(),
        start: (j['start'] as num?)?.toDouble() ?? 0,
        end: (j['end'] as num?)?.toDouble() ?? 0,
        text: (j['text'] ?? '').toString(),
      );
}

class MeetingNotes {
  const MeetingNotes({
    required this.tldr,
    required this.decisions,
    required this.topics,
  });

  final String tldr;
  final List<String> decisions;
  final List<String> topics;

  factory MeetingNotes.fromJson(Map<String, dynamic> j) => MeetingNotes(
        tldr: (j['tldr'] ?? '').toString(),
        decisions: [for (final d in (j['decisions'] as List? ?? [])) '$d'],
        topics: [for (final t in (j['topics'] as List? ?? [])) '$t'],
      );
}

class ActionItem {
  const ActionItem({
    required this.task,
    this.assignee,
    this.dueDate,
    this.done = false,
  });

  final String task;
  final String? assignee;
  final DateTime? dueDate;
  final bool done;

  factory ActionItem.fromJson(Map<String, dynamic> j) {
    final a = j['assignee'];
    String? name;
    if (a is Map) name = (a['name'] ?? a['email'])?.toString();
    return ActionItem(
      task: (j['task'] ?? '').toString(),
      assignee: name ?? j['assignee_name']?.toString(),
      dueDate: DateTime.tryParse(j['due_date']?.toString() ?? ''),
      done: j['status']?.toString() == 'done',
    );
  }
}

class RecordingInfo {
  const RecordingInfo({this.duration, required this.size});

  final Duration? duration;
  final int size;

  factory RecordingInfo.fromJson(Map<String, dynamic> j) => RecordingInfo(
        duration: (j['duration'] as num?) == null
            ? null
            : Duration(
                milliseconds: ((j['duration'] as num) * 1000).round()),
        size: (j['size'] as num?)?.toInt() ?? 0,
      );
}

/// `GET /meetings/:id`
class MeetingDetail {
  const MeetingDetail({
    required this.id,
    required this.title,
    required this.scheduledAt,
    required this.durationMinutes,
    this.location,
    this.building,
    this.room,
    required this.processing,
    this.recording,
    this.segments = const [],
    this.notes,
    this.actionItems = const [],
    this.deleted = false,
  });

  final String id;
  final String title;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String? location;
  final String? building;
  final String? room;
  final ProcessingStatus processing;
  final RecordingInfo? recording;
  final List<TranscriptSegment> segments;
  final MeetingNotes? notes;
  final List<ActionItem> actionItems;
  final bool deleted;

  DateTime get endAt => scheduledAt.add(Duration(minutes: durationMinutes));
  NotulenBadge get badge => NotulenBadgeX.from(processing);

  String get placeLabel {
    final parts = [
      if (building != null && building!.isNotEmpty) building!,
      if (room != null && room!.isNotEmpty) room!,
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    return location ?? '-';
  }

  factory MeetingDetail.fromJson(Map<String, dynamic> j) {
    if (j['deleted'] == true) {
      return MeetingDetail(
        id: j['id'].toString(),
        title: '',
        scheduledAt: DateTime.now(),
        durationMinutes: 0,
        processing: ProcessingStatus.none,
        deleted: true,
      );
    }
    final t = j['transcript'];
    List segs = const [];
    if (t is Map && t['segments'] is List) segs = t['segments'] as List;
    if (t is List) segs = t;
    final s = j['summary'];
    final rec = j['recording'];
    return MeetingDetail(
      id: j['id'].toString(),
      title: (j['title'] ?? '').toString(),
      scheduledAt: _parseDate(j['scheduled_at']),
      durationMinutes: (j['duration_minutes'] as num?)?.toInt() ?? 60,
      location: j['location']?.toString(),
      building: j['location_building']?.toString(),
      room: j['location_room']?.toString(),
      processing: ProcessingStatus.parse(j['processing_status']?.toString() ??
          (rec is Map ? rec['processing_status']?.toString() : null)),
      recording: rec is Map
          ? RecordingInfo.fromJson(Map<String, dynamic>.from(rec))
          : null,
      segments: [
        for (final e in segs)
          if (e is Map) TranscriptSegment.fromJson(Map<String, dynamic>.from(e)),
      ],
      notes: s is Map ? MeetingNotes.fromJson(Map<String, dynamic>.from(s)) : null,
      actionItems: [
        for (final a in (j['action_items'] as List? ?? []))
          if (a is Map) ActionItem.fromJson(Map<String, dynamic>.from(a)),
      ],
    );
  }
}

/// `GET /meetings/:id/recording/status`
class ProcessingState {
  const ProcessingState({required this.status, this.steps = const {}, this.error});

  final ProcessingStatus status;
  final Map<String, String> steps;
  final String? error;

  factory ProcessingState.fromJson(Map<String, dynamic> j) => ProcessingState(
        status: ProcessingStatus.parse(j['processing_status']?.toString()),
        steps: {
          for (final e in ((j['steps'] as Map?) ?? {}).entries)
            e.key.toString(): e.value.toString(),
        },
        error: j['error']?.toString(),
      );
}
