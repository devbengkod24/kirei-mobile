import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/config.dart';
import '../api/api_client.dart';
import '../local/local_store.dart';
import '../models/kioku.dart';
import '../models/reservation.dart';

/// Akses ke backend Kioku (FastAPI): login, meeting, rekaman, notulen.
class KiokuRepository {
  KiokuRepository(this._dio, this._store);

  final Dio _dio;
  final LocalStore _store;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  // ---------------------------------------------------------------- Auth

  Future<AppUser> login(String email, String password) => _guard(() async {
        final res = await _dio.post<Map<String, dynamic>>('/auth/login',
            data: {'email': email.trim(), 'password': password});
        final data = res.data!;
        final token = data['access_token'].toString();
        var user = AppUser.fromJson(data);
        await _store.saveSession(token, user.toJson());
        // Lengkapi profil (role/job_title) bila tersedia.
        try {
          user = await me();
        } catch (_) {}
        return user;
      });

  Future<AppUser> me() => _guard(() async {
        final res = await _dio.get<Map<String, dynamic>>('/auth/me');
        final user = AppUser.fromJson(res.data!);
        await _store.saveUser(user.toJson());
        return user;
      });

  // ------------------------------------------------------------- Meetings

  Future<List<MeetingSummaryItem>> listMeetings() => _guard(() async {
        final res = await _dio.get<Map<String, dynamic>>('/meetings/',
            queryParameters: {'page': 1, 'limit': 50});
        final items = (res.data?['items'] as List?) ?? [];
        return [
          for (final i in items)
            MeetingSummaryItem.fromJson(Map<String, dynamic>.from(i as Map)),
        ];
      });

  Future<MeetingDetail> getMeeting(String id) => _guard(() async {
        final res = await _dio.get<Map<String, dynamic>>('/meetings/$id');
        return MeetingDetail.fromJson(res.data!);
      });

  /// Membuat meeting Kioku dari data reservasi (sekali per reservasi).
  Future<String> createMeetingFor(Reservation r) => _guard(() async {
        final res = await _dio.post<Map<String, dynamic>>('/meetings/', data: {
          'title': r.title,
          'scheduled_at': _isoWithOffset(r.start),
          'duration_minutes':
              r.end.difference(r.start).inMinutes.clamp(1, 24 * 60),
          'location': r.place,
          'location_building': r.building,
          'location_room': r.roomCode,
          'description': [
            if (r.organization != null) 'Organisasi: ${r.organization}',
            if (r.purpose != null) 'Keperluan: ${r.purpose}',
            'Dibuat dari reservasi SIMPUL #${r.id}',
          ].join('\n'),
          'participant_emails': <String>[],
        });
        return res.data!['id'].toString();
      });

  // ------------------------------------------------------------ Recording

  Future<void> uploadRecording(
    String meetingId,
    String filePath, {
    void Function(double progress)? onProgress,
  }) =>
      _guard(() async {
        final name = filePath.split(Platform.pathSeparator).last;
        final form = FormData.fromMap({
          'file': await MultipartFile.fromFile(
            filePath,
            filename: name,
            contentType: DioMediaType('audio', 'mp4'),
          ),
        });
        await _dio.post<dynamic>(
          '/meetings/$meetingId/recording',
          data: form,
          onSendProgress: (sent, total) {
            if (total > 0) onProgress?.call(sent / total);
          },
        );
      });

  Future<ProcessingState> processingStatus(String meetingId) =>
      _guard(() async {
        final res = await _dio.get<Map<String, dynamic>>(
            '/meetings/$meetingId/recording/status');
        return ProcessingState.fromJson(res.data!);
      });

  /// URL streaming audio + header auth untuk pemutar.
  String audioUrl(String meetingId) =>
      '${AppConfig.apiBaseUrl}/meetings/$meetingId/recording/audio';

  Map<String, String> get authHeaders =>
      {if (_store.token != null) 'Authorization': 'Bearer ${_store.token}'};

  /// Unduh file (PDF notulen / audio) ke [savePath]. Mengembalikan content-type.
  Future<String?> download(String path, String savePath) => _guard(() async {
        final res = await _dio.download(path, savePath);
        return res.headers.value(Headers.contentTypeHeader);
      });

  Future<String?> downloadNotulenPdf(String meetingId, String savePath) =>
      download('/meetings/$meetingId/notulen.pdf', savePath);

  Future<String?> downloadAudio(String meetingId, String savePath) =>
      download('/meetings/$meetingId/recording/audio', savePath);

  static String _isoWithOffset(DateTime d) {
    final off = d.timeZoneOffset;
    final sign = off.isNegative ? '-' : '+';
    final h = off.inHours.abs().toString().padLeft(2, '0');
    final m = (off.inMinutes.abs() % 60).toString().padLeft(2, '0');
    final local = d.toIso8601String().split('.').first;
    return '$local$sign$h:$m';
  }
}
