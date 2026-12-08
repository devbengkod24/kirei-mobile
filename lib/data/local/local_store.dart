import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Penyimpanan lokal: token login Kioku, profil, dan tautan reservasi → meeting.
class LocalStore {
  LocalStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _kToken = 'kioku_access_token';
  static const _kUser = 'kioku_user';
  static const _kLinks = 'kioku_reservation_links';
  static const _kPending = 'kioku_pending_uploads';

  String? _token;
  String? get token => _token;

  /// Dipanggil ketika server menjawab 401 (token kedaluwarsa / tidak valid).
  final _unauthorized = StreamController<void>.broadcast();
  Stream<void> get onUnauthorized => _unauthorized.stream;
  void notifyUnauthorized() => _unauthorized.add(null);

  Future<String?> loadToken() async {
    _token = await _storage.read(key: _kToken);
    return _token;
  }

  Future<void> saveSession(String token, Map<String, dynamic> user) async {
    _token = token;
    await _storage.write(key: _kToken, value: token);
    await _storage.write(key: _kUser, value: jsonEncode(user));
  }

  Future<Map<String, dynamic>?> loadUser() async {
    final raw = await _storage.read(key: _kUser);
    if (raw == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUser(Map<String, dynamic> user) =>
      _storage.write(key: _kUser, value: jsonEncode(user));

  Future<void> clearSession() async {
    _token = null;
    await _storage.delete(key: _kToken);
    await _storage.delete(key: _kUser);
  }

  // ---- Tautan reservasi → meeting Kioku ----

  Future<Map<String, String>> _readMap(String key) async {
    final raw = await _storage.read(key: key);
    if (raw == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<Map<String, String>> meetingLinks() => _readMap(_kLinks);

  Future<void> linkMeeting(String reservationId, String meetingId) async {
    final m = await _readMap(_kLinks);
    m[reservationId] = meetingId;
    await _storage.write(key: _kLinks, value: jsonEncode(m));
  }

  // ---- Rekaman yang belum berhasil diunggah ----

  Future<Map<String, String>> pendingUploads() => _readMap(_kPending);

  Future<void> setPendingUpload(String reservationId, String? path) async {
    final m = await _readMap(_kPending);
    if (path == null) {
      m.remove(reservationId);
    } else {
      m[reservationId] = path;
    }
    await _storage.write(key: _kPending, value: jsonEncode(m));
  }
}
