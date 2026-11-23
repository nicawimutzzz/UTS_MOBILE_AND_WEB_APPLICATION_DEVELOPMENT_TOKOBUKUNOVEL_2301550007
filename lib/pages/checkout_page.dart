import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checkout_info.dart';
import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_button_styles.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/format.dart';
import '../utils/validators.dart';
import 'transaction_confirm_page.dart';

/// Halaman Checkout: mengumpulkan nama penerima, alamat, telepon, dll.
/// sebelum transaksi disimpan. Data ikut tersimpan di dokumen transaksi
/// dan ditampilkan ulang di halaman Konfirmasi & Laporan.
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  final _telepon = TextEditingController();
  final _alamat = TextEditingController();
  final _kota = TextEditingController();
  final _kodePos = TextEditingController();
  final _catatan = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nama = TextEditingController(text: user?.nama ?? '');
  }

  @override
  void dispose() {
    _nama.dispose();
    _telepon.dispose();
    _alamat.dispose();
    _kota.dispose();
    _kodePos.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _proses() async {
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final info = CheckoutInfo(
      nama: _nama.text.trim(),
      telepon: _telepon.text.trim(),
      alamat: _alamat.text.trim(),
      kota: _kota.text.trim(),
      kodePos: _kodePos.text.trim(),
      catatan: _catatan.text.trim(),
    );

    final provider = context.read<TransactionProvider>();
    final berhasil = await provider.checkout(user, pemesanan: info);
    if (!mounted) return;

    if (berhasil) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const TransactionConfirmPage()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage.isNotEmpty
              ? provider.errorMessage
              : 'Pesanan gagal dibuat. Coba lagi.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout / Pengiriman')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ringkasan(provider),
              const SizedBox(height: 20),
              Text('Data Penerima', style: AppTextStyles.h2),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nama,
                decoration: const InputDecoration(
                  labelText: 'Nama lengkap penerima',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => validateRequired(v, 'Nama penerima'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telepon,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'No. HP / WhatsApp',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (v) {
                  final pesan = validateRequired(v, 'No. HP');
                  if (pesan != null) return pesan;
                  final digits = v!.replaceAll(RegExp(r'[^0-9]'), '');
                  if (digits.length < 9) return 'No. HP minimal 9 angka';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _alamat,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alamat lengkap',
                  prefixIcon: Icon(Icons.home_outlined),
                  alignLabelWithHint: true,
                ),
                validator: (v) => validateRequired(v, 'Alamat'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _kota,
                      decoration: const InputDecoration(
                        labelText: 'Kota',
                        prefixIcon: Icon(Icons.location_city_outlined),
                      ),
                      validator: (v) => validateRequired(v, 'Kota'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _kodePos,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Kode pos',
                        prefixIcon: Icon(Icons.markunread_mailbox_outlined),
                      ),
                      validator: (v) {
                        final pesan = validateRequired(v, 'Kode pos');
                        if (pesan != null) return pesan;
                        if (!RegExp(r'^\d{5}$').hasMatch(v!.trim())) {
                          return 'Kode pos harus 5 angka';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _catatan,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  prefixIcon: Icon(Icons.note_outlined),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              provider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      style: AppButtonStyles.primary,
                      onPressed: _proses,
                      child: const Text('Buat Pesanan'),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ringkasan(TransactionProvider provider) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ringkasan Pesanan', style: AppTextStyles.h3),
          const SizedBox(height: 8),
          ...provider.cart.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text('${item.judul} x${item.qty}')),
                  Text(formatRupiah(item.subtotal)),
                ],
              ),
            ),
          ),
          const Divider(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: AppTextStyles.h3),
              Text(formatRupiah(provider.cartTotal),
                  style: AppTextStyles.price
                      .copyWith(fontSize: 16, color: AppColors.primary)),
            ],
          ),
        ],
      ),
    );
  }
}
