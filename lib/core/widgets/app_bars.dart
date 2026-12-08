import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/format.dart';
import 'app_svg.dart';

/// "Mobile/Top Bar · Utama": logo Bengkel Koding + nama + aksi kanan.
class MainTopBar extends StatelessWidget implements PreferredSizeWidget {
  const MainTopBar({
    super.key,
    this.trailing,
    this.titleColor = Colors.black,
    this.subtitleColor = AppColors.text400,
  });

  /// Widget di kanan (lonceng notifikasi atau avatar).
  final Widget? trailing;
  final Color titleColor;
  final Color subtitleColor;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          const AppImage('logo_bengkod', width: 32, height: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bengkel Koding', style: AppText.semi(16, titleColor)),
                Text('Coworking Space',
                    style: AppText.regular(10, subtitleColor)),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Tombol lonceng di top bar utama → halaman pengumuman.
class BellButton extends StatelessWidget {
  const BellButton({super.key});

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      radius: 22,
      onTap: () => context.push('/pengumuman'),
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: AppSvg('ic_bell_dark', size: 22),
      ),
    );
  }
}

/// Avatar inisial bulat (dipakai di top bar beranda & akun).
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, required this.name, this.size = 31});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration:
          const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
      child: Text(
        Fmt.initials(name),
        style: AppText.semi(size * 0.31, Colors.white),
      ),
    );
  }
}

/// "Mobile/Top Bar · Kembali": panah kembali + judul.
class BackTopBar extends StatelessWidget implements PreferredSizeWidget {
  const BackTopBar({super.key, required this.title, this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          InkResponse(
            radius: 22,
            onTap: onBack ??
                () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                },
            child: const AppSvg('ic_back', size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.semi(16, Colors.black),
            ),
          ),
        ],
      ),
    );
  }
}
