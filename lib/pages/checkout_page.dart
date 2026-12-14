import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checkout_info.dart';
import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_button_styles.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/format.dart';
import '../utils/metode_pembayaran.dart';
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
  String _metode = bayarTransfer;

  static const Color _warnaError = Color(0xFFC62828);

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

  /// Daftar masalah yang masih menghalangi checkout.
  List<String> get _daftarMasalah => [
        validateNamaPenerima(_nama.text),
        validateTelepon(_telepon.text),
        validateAlamat(_alamat.text),
        validateKota(_kota.text),
        validateKodePos(_kodePos.text),
      ].whereType<String>().toList();

  InputDecoration _dekorasi(
    String label,
    IconData ikon, {
    String? petunjuk,
    bool alignHint = false,
  }) {
    final dasar = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return InputDecoration(
      // Bintang merah + syarat merah terlihat walau field masih kosong,
      // jadi pengguna langsung tahu batasannya sebelum menekan tombol.
      label: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
          children: [
            TextSpan(text: label),
            const TextSpan(
              text: ' *',
              style: TextStyle(
                  color: _warnaError, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      helperText: petunjuk,
      helperStyle: const TextStyle(
          fontSize: 11, color: _warnaError, fontWeight: FontWeight.w600),
      prefixIcon: Icon(ikon, color: AppColors.primary),
      alignLabelWithHint: alignHint,
      errorStyle: const TextStyle(
          fontSize: 11, color: _warnaError, fontWeight: FontWeight.w600),
      border: dasar,
      enabledBorder: dasar,
      focusedBorder: dasar.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: dasar.copyWith(
        borderSide: const BorderSide(color: _warnaError),
      ),
      focusedErrorBorder: dasar.copyWith(
        borderSide: const BorderSide(color: _warnaError, width: 1.6),
      ),
    );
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
    final berhasil = await provider.checkout(
      user,
      pemesanan: info,
      metodePembayaran: _metode,
    );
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
          /// Error merah langsung terlihat saat halaman dibuka, tanpa perlu
          /// menyentuh field atau menekan tombol "Buat Pesanan".
          autovalidateMode: AutovalidateMode.always,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ringkasan(provider),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.infoBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 16, color: AppColors.info),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Setelah checkout, status pesanan dimulai dari '
                        '"Menunggu" dan diperbarui oleh admin.',
                        style: TextStyle(fontSize: 12, color: AppColors.info),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('Data Penerima', style: AppTextStyles.h2),
              const SizedBox(height: 4),
              const Text(
                'Field bertanda * wajib diisi. Batasan merah terlihat sebelum tombol ditekan (v3).',
                style: TextStyle(fontSize: 11, color: _warnaError),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nama,
                onChanged: (_) => setState(() {}),
                decoration: _dekorasi(
                  'Nama lengkap penerima',
                  Icons.person_outline,
                  petunjuk: 'Minimal 3 karakter',
                ),
                validator: validateNamaPenerima,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telepon,
                keyboardType: TextInputType.phone,
                onChanged: (_) => setState(() {}),
                decoration: _dekorasi(
                  'No. HP / WhatsApp',
                  Icons.phone_outlined,
                  petunjuk: 'Minimal 9 angka • boleh diawali +62',
                ),
                validator: validateTelepon,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _alamat,
                maxLines: 3,
                onChanged: (_) => setState(() {}),
                decoration: _dekorasi(
                  'Alamat lengkap',
                  Icons.home_outlined,
                  petunjuk: 'Minimal 10 karakter, termasuk nomor rumah',
                  alignHint: true,
                ),
                validator: validateAlamat,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _kota,
                      onChanged: (_) => setState(() {}),
                      decoration: _dekorasi(
                        'Kota',
                        Icons.location_city_outlined,
                      ),
                      validator: validateKota,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _kodePos,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: _dekorasi(
                        'Kode pos',
                        Icons.markunread_mailbox_outlined,
                        petunjuk: 'Harus 5 angka',
                      ),
                      validator: validateKodePos,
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
              const Text('Metode Pembayaran', style: AppTextStyles.h2),
              const SizedBox(height: 4),
              const Text('Pilih satu metode untuk pesanan ini',
                  style: AppTextStyles.caption),
              const SizedBox(height: 12),
              ...daftarMetodePembayaran.map((metode) {
                final aktif = metode.id == _metode;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => setState(() => _metode = metode.id),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: aktif ? AppColors.primaryBg : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: aktif ? AppColors.primary : AppColors.border,
                          width: aktif ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(metode.ikon,
                              color: aktif
                                  ? AppColors.primary
                                  : AppColors.textSecondary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(metode.nama,
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: aktif
                                            ? AppColors.primaryDark
                                            : AppColors.textMain)),
                                Text(metode.keterangan,
                                    style: AppTextStyles.caption),
                              ],
                            ),
                          ),
                          RadioGroup<String>(
                            groupValue: _metode,
                            onChanged: (v) {
                              if (v != null) setState(() => _metode = v);
                            },
                            child: Radio<String>(
                              value: metode.id,
                              activeColor: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              _ringkasanValidasi(),
              const SizedBox(height: 12),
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

  /// Panel merah ringkas yang langsung muncul saat halaman checkout dibuka
  /// selama masih ada data yang belum memenuhi syarat.
  Widget _ringkasanValidasi() {
    final masalah = _daftarMasalah;
    if (masalah.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _warnaError.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.error_outline, size: 16, color: _warnaError),
              SizedBox(width: 8),
              Text(
                'Lengkapi data ini sebelum checkout',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _warnaError),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...masalah.map(
            (pesan) => Padding(
              padding: const EdgeInsets.only(left: 24, bottom: 2),
              child: Text(
                '• $pesan',
                style: const TextStyle(fontSize: 11, color: _warnaError),
              ),
            ),
          ),
        ],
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
          const Text('Ringkasan Pesanan', style: AppTextStyles.h3),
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
              const Text('Total', style: AppTextStyles.h3),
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
