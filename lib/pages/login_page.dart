import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_button_styles.dart';
import '../theme/app_text_styles.dart';
import '../utils/validators.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  // Minggu 9: tidak ada lagi kredensial bawaan. Gunakan akun simulasi
  // yang dibuat lewat Firebase Authentication (jangan pakai password asli).
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    await context.read<AuthProvider>().login(
      _emailController.text.trim(),
      _passwordController.text,
    );
  }

  Future<void> _tampilkanLupaSandi() async {
    final controller = TextEditingController(
      text: _emailController.text.contains('@') ? _emailController.text.trim() : '',
    );
    final auth = context.read<AuthProvider>();
    final berhasil = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset kata sandi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Masukkan email akun Anda. Firebase akan mengirim tautan untuk membuat kata sandi baru.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email terdaftar',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            if (auth.errorMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(auth.errorMessage,
                    style: const TextStyle(color: AppColors.error, fontSize: 12)),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kirim Tautan'),
          ),
        ],
      ),
    );
    if (berhasil != true || controller.text.trim().isEmpty) return;
    auth.resetStatus();
    final terkirim = await auth.resetPassword(controller.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(terkirim
            ? 'Tautan reset dikirim ke ${controller.text.trim()}'
            : (auth.errorMessage.isNotEmpty
                ? auth.errorMessage
                : 'Email tidak ditemukan')),
        backgroundColor: terkirim ? AppColors.primary : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height - 48,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo / Title
                Icon(Icons.book, size: 64, color: AppColors.primary),
                const SizedBox(height: 16),
                Text(
                  'Toko Buku Novel',
                  style: AppTextStyles.h1.copyWith(fontSize: 28),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Buku baru, cerita baru!',
                  style: AppTextStyles.bodySecondary,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),

                // Form
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: validateEmail,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility),
                            onPressed: () {
                              setState(() => _obscurePassword = !_obscurePassword);
                            },
                          ),
                        ),
                        validator: (v) => validatePassword(v),
                      ),
                      const SizedBox(height: 8),
                      // Error message
                      if (auth.errorMessage.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: AppColors.errorBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  auth.errorMessage,
                                  style: TextStyle(color: AppColors.error, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      // Lupa kata sandi
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _tampilkanLupaSandi,
                          child: Text(
                            'Lupa kata sandi?',
                            style: TextStyle(color: AppColors.primary, fontSize: 13),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Tombol Masuk: DINONAKTIFKAN selama proses (Latihan 2)
                      ElevatedButton(
                        style: AppButtonStyles.primary,
                        onPressed: auth.status == AuthStatus.loading
                            ? null
                            : _handleLogin,
                        child: auth.status == AuthStatus.loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Masuk'),
                      ),
                      const SizedBox(height: 16),
                      // Tautan Daftar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Belum punya akun? ', style: AppTextStyles.bodySecondary),
                          TextButton(
                        onPressed: () {
                          // Minggu 9 — perbaikan temuan uji: pesan error login
                          // jangan terbawa ke halaman Daftar.
                          context.read<AuthProvider>().resetStatus();
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const RegisterPage()),
                          );
                        },
                        child: Text(
                          'Daftar',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      // Hint
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Akun uji — tekan untuk mengisi otomatis',
                              style: AppTextStyles.caption
                                  .copyWith(fontWeight: FontWeight.w600),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: ActionChip(
                                    avatar: const Icon(Icons.person_outline,
                                        size: 14, color: AppColors.primary),
                                    label: const Text('Pelanggan',
                                        style: TextStyle(fontSize: 11)),
                                    backgroundColor: Colors.white,
                                    side: BorderSide(color: AppColors.border),
                                    onPressed: () {
                                      context.read<AuthProvider>().resetStatus();
                                      setState(() {
                                        _emailController.text =
                                            'annisa@toko.com';
                                        _passwordController.text =
                                            'toko123456';
                                        _obscurePassword = false;
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ActionChip(
                                    avatar: const Icon(
                                        Icons.admin_panel_settings_outlined,
                                        size: 14,
                                        color: AppColors.primary),
                                    label: const Text('Admin',
                                        style: TextStyle(fontSize: 11)),
                                    backgroundColor: Colors.white,
                                    side: BorderSide(color: AppColors.border),
                                    onPressed: () {
                                      context.read<AuthProvider>().resetStatus();
                                      setState(() {
                                        _emailController.text =
                                            'admin@toko.com';
                                        _passwordController.text =
                                            'admin123456';
                                        _obscurePassword = false;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'annisa@toko.com / toko123456',
                              style: AppTextStyles.caption,
                              textAlign: TextAlign.center,
                            ),
                            const Text(
                              'admin@toko.com / admin123456',
                              style: AppTextStyles.caption,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Setelah masuk, 24 produk & riwayat transaksi langsung tampil.',
                              style: AppTextStyles.caption,
                              textAlign: TextAlign.center,
                            ),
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
      ),
    );
  }
}
