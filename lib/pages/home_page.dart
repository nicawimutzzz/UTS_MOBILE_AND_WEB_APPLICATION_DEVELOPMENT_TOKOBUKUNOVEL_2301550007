import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../models/transaction.dart';
import '../providers/auth_provider.dart';
import '../providers/book_provider.dart';
import '../services/layanan_firestore.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/akun_admin.dart';
import '../utils/format.dart';
import '../utils/ringkasan.dart';
import '../widgets/banner_mode_lokal.dart';
import '../widgets/book_card.dart';
import '../widgets/stream_data_view.dart';
import 'book_detail_page.dart';
import 'book_list_page.dart';
import 'transaction_page.dart';
import 'report_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  final _pages = <Widget>[
    const _BerandaContent(),
    const BookListPage(),
    const TransactionPage(),
    const ReportPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const BannerModeLokal(),
          Expanded(
            child: IndexedStack(index: _currentIndex, children: _pages),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.book_outlined), label: 'Buku'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Transaksi'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_outlined), label: 'Laporan'),
        ],
      ),
    );
  }
}

/// Minggu 10 — Beranda tidak lagi membaca List memori. Tiga sumber real-time:
///   `books`        -> Total Buku, Stok Menipis, Rekomendasi Novel
///   `transactions` -> Penjualan Hari Ini, Transaksi Hari Ini (milik uid ini)
///   `users/{uid}`  -> sapaan nama lengkap
/// Semua memakai `.snapshots()` lewat kontrak `LayananTokoBuku`.
class _BerandaContent extends StatelessWidget {
  const _BerandaContent();

