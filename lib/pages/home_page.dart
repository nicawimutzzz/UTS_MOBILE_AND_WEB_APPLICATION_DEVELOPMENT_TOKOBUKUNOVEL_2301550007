import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../models/transaction.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../providers/book_provider.dart';
import '../providers/transaction_provider.dart';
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
import 'book_form_page.dart';
import 'book_list_page.dart';
import 'transaction_page.dart';
import 'report_page.dart';

/// Callback dari Beranda ke induk: membuka Katalog dengan filter tertentu.
typedef BukaKatalog = void Function({
  String? kategori,
  String? cari,
  bool stokMenipis,
});

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  void _bukaKatalog({
    String? kategori,
    String? cari,
    bool stokMenipis = false,
  }) {
    final provider = context.read<BookProvider>();
    provider.resetFilter(notify: false);
    if (kategori != null) provider.setKategori(kategori);
    if (cari != null && cari.isNotEmpty) provider.setSearch(cari);
    if (stokMenipis) provider.setStokMenipis(true);
    setState(() => _currentIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const BannerModeLokal(),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: [
                _BerandaContent(
                  onNavigasi: (i) => setState(() => _currentIndex = i),
                  onBukaKatalog: _bukaKatalog,
                ),
                const BookListPage(),
                const TransactionPage(),
                const ReportPage(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.book_outlined), label: 'Buku'),
          BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined), label: 'Transaksi'),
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
  final ValueChanged<int> onNavigasi;
  final BukaKatalog onBukaKatalog;

  const _BerandaContent({
    required this.onNavigasi,
    required this.onBukaKatalog,
  });

  @override
  Widget build(BuildContext context) {
    final layanan = context.read<LayananTokoBuku>();
    final authProvider = context.watch<AuthProvider>();
    final pengguna = authProvider.user;
    final uid = pengguna?.id ?? '';
    final cartCount = context.watch<TransactionProvider>().cartCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Toko Buku Novel'),
        actions: [
          IconButton(
            tooltip: 'Cari buku',
            icon: const Icon(Icons.search),
            onPressed: () => onBukaKatalog(),
          ),
          IconButton(
            tooltip: 'Keranjang',
            onPressed: () => onNavigasi(2),
            icon: Badge(
              label: Text('$cartCount'),
              isLabelVisible: cartCount > 0,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Profil & bantuan',
            icon: const Icon(Icons.person_outline),
            onPressed: () => _tampilkanProfil(
              context,
              pengguna,
              onKeluar: () => authProvider.logout(),
            ),
          ),
          // Minggu 9: signOut memicu authStateChanges() -> kembali ke Masuk.
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => authProvider.logout(),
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

  void _tampilkanProfil(
    BuildContext context,
    User? pengguna, {
    required VoidCallback onKeluar,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Profil Akun'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryBg,
                  child: Icon(Icons.person, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pengguna?.nama ?? 'Pengguna',
                          style: AppTextStyles.h3),
                      Text(pengguna?.email ?? '-',
                          style: AppTextStyles.caption),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text('Peran: ${pengguna?.labelPeran ?? 'Pelanggan'}',
                style: AppTextStyles.body),
            const SizedBox(height: 6),
            Text('Kontak admin: $emailAdmin', style: AppTextStyles.caption),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.logout, size: 16),
            label: const Text('Keluar'),
            onPressed: () {
              Navigator.pop(ctx);
              onKeluar();
            },
          ),
        ],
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
    final txnProvider = context.watch<TransactionProvider>();
    final namaTampil =
        nama.isNotEmpty ? nama : (authProvider.user?.nama ?? 'Pengguna');
    final isAdmin = authProvider.user?.isAdmin ?? false;

    final recentBooks = books.take(6).toList();
    final lowStockBooks = books.where((b) => b.isLowStock).toList();
    final todayTxns = transaksiHariIni(transactions, DateTime.now());
    final todayRevenue = todayTxns.fold<int>(0, (sum, t) => sum + t.total);

    return RefreshIndicator(
      // Stream .snapshots() sudah real-time; pull-to-refresh tetap disediakan
      // untuk memaksa pembacaan ulang bila koneksi baru pulih.
      onRefresh: () async {
        await bookProvider.loadBooks();
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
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
                          color: isAdmin ? Colors.white : Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Peran: ${authProvider.user?.labelPeran ?? 'Pelanggan'}',
                          style: TextStyle(
                              color: isAdmin ? AppColors.primary : Colors.white,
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
                              onPressed: () => onBukaKatalog(),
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
                              onPressed: () => onNavigasi(3),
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

          // Pencarian cepat — menekan membuka katalog dengan field aktif.
          InkWell(
            onTap: () => onBukaKatalog(),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, color: AppColors.textSecondary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Cari judul atau penulis novel...',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.textSecondary)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('Cari',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Pintasan aksi: semuanya bisa ditekan.
          Row(
            children: [
              _aksiCepat(Icons.menu_book_outlined, 'Katalog',
                  AppColors.primaryBg, AppColors.primary,
                  () => onBukaKatalog()),
              const SizedBox(width: 8),
              _aksiCepat(Icons.shopping_cart_outlined, 'Keranjang',
                  AppColors.infoBg, AppColors.info, () => onNavigasi(2),
                  badge: txnProvider.cartCount),
              const SizedBox(width: 8),
              _aksiCepat(Icons.local_offer_outlined, 'Stok Menipis',
                  AppColors.warningBg, AppColors.warning,
                  () => onBukaKatalog(stokMenipis: true)),
              if (isAdmin) ...[
                const SizedBox(width: 8),
                _aksiCepat(Icons.add_circle_outline, 'Tambah Buku',
                    AppColors.successBg, AppColors.success, () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const BookFormPage()),
                  );
                }),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Kontak resmi toko — email & telepon bisa disalin dengan sekali ketuk.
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
              trailing: Tooltip(
                message: 'Salin nomor telepon',
                child: IconButton(
                  icon: const Icon(Icons.copy_all_outlined,
                      color: AppColors.primary),
                  onPressed: () async {
                    await Clipboard.setData(
                        const ClipboardData(text: teleponAdmin));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Nomor admin disalin')),
                      );
                    }
                  },
                ),
              ),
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

          // Dashboard ringkasan — kartu bisa ditekan untuk membuka detail.
          Row(
            children: [
              _summaryCard(
                'Penjualan Hari Ini',
                formatRupiah(todayRevenue),
                Icons.payments_outlined,
                AppColors.successBg,
                AppColors.success,
                () => onNavigasi(3),
              ),
              const SizedBox(width: 12),
              _summaryCard(
                'Transaksi Hari Ini',
                '${todayTxns.length}',
                Icons.receipt_outlined,
                AppColors.infoBg,
                AppColors.info,
                () => onNavigasi(3),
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
                () => onBukaKatalog(),
              ),
              const SizedBox(width: 12),
              _summaryCard(
                'Stok Menipis',
                '${lowStockBooks.length}',
                Icons.warning_amber_outlined,
                AppColors.warningBg,
                AppColors.warning,
                () => onBukaKatalog(stokMenipis: true),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Banner belanja: mengarahkan ke katalog.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.auto_stories,
                      color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Katalog lengkap, pesanan tercatat',
                          style: AppTextStyles.h3.copyWith(fontSize: 14)),
                      const SizedBox(height: 2),
                      const Text('Pilih novel favorit dan checkout dalam beberapa langkah.',
                          style: AppTextStyles.caption),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => onBukaKatalog(),
                  child: const Text('Belanja'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Pintasan kategori — chip benar-benar menyaring katalog.
          Text('Kategori', style: AppTextStyles.h2),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: bookProvider.categories.map((cat) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    avatar: Icon(_ikonKategori(cat),
                        size: 14, color: AppColors.primary),
                    label: Text(cat,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w500)),
                    backgroundColor: AppColors.primaryBg,
                    side: BorderSide.none,
                    onPressed: () => onBukaKatalog(kategori: cat),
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
                onPressed: () => onBukaKatalog(),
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
                  onAdd: (buku) => tambahKeKeranjangCepat(context, buku),
                ),
              )),

          if (lowStockBooks.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Segera Habis', style: AppTextStyles.h2),
                TextButton(
                  onPressed: () => onBukaKatalog(stokMenipis: true),
                  child: const Text('Lihat Semua'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...lowStockBooks.take(3).map((book) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: BookCard(
                    book: book,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => BookDetailPage(book: book)),
                    ),
                    onAdd: (buku) => tambahKeKeranjangCepat(context, buku),
                  ),
                )),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _aksiCepat(
    IconData icon,
    String label,
    Color bg,
    Color fg,
    VoidCallback onTap, {
    int badge = 0,
  }) {
    return Expanded(
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                badge > 0
                    ? Badge(
                        label: Text('$badge'),
                        child: Icon(icon, color: fg, size: 20),
                      )
                    : Icon(icon, color: fg, size: 20),
                const SizedBox(height: 6),
                Text(label,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: fg),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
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
    String label,
    String value,
    IconData icon,
    Color bg,
    Color fg,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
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
                Row(
                  children: [
                    Icon(icon, color: fg, size: 20),
                    const Spacer(),
                    Icon(Icons.arrow_forward_ios,
                        size: 11, color: fg.withOpacity(0.6)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(value,
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold, color: fg),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(label,
                    style: TextStyle(fontSize: 10, color: fg.withOpacity(0.8))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
