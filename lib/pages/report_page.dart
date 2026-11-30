import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../providers/auth_provider.dart';
import '../services/layanan_firestore.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/format.dart';
import '../utils/ringkasan.dart';
import '../widgets/stream_data_view.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _periodeCepat;

  void _pilihPreset(String preset) {
    final hariIni = DateTime(DateTime.now().year, DateTime.now().month,
        DateTime.now().day);
    setState(() {
      _periodeCepat = preset;
      switch (preset) {
        case 'Hari Ini':
          _fromDate = hariIni;
          _toDate = hariIni;
          break;
        case '7 Hari':
          _fromDate = hariIni.subtract(const Duration(days: 6));
          _toDate = hariIni;
          break;
        case '30 Hari':
          _fromDate = hariIni.subtract(const Duration(days: 29));
          _toDate = hariIni;
          break;
        default:
          _fromDate = null;
          _toDate = null;
      }
    });
  }

  Future<void> _pickDate(BuildContext context, bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _periodeCepat = null;
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final layanan = context.read<LayananTokoBuku>();
    final pengguna = context.watch<AuthProvider>().user;
    final uid = pengguna?.id ?? '';
    final isAdmin = pengguna?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Penjualan'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(isAdmin ? Icons.admin_panel_settings : Icons.person,
                  size: 14, color: Colors.white),
              label: Text(isAdmin ? 'Admin • Semua Toko' : 'Pelanggan • Saya',
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600)),
              backgroundColor: Colors.white.withOpacity(0.18),
              side: BorderSide.none,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Preset periode: satu ketukan untuk filter yang paling sering dipakai.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Wrap(
              spacing: 8,
              children: ['Hari Ini', '7 Hari', '30 Hari', 'Semua'].map((preset) {
                return ActionChip(
                  label: Text(preset,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _periodeCepat == preset
                              ? Colors.white
                              : AppColors.textMain)),
                  backgroundColor: _periodeCepat == preset
                      ? AppColors.primary
                      : AppColors.primaryBg,
                  side: BorderSide.none,
                  onPressed: () => _pilihPreset(preset),
                );
              }).toList(),
            ),
          ),
          // Filter periode (diterapkan di sisi Dart, bukan query Firestore)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(context, true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.white,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 18, color: AppColors.textSecondary),
                          const SizedBox(width: 8),
                          Text(
                            _fromDate != null
                                ? formatTanggal(_fromDate!)
                                : 'Dari tanggal',
                            style: AppTextStyles.bodySecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(context, false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.white,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 18, color: AppColors.textSecondary),
                          const SizedBox(width: 8),
                          Text(
                            _toDate != null
                                ? formatTanggal(_toDate!)
                                : 'Sampai tanggal',
                            style: AppTextStyles.bodySecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (_fromDate != null || _toDate != null)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() {
                      _fromDate = null;
                      _toDate = null;
                    }),
                  ),
              ],
            ),
          ),

          // Minggu 10: laporan mengikuti stream `transactions` yang difilter
          // `id_pengguna == uid` (isolasi antar akun). Akun admin melihat
          // seluruh transaksi toko.
          Expanded(
            child: StreamDataView<List<Transaction>>(
              stream: isAdmin
                  ? layanan.streamSemuaTransaksi()
                  : layanan.streamTransaksiSaya(uid),
              isEmpty: (sumber) =>
                  filterTanggal(sumber, from: _fromDate, to: _toDate).isEmpty,
              judulKosong: 'Belum ada transaksi',
              subKosong: 'Transaksi yang dicatat akan muncul di sini '
                  'secara otomatis tanpa memuat ulang halaman',
              ikonKosong: Icons.receipt_long_outlined,
              builder: (context, sumber) {
                final transactions =
                    filterTanggal(sumber, from: _fromDate, to: _toDate);
                final ringkasan = hitungRingkasan(transactions);
                return _buildIsi(
                  transactions,
                  pendapatan: ringkasan['totalPendapatan'] as int,
                  jumlah: ringkasan['jumlahTransaksi'] as int,
                  bukuTerjual: ringkasan['totalBukuTerjual'] as int,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIsi(
    List<Transaction> transactions, {
    required int pendapatan,
    required int jumlah,
    required int bukuTerjual,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _summaryCard('Pendapatan', formatRupiah(pendapatan),
                  Icons.payments, AppColors.successBg, AppColors.success),
              const SizedBox(width: 12),
              _summaryCard('Transaksi', '$jumlah', Icons.receipt,
                  AppColors.infoBg, AppColors.info),
              const SizedBox(width: 12),
              _summaryCard('Buku Terjual', '$bukuTerjual', Icons.book,
                  AppColors.primaryBg, AppColors.primary),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () async {
                final ringkasan = hitungRingkasan(transactions);
                await Clipboard.setData(ClipboardData(
                  text: 'Laporan Penjualan Toko Buku Novel\n'
                      'Periode: ${_fromDate == null ? 'Semua' : formatTanggal(_fromDate!)}'
                      ' s/d ${_toDate == null ? 'Sekarang' : formatTanggal(_toDate!)}\n'
                      'Pendapatan: ${formatRupiah(ringkasan['totalPendapatan'] as int)}\n'
                      'Transaksi: ${ringkasan['jumlahTransaksi']}\n'
                      'Buku terjual: ${ringkasan['totalBukuTerjual']}',
                ));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ringkasan laporan disalin')),
                  );
                }
              },
              icon: const Icon(Icons.copy_all_outlined, size: 15),
              label: const Text('Salin ringkasan',
                  style: TextStyle(fontSize: 12)),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: transactions.length,
            itemBuilder: (context, index) {
              final txn = transactions[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primaryBg,
                    child: const Icon(Icons.receipt,
                        color: AppColors.primary, size: 20),
                  ),
                  title: Text(txn.id,
                      style: AppTextStyles.h3.copyWith(fontSize: 14)),
                  subtitle: Text(
                      '${formatTanggal(txn.tanggal)} • ${txn.pemesanan?.nama ?? '${txn.items.length} item'}'),
                  onTap: () => _tampilkanDetail(context, txn),
                  trailing: Text(formatRupiah(txn.total),
                      style: AppTextStyles.price.copyWith(fontSize: 14)),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _tampilkanDetail(BuildContext context, Transaction txn) {
    final info = txn.pemesanan;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Detail ${txn.id}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tanggal: ${formatTanggal(txn.tanggal)}',
                  style: AppTextStyles.bodySecondary),
              const SizedBox(height: 12),
              Text('Penerima', style: AppTextStyles.h3),
              Text(info == null ? 'Data tidak tersedia' : info.nama),
              if (info != null) ...[
                Text('HP: ${info.telepon}'),
                Text('Alamat: ${info.alamatLengkap}'),
                if (info.catatan.isNotEmpty) Text('Catatan: ${info.catatan}'),
              ],
              const SizedBox(height: 12),
              Text('Pesanan', style: AppTextStyles.h3),
              ...txn.items.map((item) => Text(
                  '${item.judul} x${item.qty} — ${formatRupiah(item.subtotal)}')),
              const SizedBox(height: 8),
              Text('Total: ${formatRupiah(txn.total)}',
                  style: AppTextStyles.h3
                      .copyWith(color: AppColors.primary)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(
      String label, String value, IconData icon, Color bg, Color fg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, color: fg, size: 20),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.bold, color: fg),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(fontSize: 10, color: fg.withOpacity(0.8)),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
