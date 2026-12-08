import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_svg.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/page_background.dart';

/// Template halaman error/status ("Masuk, Error & Status (HP)").
class StatusPage extends StatelessWidget {
  const StatusPage({
    super.key,
    required this.watermark,
    required this.watermarkSize,
    required this.illustration,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.orbits = true,
    this.illustrationSize = const Size(330, 200),
  });

  final String watermark;
  final double watermarkSize;
  final String illustration;
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool orbits;
  final Size illustrationSize;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageBackground(
        color: AppColors.bgPageAlt,
        bottomDecor: 'bg_bottom_err',
        bottomDecorHeight: 260,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 14),
                const _Brand(),
                const SizedBox(height: 40),
                _IllustrationCard(
                  watermark: watermark,
                  watermarkSize: watermarkSize,
                  illustration: illustration,
                  orbits: orbits,
                  size: illustrationSize,
                ),
                const SizedBox(height: 30),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppText.style(22,
                      weight: FontWeight.w600,
                      color: AppColors.textTitle,
                      height: 32 / 22),
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppText.style(14,
                      color: AppColors.textError, height: 23 / 14),
                ),
                const Spacer(),
                PillButton(label: primaryLabel, onPressed: onPrimary),
                if (secondaryLabel != null) ...[
                  const SizedBox(height: 12),
                  PillButton(
                      label: secondaryLabel!,
                      onPressed: onSecondary,
                      outline: true),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const AppImage('logo_bengkod', width: 32, height: 32),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bengkel Koding', style: AppText.semi(15, AppColors.textTitle)),
            Text('Coworking Space',
                style: AppText.regular(10, AppColors.textMuted)),
          ],
        ),
      ],
    );
  }
}

class _IllustrationCard extends StatelessWidget {
  const _IllustrationCard({
    required this.watermark,
    required this.watermarkSize,
    required this.illustration,
    required this.orbits,
    required this.size,
  });

  final String watermark;
  final double watermarkSize;
  final String illustration;
  final bool orbits;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 350,
        height: 306,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFFE6EAF2)),
          boxShadow: const [
            BoxShadow(
                color: AppColors.shadow, blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: watermarkSize > 100 ? 8 : 15,
              left: 0,
              right: 0,
              child: Text(
                watermark,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: AppText.style(
                  watermarkSize,
                  weight: FontWeight.w700,
                  color: AppColors.watermark,
                  letterSpacing: watermarkSize * 0.03,
                  height: 1.2,
                ),
              ),
            ),
            if (orbits) ...const [
              Positioned(left: 194, top: 169, child: AppSvg('wm_orbit_220', size: 220)),
              Positioned(left: 176, top: 151, child: AppSvg('wm_orbit_256', size: 256)),
              Positioned(left: 158, top: 133, child: AppSvg('wm_orbit_292', size: 292)),
            ],
            Positioned(
              left: (350 - size.width) / 2,
              top: 306 - size.height - 9,
              width: size.width,
              height: size.height,
              child: AppImage(illustration, fit: BoxFit.contain),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Halaman

class ServerErrorScreen extends StatelessWidget {
  const ServerErrorScreen({super.key});

  @override
  Widget build(BuildContext context) => StatusPage(
        watermark: '504',
        watermarkSize: 126,
        illustration: 'kartun_504',
        title: 'Oops! Terjadi masalah saat menghubungkan ke server',
        message:
            'Server kami sedang sibuk memenuhi permintaan Anda. Silakan coba beberapa saat lagi.',
        primaryLabel: 'Coba Lagi',
        onPrimary: () => context.canPop() ? context.pop() : context.go('/'),
        secondaryLabel: 'Kembali ke Beranda',
        onSecondary: () => context.go('/home'),
      );
}

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) => StatusPage(
        watermark: '404',
        watermarkSize: 126,
        illustration: 'kartun_404',
        title: 'Halaman tidak ditemukan',
        message:
            'Halaman yang Anda cari mungkin sudah dipindahkan atau tidak tersedia.',
        primaryLabel: 'Kembali ke Beranda',
        onPrimary: () => context.go('/home'),
      );
}

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) => StatusPage(
        watermark: 'UPDATE',
        watermarkSize: 66,
        illustration: 'kartun_update',
        title: 'Sedang dalam pemeliharaan',
        message:
            'Kami sedang meningkatkan layanan. Silakan kembali beberapa saat lagi.',
        primaryLabel: 'Kembali ke Beranda',
        onPrimary: () => context.go('/home'),
      );
}

class BookingSuccessScreen extends StatelessWidget {
  const BookingSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) => StatusPage(
        watermark: 'BERHASIL',
        watermarkSize: 52,
        illustration: 'kartun_berhasil',
        illustrationSize: const Size(300, 210),
        orbits: false,
        title: 'Pesanan Berhasil!',
        message:
            'Kamu telah berhasil mengonfirmasi reservasi ini. Tunggu persetujuan admin, info lengkap ada di aplikasi.',
        primaryLabel: 'Masuk ke Aplikasi',
        onPrimary: () => context.go('/reservasi'),
      );
}

class LinkExpiredScreen extends StatelessWidget {
  const LinkExpiredScreen({super.key});

  @override
  Widget build(BuildContext context) => StatusPage(
        watermark: 'EXPIRED',
        watermarkSize: 62,
        illustration: 'kartun_expired',
        illustrationSize: const Size(300, 210),
        orbits: false,
        title: 'Tautan Tidak Berlaku!',
        message:
            'Maaf, tautan konfirmasi ini sudah kedaluwarsa. Silakan hubungi pemesan untuk informasi lebih lanjut.',
        primaryLabel: 'Kembali',
        onPrimary: () => context.canPop() ? context.pop() : context.go('/'),
      );
}
