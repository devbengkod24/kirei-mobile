import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_svg.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../data/api/api_client.dart';
import 'auth_controller.dart';

/// Latar login/lupa sandi: ornamen atas (diputar 180°) dan bawah.
class AuthBackground extends StatelessWidget {
  const AuthBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bgPageAlt,
      child: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 260,
            child: RotatedBox(
              quarterTurns: 2,
              child: AppSvg('bg_top', fit: BoxFit.fill),
            ),
          ),
          const Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 260,
            child: AppSvg('bg_bottom', fit: BoxFit.fill),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _notRobot = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (!_notRobot) {
      setState(() => _error = 'Centang "Saya bukan robot" terlebih dahulu.');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(_email.text, _password.text);
      // Router otomatis pindah ke beranda.
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isNetwork || e.kind == ApiErrorKind.server) {
        context.push('/status/server-error');
      } else if (e.kind == ApiErrorKind.maintenance) {
        context.push('/status/maintenance');
      } else {
        setState(() => _error = e.kind == ApiErrorKind.unauthorized
            ? 'Email atau kata sandi salah.'
            : e.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuthBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const AppImage('logo_bengkod', width: 40, height: 40),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bengkel Koding',
                              style: AppText.semi(18, AppColors.textTitle)),
                          Text('Coworking Space',
                              style: AppText.regular(11, AppColors.textMuted)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 39),
                  Text('Masuk', style: AppText.semi(24, AppColors.textTitle)),
                  const SizedBox(height: 4),
                  Text('Ruang belajar privat dan produktif, hanya sekali klik.',
                      style: AppText.regular(13, AppColors.text500)),
                  const SizedBox(height: 15),
                  Text('Email *', style: AppText.medium(12, AppColors.text900)),
                  const SizedBox(height: 6),
                  BoxTextField(
                    controller: _email,
                    hint: 'Masukkan email mahasiswa',
                    keyboardType: TextInputType.emailAddress,
                    radius: 12,
                    borderColor: AppColors.borderSoft,
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Masukkan email yang valid'
                        : null,
                  ),
                  const SizedBox(height: 15),
                  Text('Kata Sandi *',
                      style: AppText.medium(12, AppColors.text900)),
                  const SizedBox(height: 6),
                  BoxTextField(
                    controller: _password,
                    hint: '••••••••••••',
                    obscure: _obscure,
                    radius: 12,
                    borderColor: AppColors.borderSoft,
                    textInputAction: TextInputAction.done,
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Kata sandi wajib diisi'
                        : null,
                    suffix: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: AppSvg('ic_eye',
                          size: 18,
                          color: _obscure ? null : AppColors.navyBrand),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      onTap: () => context.push('/lupa-sandi'),
                      child: Text('Lupa kata sandi?',
                          style: AppText.medium(12, AppColors.navyBrand)),
                    ),
                  ),
                  const SizedBox(height: 15),
                  _NotRobotBox(
                    value: _notRobot,
                    onChanged: (v) => setState(() => _notRobot = v),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: AppText.regular(12, AppColors.danger)),
                  ],
                  const SizedBox(height: 15),
                  PillButton(
                    label: 'Masuk',
                    height: 45,
                    loading: _loading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      'Dengan masuk, Anda menyetujui Syarat & Ketentuan serta Kebijakan Privasi.',
                      textAlign: TextAlign.center,
                      style: AppText.regular(11, AppColors.textMuted),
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

class _NotRobotBox extends StatelessWidget {
  const _NotRobotBox({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF9FAFB),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.borderSoft),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onChanged(!value),
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: value ? AppColors.navyBrand : Colors.white,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: value ? AppColors.navyBrand : AppColors.text400,
                      width: 2,
                    ),
                  ),
                  child: value
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Saya bukan robot',
                      style: AppText.regular(13, AppColors.text900)),
                ),
                Text('reCAPTCHA', style: AppText.regular(9, AppColors.text500)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    // Backend Kioku belum punya endpoint permintaan reset kata sandi
    // (reset hanya bisa dipicu superadmin), jadi beri tahu pengguna.
    showSnack(context,
        'Permintaan reset belum didukung server. Hubungi admin untuk mengatur ulang kata sandi.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuthBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => context.pop(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppSvg('ic_arrow_left', size: 18),
                        const SizedBox(width: 6),
                        Text('Kembali ke Login',
                            style: AppText.medium(13, AppColors.navyBrand)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        color: AppColors.blueTint, shape: BoxShape.circle),
                    child: const AppSvg('ic_lock', size: 28),
                  ),
                  const SizedBox(height: 16),
                  Text('Lupa Kata Sandi?',
                      style: AppText.semi(22, AppColors.textTitle)),
                  const SizedBox(height: 16),
                  Text(
                    'Tenang, isi email mahasiswa dan kami akan mengirim link untuk reset kata sandi.',
                    style: AppText.regular(13, AppColors.text500),
                  ),
                  const SizedBox(height: 16),
                  Text('Email', style: AppText.medium(12, AppColors.text900)),
                  const SizedBox(height: 6),
                  BoxTextField(
                    controller: _email,
                    hint: 'example@mhs.dinus.ac.id',
                    keyboardType: TextInputType.emailAddress,
                    radius: 12,
                    borderColor: AppColors.borderSoft,
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Masukkan email yang valid'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  PillButton(label: 'Kirim Email', onPressed: _submit),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
