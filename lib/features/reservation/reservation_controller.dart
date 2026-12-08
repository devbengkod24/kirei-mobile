import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config.dart';
import '../../data/local/local_store.dart';
import '../../data/models/announcement.dart';
import '../../data/models/reservation.dart';
import '../../data/providers.dart';
import '../../data/repositories/dummy_data.dart';

/// Daftar reservasi milik pengguna (data contoh, disimpan di memori).
///
/// Saat API Kirei siap, ganti isi kelas ini dengan pemanggilan API — layar
/// tidak perlu diubah karena hanya membaca `reservationsProvider`.
class ReservationsController extends StateNotifier<List<Reservation>> {
  ReservationsController(this._store) : super(DummyData.reservations()) {
    _applyLinks();
  }

  final LocalStore _store;
  int _seq = 100;

  Future<void> _applyLinks() async {
    final links = await _store.meetingLinks();
    if (links.isEmpty || !mounted) return;
    state = [
      for (final r in state)
        links.containsKey(r.id) ? r.copyWith(kiokuMeetingId: links[r.id]) : r,
    ];
  }

  Reservation? byId(String id) {
    for (final r in state) {
      if (r.id == id) return r;
    }
    return null;
  }

  String nextId(String prefix) => '$prefix-${_seq++}';

  void upsert(Reservation r) {
    final i = state.indexWhere((e) => e.id == r.id);
    if (i < 0) {
      state = [r, ...state];
    } else {
      state = [...state]..[i] = r;
    }
  }

  void remove(String id) => state = state.where((r) => r.id != id).toList();

  /// Draft → diajukan (menunggu persetujuan admin).
  void submit(String id) {
    final r = byId(id);
    if (r != null) upsert(r.copyWith(status: ReservationStatus.menunggu));
  }

  Future<void> linkMeeting(String reservationId, String meetingId) async {
    await _store.linkMeeting(reservationId, meetingId);
    final r = byId(reservationId);
    if (r != null) upsert(r.copyWith(kiokuMeetingId: meetingId));
  }
}

final reservationsProvider =
    StateNotifierProvider<ReservationsController, List<Reservation>>(
  (ref) => ReservationsController(ref.watch(localStoreProvider)),
);

final reservationByIdProvider = Provider.family<Reservation?, String>((ref, id) {
  final list = ref.watch(reservationsProvider);
  for (final r in list) {
    if (r.id == id) return r;
  }
  return null;
});

/// Pengumuman contoh. Pengumuman penalti disembunyikan saat fitur nonaktif.
final announcementsProvider = Provider<List<Announcement>>((ref) {
  return DummyData.announcements()
      .where((a) => AppConfig.penaltyEnabled || !a.isPenalty)
      .toList();
});
