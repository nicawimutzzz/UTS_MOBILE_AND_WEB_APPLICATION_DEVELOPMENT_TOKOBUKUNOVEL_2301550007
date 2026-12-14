import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../models/transaction.dart';
import '../providers/auth_provider.dart';
import '../services/layanan_firestore.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/format.dart';
import '../utils/metrik_bisnis.dart';
import '../utils/ringkasan.dart';
import '../utils/status_pesanan.dart';
import '../widgets/stream_data_view.dart';
import 'book_form_page.dart';
import 'book_list_page.dart';
import 'report_page.dart';

/// Panel Admin — hanya dipakai akun admin@toko.com.
/// Berisi ringkasan toko, akses kelola katalog, dan ubah status pesanan.
class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final layanan = context.read<LayananTokoBuku>();
    final pengguna = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Admin'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: const Icon(Icons.admin_panel_settings,
                  size: 14, color: Colors.white),
              label: const Text('Admin',
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700)),
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              side: BorderSide.none,
            ),
          ),
          IconButton(
            tooltip: 'Laporan lengkap',
            icon: const Icon(Icons.analytics_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReportPage()),
            ),
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: StreamDataView<List<Book>>(
        stream: layanan.streamDaftarBuku(),
        isEmpty: (daftar) => daftar.isEmpty,
        judulKosong: 'Belum ada buku',
        subKosong: 'Tambahkan buku baru lewat tombol di bawah.',
        ikonKosong: Icons.menu_book_outlined,
        builder: (context, books) {
          return StreamBuilder<List<Transaction>>(
            stream: layanan.streamSemuaTransaksi(),
            builder: (context, snap) {
              final transaksi = snap.data ?? const <Transaction>[];
              final ringkasan = hitungRingkasan(transaksi);
              final metrik =
                  hitungMetrikBisnis(transaksi: transaksi, buku: books);
              final menipis = books.where((b) => b.isLowStock).toList();
              final terbaru = List<Transaction>.from(transaksi)
                ..sort((a, b) => b.tanggal.compareTo(a.tanggal));

              return RefreshIndicator(
                onRefresh: () async =>
                    Future<void>.delayed(const Duration(milliseconds: 300)),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0E4B32), Color(0xFF2E9E5B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Halo, ${pengguna?.nama ?? 'Admin'}',
                              style: AppTextStyles.h2
                                  .copyWith(color: Colors.white)),
                          const SizedBox(height: 4),
                          Text('Kelola katalog dan pesanan toko dari satu tempat.',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 13)),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero),
                              icon: const Icon(Icons.logout_rounded, size: 15),
                              label: const Text('Keluar',
                                  style: TextStyle(fontSize: 12)),
                              onPressed: () =>
                                  context.read<AuthProvider>().logout(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _stat('Total Buku', '${books.length}',
                            Icons.menu_book_outlined),
                        const SizedBox(width: 10),
                        _stat('Stok Menipis', '${menipis.length}',
                            Icons.warning_amber_outlined),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _stat('Pesanan', '${transaksi.length}',
                            Icons.receipt_long_outlined),
                        const SizedBox(width: 10),
                        _stat(
                            'Pendapatan',
                            formatRupiah(
                                ringkasan['totalPendapatan'] as int),
                            Icons.payments_outlined),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _stat('Perlu Keputusan', '${metrik.perluKeputusan}',
                            Icons.pending_actions_outlined),
                        const SizedBox(width: 10),
                        _stat(
                            'Tingkat Terima',
                            '${metrik.tingkatPersetujuan.round()}%',
                            Icons.check_circle_outline),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text('Utilisasi Katalog', style: AppTextStyles.h2),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                'Buku terjual: ${metrik.totalBukuTerjual} • Tersedia: ${metrik.bukuTersedia} • Menipis: ${metrik.bukuStokMenipis}',
                                style: AppTextStyles.caption),
                            const SizedBox(height: 8),
                            if (metrik.penjualanPerKategori.isEmpty)
                              const Text('Belum ada penjualan yang masuk.',
                                  style: AppTextStyles.bodySecondary)
                            else
                              ...metrik.penjualanPerKategori.take(4).map(
                                    (e) => Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(child: Text(e.key)),
                                          Text('${e.value} buku',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700)),
                                        ],
                                      ),
                                    ),
                                  ),
                            if (metrik.bukuTerlaris.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              const Divider(height: 1),
                              const SizedBox(height: 8),
                              const Text('Buku terlaris', style: AppTextStyles.h3),
                              ...metrik.bukuTerlaris.map(
                                (e) => Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(child: Text(e.key)),
                                      Text('${e.value}x',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Akses Cepat', style: AppTextStyles.h2),
                    const SizedBox(height: 10),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.7,
                      children: [
                        _akses(Icons.add_circle_outline, 'Tambah Buku',
                            AppColors.primaryBg, AppColors.primary, () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const BookFormPage()),
                          );
                        }),
                        _akses(Icons.library_books_outlined, 'Kelola Katalog',
                            AppColors.infoBg, AppColors.info, () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const BookListPage()),
                          );
                        }),
                        _akses(Icons.analytics_outlined, 'Laporan Lengkap',
                            AppColors.warningBg, AppColors.warning, () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ReportPage()),
                          );
                        }),
                        _akses(Icons.copy_all_outlined, 'Salin Ringkasan',
                            AppColors.successBg, AppColors.success, () async {
                          await Clipboard.setData(ClipboardData(
                            text: 'Ringkasan Toko Buku Novel\n'
                                'Buku: ${books.length}\n'
                                'Stok menipis: ${menipis.length}\n'
                                'Pesanan: ${transaksi.length}\n'
                                'Pendapatan: ${formatRupiah(ringkasan['totalPendapatan'] as int)}',
                          ));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Ringkasan disalin')),
                            );
                          }
                        }),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Pesanan Terbaru', style: AppTextStyles.h2),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ReportPage()),
                          ),
                          child: const Text('Lihat semua'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (terbaru.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Text('Belum ada pesanan masuk.',
                              style: AppTextStyles.bodySecondary),
                        ),
                      )
                    else
                      ...terbaru.take(5).map((txn) => Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(txn.id,
                                            style: AppTextStyles.h3
                                                .copyWith(fontSize: 13)),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${txn.pemesanan?.nama ?? 'Pelanggan'} • ${formatRupiah(txn.total)}',
                                          style: AppTextStyles.caption,
                                        ),
                                        const SizedBox(height: 6),
                                        _chipStatus(txn.status),
                                      ],
                                    ),
                                  ),
                                  if (statusBerikutnya(txn.status) != null)
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 36),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8)),
                                      ),
                                      onPressed: () =>
                                          _ubahStatus(context, layanan, txn),
                                      child: Text(
                                        labelStatusPesanan(
                                            statusBerikutnya(txn.status)!),
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          )),
                    const SizedBox(height: 24),
                    const Text('Stok Menipis', style: AppTextStyles.h2),
                    const SizedBox(height: 8),
                    if (menipis.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Text('Semua stok dalam kondisi aman.',
                              style: AppTextStyles.bodySecondary),
                        ),
                      )
                    else
                      ...menipis.map((buku) => ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: AppColors.warningBg,
                              child: Icon(Icons.inventory_2_outlined,
                                  color: AppColors.warning, size: 18),
                            ),
                            title: Text(buku.judul,
                                style: const TextStyle(fontSize: 13)),
                            subtitle: Text('Sisa ${buku.stok} eksemplar'),
                            trailing: TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        BookFormPage(book: buku)),
                              ),
                              child: const Text('Ubah stok'),
                            ),
                          )),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _chipStatus(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: latarStatusPesanan(status),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(labelStatusPesanan(status),
          style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: warnaStatusPesanan(status))),
    );
  }

  Widget _stat(String label, String nilai, IconData ikon) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(ikon, color: AppColors.primary, size: 18),
              const SizedBox(height: 8),
              Text(nilai,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(label, style: AppTextStyles.caption),
            ],
          ),
        ),
      ),
    );
  }

  Widget _akses(IconData ikon, String label, Color bg, Color fg,
      VoidCallback onTap) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(ikon, color: fg, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _ubahStatus(BuildContext context, LayananTokoBuku layanan,
      Transaction txn) async {
    final berikutnya = statusBerikutnya(txn.status);
    if (berikutnya == null) return;
    try {
      await layanan.ubahStatusTransaksi(txn.id, berikutnya);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                '${txn.id} → ${labelStatusPesanan(berikutnya)}')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Gagal mengubah status: $e'),
            backgroundColor: AppColors.error),
      );
    }
  }
}
