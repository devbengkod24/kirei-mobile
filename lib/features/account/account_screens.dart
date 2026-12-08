import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_bars.dart';
import '../../core/widgets/app_svg.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../core/widgets/page_background.dart';
import '../auth/auth_controller.dart';

// ================================================================ Akun

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final name = user?.name ?? '-';

    Widget group(List<(String icon, String label, String route)> items) =>
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++)
                Material(
                  color: Colors.white,
                  child: InkWell(
                    onTap: () => context.push(items[i].$3),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        border: i < items.length - 1
                            ? const Border(
                                bottom:
                                    BorderSide(color: AppColors.dividerSoft))
                            : null,
                      ),
                      child: Row(
                        children: [
                          AppSvg(items[i].$1, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(items[i].$2,
                                style: AppText.regular(14, AppColors.text900)),
                          ),
                          const AppSvg('ic_chevron_small', size: 16),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );

    return PageBackground(
      bottomDecor: 'bg_bottom_akun',
      bottomDecorHeight: 260,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const MainTopBar(trailing: BellButton()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        InitialAvatar(name: name, size: 52),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: AppText.semi(15, Colors.black)),
                              const SizedBox(height: 2),
                              Text(user?.email ?? '',
                                  style: AppText.regular(12, AppColors.text500)),
                              const SizedBox(height: 2),
                              StatusChip(
                                text: (user?.statusLabel ?? 'Pengguna')
                                    .toUpperCase(),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                background: AppColors.blueTint,
                                foreground: AppColors.navy,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Akun', style: AppText.semi(12, AppColors.text500)),
                  const SizedBox(height: 12),
                  group(const [
                    ('ic_user', 'Profil', '/akun/profil'),
                    ('ic_key', 'Ubah Kata Sandi', '/akun/sandi'),
                    ('ic_megaphone', 'Pengumuman', '/pengumuman'),
                  ]),
                  const SizedBox(height: 12),
                  Text('Bantuan', style: AppText.semi(12, AppColors.text500)),
                  const SizedBox(height: 12),
                  group(const [
                    ('ic_phone', 'Hubungi Kami', '/akun/hubungi'),
                    ('ic_help', 'FAQ', '/akun/faq'),
                  ]),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    onTap: () => _confirmLogout(context, ref),
                    child: Row(
                      children: [
                        const AppSvg('ic_logout', size: 20),
                        const SizedBox(width: 12),
                        Text('Logout', style: AppText.medium(14, AppColors.danger)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Keluar dari akun?', style: AppText.semi(16, Colors.black)),
        content: Text('Anda perlu masuk kembali untuk memakai aplikasi.',
            style: AppText.regular(13, AppColors.text600)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Batal', style: AppText.medium(13, AppColors.navy)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Logout', style: AppText.medium(13, AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authControllerProvider.notifier).logout();
  }
}

// ================================================================ Profil

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    Widget field(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: LabeledField(
            label: label,
            child: TapField(text: value),
          ),
        );

    return Scaffold(
      body: PageBackground(
        fullGradient: true,
        bottomDecor: 'bg_bottom_detail',
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'Profil'),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () =>
                      ref.read(authControllerProvider.notifier).refreshProfile(),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Center(
                          child: InitialAvatar(name: user?.name ?? '?', size: 80)),
                      const SizedBox(height: 24),
                      field('STATUS', user?.statusLabel ?? '-'),
                      field('NAMA LENGKAP', user?.name ?? '-'),
                      field('EMAIL', user?.email ?? '-'),
                      Text(
                        'Data profil diambil dari akun kampus dan tidak dapat diubah di sini.',
                        style: AppText.regular(11, AppColors.text400),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================================================================ Ubah sandi

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  final _show = [false, false, false];

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    // Backend Kioku belum menyediakan endpoint ganti kata sandi.
    showSnack(context,
        'Ganti kata sandi belum didukung server Kioku. Hubungi admin untuk mengatur ulang.');
  }

  Widget _pw(int i, String label, String hint, TextEditingController c,
      String? Function(String?) validator) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: LabeledField(
        label: label,
        child: BoxTextField(
          controller: c,
          hint: hint,
          obscure: !_show[i],
          validator: validator,
          suffix: IconButton(
            onPressed: () => setState(() => _show[i] = !_show[i]),
            icon: AppSvg('ic_eye',
                size: 18, color: _show[i] ? AppColors.navy : null),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageBackground(
        fullGradient: true,
        bottomDecor: 'bg_bottom_detail',
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'Ubah Kata Sandi'),
              Expanded(
                child: Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text('Pastikan kata sandi mudah diingat dan sulit ditebak.',
                          style: AppText.regular(12, AppColors.text500)),
                      const SizedBox(height: 14),
                      _pw(0, 'KATA SANDI LAMA', 'Masukkan kata sandi lama', _old,
                          (v) => (v ?? '').isEmpty ? 'Wajib diisi' : null),
                      _pw(1, 'KATA SANDI BARU', 'Masukkan kata sandi baru', _new,
                          (v) => (v ?? '').length < 6
                              ? 'Minimal 6 karakter'
                              : null),
                      _pw(2, 'KONFIRMASI KATA SANDI BARU',
                          'Ulangi kata sandi baru', _confirm,
                          (v) => v != _new.text
                              ? 'Konfirmasi tidak sama'
                              : null),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: AppButton(label: 'Simpan Kata Sandi', onPressed: _save),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================================================================ Hubungi kami

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  String? _category;
  final _desc = TextEditingController();

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  void _send() {
    if (_category == null || _desc.text.trim().isEmpty) {
      showSnack(context, 'Pilih kategori dan isi deskripsi masalah.');
      return;
    }
    // Belum ada backend pengaduan (data contoh) — jangan klaim terkirim.
    showSnack(context,
        'Pengaduan belum terhubung ke server. Untuk sementara, hubungi kontak di bawah.');
  }

  @override
  Widget build(BuildContext context) {
    Widget contact(String icon, String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSvg(icon, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.regular(11, AppColors.text500)),
                    const SizedBox(height: 2),
                    Text(value, style: AppText.medium(14, AppColors.text900)),
                  ],
                ),
              ),
            ],
          ),
        );

    return Scaffold(
      body: PageBackground(
        fullGradient: true,
        bottomDecor: 'bg_bottom_detail',
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'Hubungi Kami'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('Formulir Pengaduan',
                        style: AppText.semi(16, Colors.black)),
                    const SizedBox(height: 12),
                    LabeledField(
                      label: 'KATEGORI PENGADUAN',
                      child: TapField(
                        text: _category ?? 'Pilih kategori',
                        placeholder: _category == null,
                        trailingIcon: 'ic_chevron_down',
                        onTap: () async {
                          final v = await pickOption(context,
                              title: 'Kategori pengaduan',
                              options: const [
                                'Reservasi',
                                'Fasilitas ruangan',
                                'Kioku / notulen rapat',
                                'Akun',
                                'Lainnya',
                              ],
                              selected: _category);
                          if (v != null) setState(() => _category = v);
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    LabeledField(
                      label: 'DESKRIPSI',
                      child: BoxTextField(
                        controller: _desc,
                        hint: 'Masukkan deskripsi masalah Anda di sini',
                        maxLines: 4,
                        minLines: 4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppButton(label: 'Laporkan Masalah', onPressed: _send),
                    const SizedBox(height: 16),
                    Text('Kontak lain',
                        style: AppText.semi(12, AppColors.text500)),
                    const SizedBox(height: 12),
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                      child: Column(
                        children: [
                          contact('ic_whatsapp', 'WhatsApp', '+62 812-3456-789'),
                          contact('ic_mail', 'Email Support',
                              'sarpas@university.ac.id'),
                          contact('ic_pin', 'Alamat Kantor',
                              'Gedung Pusat Sarpras, Lt. 2, Kampus Utama, Semarang'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================================================================ FAQ

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  int? _open = 0;

  static const _items = [
    (
      'Apakah saya bisa membatalkan atau mengubah jadwal reservasi?',
      'Reservasi yang masih berupa draft bisa diubah atau dihapus. Setelah diajukan, hubungi admin melalui menu Hubungi Kami.'
    ),
    (
      'Apa yang terjadi jika saya tidak hadir atau terlambat?',
      'Jika tidak hadir atau konfirmasi kehadiran dalam 1 jam dari waktu reservasi, reservasi akan hangus dan ruangan dapat dipakai pengguna lain.'
    ),
    (
      'Bagaimana cara merekam rapat di meeting room?',
      'Pesan meeting room dengan Ringkasan Rapat aktif. Mulai 10 menit sebelum rapat, buka reservasi lalu ketuk "Aktifkan Perekaman". HP Anda akan merekam rapat; tekan "Selesaikan Rekaman" saat rapat usai dan Kioku akan membuat transkrip, ringkasan, serta action items.'
    ),
    (
      'Siapa yang bisa melihat notulen rapat?',
      'Hanya Anda sebagai pemesan. Unduh PDF notulen dari menu Kioku untuk dibagikan ke peserta rapat.'
    ),
    (
      'Apakah saya bisa memperpanjang waktu penggunaan ruangan?',
      'Perpanjangan dilakukan dengan membuat reservasi baru bila ruangan masih tersedia pada jam berikutnya.'
    ),
    (
      'Apakah saya hanya bisa reservasi untuk minggu ini saja?',
      'Reservasi ruangan dapat dibuat hingga 90 hari ke depan, selama ruangan tersedia.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageBackground(
        fullGradient: true,
        bottomDecor: 'bg_bottom_detail',
        child: SafeArea(
          child: Column(
            children: [
              const BackTopBar(title: 'FAQ'),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final open = _open == i;
                    return AppCard(
                      onTap: () => setState(() => _open = open ? null : i),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(_items[i].$1,
                                    style: AppText.semi(13, Colors.black)),
                              ),
                              const SizedBox(width: 8),
                              RotatedBox(
                                quarterTurns: open ? 2 : 0,
                                child: const AppSvg('ic_chevron_down', size: 18),
                              ),
                            ],
                          ),
                          if (open) ...[
                            const SizedBox(height: 8),
                            Text(_items[i].$2,
                                style: AppText.regular(12, AppColors.text500)),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