  @override
  Widget build(BuildContext context) {
    final layanan = context.read<LayananTokoBuku>();
    final uid = context.watch<AuthProvider>().user?.id ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Toko Buku Novel'),
        actions: [
          // Minggu 9: signOut memicu authStateChanges() -> kembali ke Masuk.
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: StreamDataView<List<Book>>(
        stream: layanan.streamDaftarBuku(),
        isEmpty: (daftar) => daftar.isEmpty,
        judulKosong: 'Belum ada buku',
        subKosong: 'Collection books belum terisi. Muat ulang halaman setelah '
            'Cloud Firestore dibuat di Firebase Console.',
        ikonKosong: Icons.book_outlined,
        builder: (context, books) {
          return StreamBuilder<List<Transaction>>(
            stream: layanan.streamTransaksiSaya(uid),
            builder: (context, snapTxn) {
              final transactions = snapTxn.data ?? const <Transaction>[];
              return StreamBuilder<ProfilPengguna?>(
                stream: layanan.streamProfil(uid),
                builder: (context, snapProfil) {
                  return _buildKonten(
                    context,
                    books: books,
                    transactions: transactions,
                    transaksiError: snapTxn.hasError,
                    nama: snapProfil.data?.namaLengkap ?? '',
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildKonten(
    BuildContext context, {
    required List<Book> books,
    required List<Transaction> transactions,
    required bool transaksiError,
    required String nama,
  }) {
    final bookProvider = context.watch<BookProvider>();
    final authProvider = context.watch<AuthProvider>();
    final namaTampil =
        nama.isNotEmpty ? nama : (authProvider.user?.nama ?? 'Pengguna');

    final recentBooks = books.take(6).toList();
    final lowStockBooks = books.where((b) => b.isLowStock).toList();
    final todayTxns = transaksiHariIni(transactions, DateTime.now());
    final todayRevenue = todayTxns.fold<int>(0, (sum, t) => sum + t.total);

    return RefreshIndicator(
      // Stream .snapshots() sudah real-time; pull-to-refresh tetap disediakan
      // untuk memaksa pembacaan ulang bila koneksi baru pulih.
      onRefresh: () async =>
          Future<void>.delayed(const Duration(milliseconds: 300)),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Hero + akses cepat
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF43A047), AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -32,
                  top: -28,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.09),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  right: 38,
                  bottom: -46,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.07),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'TOKO BUKU ONLINE',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Buku baru, cerita baru!',
                        style: AppTextStyles.h2.copyWith(
                            color: Colors.white, fontSize: 22),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Selamat datang, $namaTampil!',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.9), fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: authProvider.user?.isAdmin ?? false
                              ? Colors.white
                              : Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Peran: ${authProvider.user?.labelPeran ?? 'Pelanggan'}',
                          style: TextStyle(
                              color: authProvider.user?.isAdmin ?? false
                                  ? AppColors.primary
                                  : Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primary,
                                minimumSize: const Size(0, 42),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                                elevation: 0,
                              ),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const BookListPage()),
                              ),
                              icon: const Icon(Icons.menu_book, size: 18),
                              label: const Text('Lihat Katalog'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white70),
                                minimumSize: const Size(0, 42),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const ReportPage()),
                              ),
                              icon: const Icon(Icons.analytics_outlined,
                                  size: 18),
                              label: const Text('Laporan'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Kontak resmi toko — email admin bisa disalin dengan sekali ketuk.
          Card(
            color: AppColors.primaryBg,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            child: ListTile(
              leading: const Icon(Icons.support_agent_outlined,
                  color: AppColors.primary),
              title: const Text('Butuh bantuan? Hubungi admin',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('$emailAdmin • $teleponAdmin'),
              onTap: () async {
                await Clipboard.setData(const ClipboardData(text: emailAdmin));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Email admin disalin')),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 12),

          if (transaksiError)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Ringkasan penjualan belum dapat dimuat dari Firestore.',
                style: TextStyle(fontSize: 12, color: AppColors.error),
              ),
            ),

          // Dashboard ringkasan
          Row(
            children: [
              _summaryCard(
                'Penjualan Hari Ini',
                formatRupiah(todayRevenue),
                Icons.payments_outlined,
                AppColors.successBg,
                AppColors.success,
              ),
              const SizedBox(width: 12),
              _summaryCard(
                'Transaksi Hari Ini',
                '${todayTxns.length}',
                Icons.receipt_outlined,
                AppColors.infoBg,
                AppColors.info,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _summaryCard(
                'Total Buku',
                '${books.length}',
                Icons.book_outlined,
                AppColors.primaryBg,
                AppColors.primary,
              ),
              const SizedBox(width: 12),
              _summaryCard(
                'Stok Menipis',
                '${lowStockBooks.length}',
                Icons.warning_amber_outlined,
                AppColors.warningBg,
                AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Pintasan kategori
          Text('Kategori', style: AppTextStyles.h2),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: bookProvider.categories.map((cat) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Chip(
                    avatar: Icon(_ikonKategori(cat),
                        size: 14, color: AppColors.primary),
                    label: Text(cat,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w500)),
                    backgroundColor: AppColors.primaryBg,
                    side: BorderSide.none,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),

          // Rekomendasi novel (dari stream `books`)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Produk Pilihan', style: AppTextStyles.h2),
                  Text('Judul terbaru di katalog toko',
                      style: AppTextStyles.caption),
                ],
              ),
              TextButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const BookListPage())),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          ...recentBooks.map((book) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BookCard(
                  book: book,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => BookDetailPage(book: book)),
                  ),
                ),
              )),
        ],
      ),
    );
  }

  IconData _ikonKategori(String kategori) {
    switch (kategori) {
      case 'Romansa':
        return Icons.favorite_border;
      case 'Mystery':
        return Icons.search_off;
      case 'Fantasi':
        return Icons.auto_stories_outlined;
      case 'Sejarah':
        return Icons.account_balance_outlined;
      case 'Anak':
        return Icons.child_care_outlined;
      default:
        return Icons.book_outlined;
    }
  }

  Widget _summaryCard(
      String label, String value, IconData icon, Color bg, Color fg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: fg.withOpacity(0.10),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: fg, size: 20),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold, color: fg)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(fontSize: 10, color: fg.withOpacity(0.8))),
          ],
        ),
      ),
    );
  }
}
