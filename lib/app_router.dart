import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'data/models/reservation.dart';
import 'features/account/account_screens.dart';
import 'features/announcement/announcement_screens.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/splash_screen.dart';
import 'features/home/home_screen.dart';
import 'features/kioku/notulen_detail_screen.dart';
import 'features/kioku/notulen_list_screen.dart';
import 'features/kioku/processing_screen.dart';
import 'features/kioku/recording_screen.dart';
import 'features/reservation/create_screens.dart';
import 'features/reservation/reservation_detail_screen.dart';
import 'features/reservation/reservation_list_screen.dart';
import 'features/shell/main_shell.dart';
import 'features/status/status_screens.dart';

/// Memberi tahu GoRouter setiap status login berubah.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen<AuthState>(authControllerProvider, (_, _) => notifyListeners());
  }
}

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh(ref);
  ref.onDispose(refresh.dispose);

  const publicPaths = {'/login', '/lupa-sandi'};

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider).status;
      final loc = state.matchedLocation;
      final isPublic =
          publicPaths.contains(loc) || loc.startsWith('/status/');

      if (auth == AuthStatus.unknown) return loc == '/' ? null : '/';
      if (auth == AuthStatus.signedOut) {
        return isPublic ? null : '/login';
      }
      // Sudah login.
      if (loc == '/' || publicPaths.contains(loc)) return '/home';
      return null;
    },
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
          path: '/lupa-sandi', builder: (_, _) => const ForgotPasswordScreen()),

      // Halaman status
      GoRoute(
          path: '/status/server-error',
          builder: (_, _) => const ServerErrorScreen()),
      GoRoute(
          path: '/status/tidak-ditemukan',
          builder: (_, _) => const NotFoundScreen()),
      GoRoute(
          path: '/status/maintenance',
          builder: (_, _) => const MaintenanceScreen()),
      GoRoute(
          path: '/status/berhasil',
          builder: (_, _) => const BookingSuccessScreen()),
      GoRoute(
          path: '/status/kedaluwarsa',
          builder: (_, _) => const LinkExpiredScreen()),

      // Navigasi bawah
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/reservasi',
              builder: (_, state) => ReservationListScreen(
                key: ValueKey(state.uri.queryParameters['tab']),
                initialTab: state.uri.queryParameters['tab'],
              ),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, state) =>
                      ReservationDetailScreen(id: state.pathParameters['id']!),
                ),
              ],
            ),
            GoRoute(
                path: '/buat',
                builder: (_, _) => const CreateCategoryScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/kioku', builder: (_, _) => const NotulenListScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/akun', builder: (_, _) => const AccountScreen()),
          ]),
        ],
      ),

      // Form reservasi (tanpa navigasi bawah)
      GoRoute(
          path: '/form/ruangan', builder: (_, _) => const RoomStep1Screen()),
      GoRoute(
        path: '/form/ruangan/pilih',
        builder: (_, state) {
          final d = state.extra;
          return d is RoomDraft
              ? RoomStep2Screen(draft: d)
              : const RoomStep1Screen();
        },
      ),
      GoRoute(
        path: '/form/detail',
        builder: (_, state) {
          final r = state.extra;
          return r is Reservation
              ? BookingDetailScreen(reservation: r)
              : const RoomStep1Screen();
        },
      ),
      GoRoute(
          path: '/form/kendaraan',
          builder: (_, _) => const VehicleFormScreen()),
      GoRoute(path: '/form/gor', builder: (_, _) => const GorFormScreen()),

      // Kioku
      GoRoute(path: '/rekam', builder: (_, _) => const RecordingScreen()),
      GoRoute(
        path: '/kioku/proses/:rid',
        builder: (_, state) => ProcessingScreen(
          reservationId: state.pathParameters['rid']!,
          duration: state.extra is Duration ? state.extra as Duration : null,
        ),
      ),
      GoRoute(
        path: '/kioku/notulen/:mid',
        builder: (_, state) =>
            NotulenDetailScreen(meetingId: state.pathParameters['mid']!),
      ),

      // Pengumuman & akun
      GoRoute(
          path: '/pengumuman',
          builder: (_, _) => const AnnouncementListScreen()),
      GoRoute(
        path: '/pengumuman/:id',
        builder: (_, state) =>
            AnnouncementDetailScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(path: '/akun/profil', builder: (_, _) => const ProfileScreen()),
      GoRoute(
          path: '/akun/sandi',
          builder: (_, _) => const ChangePasswordScreen()),
      GoRoute(
          path: '/akun/hubungi', builder: (_, _) => const ContactScreen()),
      GoRoute(path: '/akun/faq', builder: (_, _) => const FaqScreen()),
    ],
  );
});
