import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/checkout_info.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_button_styles.dart';
import '../theme/app_text_styles.dart';
import '../utils/format.dart';
import '../utils/metode_pembayaran.dart';
import '../utils/status_pesanan.dart';
import '../widgets/status_pesanan_timeline.dart';
import 'home_page.dart';
import 'report_page.dart';

class TransactionConfirmPage extends StatelessWidget {
  const TransactionConfirmPage({super.key});

  @override
  Widget build(BuildContext context) {
    final txn = context.watch<TransactionProvider>().lastTransaction;

    return Scaffold(
      appBar: AppBar(title: const Text('Konfirmasi Transaksi'), automaticallyImplyLeading: false),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Icon sukses
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: AppColors.successBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: AppColors.success, size: 48),
              ),
              const SizedBox(height: 20),
              const Text('Transaksi Berhasil!', style: AppTextStyles.h1),
              const SizedBox(height: 8),
              const Text(
                'Transaksi telah tersimpan dan stok buku diperbarui',
                style: AppTextStyles.bodySecondary,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              if (txn != null) ...[
                _infoCard(txn.id, formatTanggal(txn.tanggal)),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.timeline,
                              size: 17, color: AppColors.primary),
                          const SizedBox(width: 6),
                          const Text('Status Pesanan',
                              style: AppTextStyles.h3),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: latarStatusPesanan(txn.status),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              labelStatusPesanan(txn.status),
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: warnaStatusPesanan(txn.status)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      StatusPesananTimeline(
                        status: txn.status,
                        alasanPenolakan: txn.alasanPenolakan,
                      ),
                      const SizedBox(height: 10),
                      Text(deskripsiStatusPesanan(txn.status),
                          style: AppTextStyles.caption),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.payment_outlined,
                          size: 17, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Pembayaran: ${labelMetodePembayaran(txn.metodePembayaran)}',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (txn.pemesanan != null) ...[
                  _pemesananCard(txn.pemesanan!),
                  const SizedBox(height: 12),
                ],
                ...txn.items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${item.judul} x${item.qty}',
                          style: AppTextStyles.body,
                        ),
                      ),
                      Text(formatRupiah(item.subtotal), style: AppTextStyles.body),
                    ],
                  ),
                )),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: AppTextStyles.h2),
                    Text(formatRupiah(txn.total), style: AppTextStyles.h2.copyWith(color: AppColors.primary)),
                  ],
                ),
              ],
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: AppButtonStyles.outline,
                      icon: const Icon(Icons.receipt_long_outlined, size: 17),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ReportPage()),
                      ),
                      label: const Text('Lihat Transaksi'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: AppButtonStyles.primary,
                      icon: const Icon(Icons.shopping_bag_outlined, size: 17),
                      onPressed: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const HomePage()),
                          (route) => false,
                        );
                      },
                      label: const Text('Belanja Lagi'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pemesananCard(CheckoutInfo info) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.local_shipping_outlined,
                  size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Data Pengiriman', style: AppTextStyles.h3),
            ],
          ),
          const SizedBox(height: 10),
          _baris('Nama', info.nama),
          _baris('No. HP', info.telepon),
          _baris('Alamat', info.alamatLengkap),
          if (info.catatan.isNotEmpty) _baris('Catatan', info.catatan),
        ],
      ),
    );
  }

  Widget _baris(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(nilai,
                style: const TextStyle(fontSize: 13, color: AppColors.textMain)),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(String id, String tanggal) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('No. Transaksi', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              Text(id, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Tanggal', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              Text(tanggal, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}
