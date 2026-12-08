import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_svg.dart';

/// Kerangka dengan "Mobile/Bottom Nav": Beranda · Reservasi · Kioku · Aksi.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _items = [
    ('Beranda', 'nav_home', 'nav_home_off'),
    ('Reservasi', 'nav_reservasi_on', 'nav_reservasi'),
    ('Kioku', 'nav_kioku_on', 'nav_kioku'),
    ('Aksi', 'nav_aksi_on', 'nav_aksi'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.borderNav)),
          boxShadow: [
            BoxShadow(
                color: AppColors.shadow, blurRadius: 8, offset: Offset(0, -4)),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < _items.length; i++)
                    _NavItem(
                      label: _items[i].$1,
                      icon: navigationShell.currentIndex == i
                          ? _items[i].$2
                          : _items[i].$3,
                      selected: navigationShell.currentIndex == i,
                      onTap: () => navigationShell.goBranch(
                        i,
                        initialLocation: i == navigationShell.currentIndex,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 36,
      child: SizedBox(
        width: 64,
        height: 48,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppSvg(icon, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: selected
                  ? AppText.semi(11, AppColors.navy)
                  : AppText.regular(11, AppColors.text500),
            ),
          ],
        ),
      ),
    );
  }
}
