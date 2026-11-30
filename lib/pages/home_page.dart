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
import 'admin_page.dart';
import 'book_detail_page.dart';
import 'book_form_page.dart';
import 'book_list_page.dart';
import 'transaction_page.dart';
import 'report_page.dart';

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
    final isAdmin = context.watch<AuthProvider>().user?.isAdmin ?? false;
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
                isAdmin
                    ? const AdminPage()
                    : const ReportPage(untukPelanggan: true),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          items: [
            const BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded), label: 'Beranda'),
            BottomNavigationBarItem(
                icon: Icon(Icons.menu_book_rounded), label: 'Buku'),
            BottomNavigationBarItem(
                icon: Icon(Icons.shopping_bag_outlined), label: 'Keranjang'),
            BottomNavigationBarItem(
                icon: Icon(isAdmin
                    ? Icons.admin_panel_settings_outlined
                    : Icons.insights_outlined),
                label: isAdmin ? 'Kelola' : 'Pesanan'),
          ],
        ),
      ),
    );
  }
}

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
            icon: const Icon(Icons.search_rounded),
            onPressed: () => onBukaKatalog(),
          ),
          IconButton(
            tooltip: 'Keranjang',
            onPressed: () => onNavigasi(2),
            icon: Badge(
              label: Text('$cartCount'),
              isLabelVisible: cartCount > 0,
              child: const Icon(Icons.shopping_bag_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Profil & bantuan',
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: () => _tampilkanProfil(
              context,
              pengguna,
              onKeluar: () => authProvider.logout(),
            ),
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Profil Akun'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryBg,
                  child: const Icon(Icons.person, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pengguna?.nama ?? 'Pengguna',
                          style: AppTextStyles.h3),
                      Text(pengguna?.email ?? '-', style: AppTextStyles.caption),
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

    final recentBooks = books.take(8).toList();
    final lowStockBooks = books.where((b) => b.isLowStock).toList();
    final todayTxns = transaksiHariIni(transactions, DateTime.now());
    final todayRevenue = todayTxns.fold<int>(0, (sum, t) => sum + t.total);

    return RefreshIndicator(
      onRefresh: () async {
        await bookProvider.loadBooks();
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // === HERO BARU ===
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0E4B32),
                  Color(0xFF1B7A47),
                  Color(0xFF2E9E5B)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.28),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -50,
                  top: -60,
                  child: Container(
                    width: 180,
                    height: 180,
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
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          '✦ KATALOG NOVEL TERKURASI',
                          style: TextStyle(
                              color: Color(0xFF4E342E),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cerita baru\nmenantimu.',
                                  style: AppTextStyles.h1.copyWith(
                                      color: Colors.white,
                                      fontSize: 25,
                                      height: 1.15),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Halo, $namaTampil 👋',
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(0.88),
                                      fontSize: 13),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isAdmin
                                        ? Colors.white
                                        : Colors.white.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Peran: ${authProvider.user?.labelPeran ?? 'Pelanggan'}',
                                    style: TextStyle(
                                        color: isAdmin
                                            ? AppColors.primary
                                            : Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 110,
                            height: 130,
                            child: CustomPaint(painter: _BookStackPainter()),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primaryDark,
                                minimumSize: const Size(0, 46),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () => onBukaKatalog(),
                              icon: const Icon(Icons.explore_outlined,
                                  size: 18),
                              label: const Text('Jelajahi Buku'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(
                                    color: Colors.white70, width: 1.2),
                                minimumSize: const Size(0, 46),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () => onNavigasi(2),
                              icon: const Icon(Icons.shopping_bag_outlined,
                                  size: 18),
                              label: Text(
                                'Keranjang${txnProvider.cartCount > 0 ? ' (${txnProvider.cartCount})' : ''}',
                              ),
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
          const SizedBox(height: 14),

          // Pencarian cepat
          InkWell(
            onTap: () => onBukaKatalog(),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: AppColors.primary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Cari judul atau penulis novel...',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.textSecondary)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('Cari',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // === KATEGORI DALAM UBIN WARNA-WARNI ===
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Jelajahi Kategori', style: AppTextStyles.h2),
              TextButton(
                onPressed: () => onBukaKatalog(),
                child: const Text('Semua buku'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.25,
            ),
            itemCount: bookProvider.categories.length,
            itemBuilder: (context, index) {
              final cat = bookProvider.categories[index];
              final warna = AppColors.categoryColors[
                  index % AppColors.categoryColors.length];
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onBukaKatalog(kategori: cat),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          warna.withOpacity(0.16),
                          warna.withOpacity(0.32),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: warna.withOpacity(0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(_ikonKategori(cat), color: warna, size: 22),
                        Text(cat,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: warna),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          if (transaksiError && isAdmin)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Ringkasan penjualan belum dapat dimuat dari Firestore.',
                style: TextStyle(fontSize: 12, color: AppColors.error),
              ),
            ),

          if (isAdmin) ...[
            // Ringkasan penjualan khusus admin.
            Row(
              children: [
                _summaryCard(
                    'Penjualan Hari Ini',
                    formatRupiah(todayRevenue),
                    Icons.payments_rounded,
                    AppColors.successBg,
                    AppColors.success,
                    () => onNavigasi(3)),
                const SizedBox(width: 10),
                _summaryCard('Transaksi', '${todayTxns.length}',
                    Icons.receipt_long_rounded, AppColors.infoBg,
                    AppColors.info, () => onNavigasi(3)),
                const SizedBox(width: 10),
                _summaryCard('Total Buku', '${books.length}',
                    Icons.menu_book_rounded, AppColors.primaryBg,
                    AppColors.primary, () => onBukaKatalog()),
              ],
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => onBukaKatalog(stokMenipis: true),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: AppColors.warning.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.local_fire_department,
                        color: AppColors.warning, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${lowStockBooks.length} novel stoknya menipis — segera cek',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF8A5A00)),
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios,
                        size: 13, color: AppColors.warning),
                  ],
                ),
              ),
            ),
          ] else ...[
            // Beranda pelanggan: fokus ke belanja, bukan statistik toko.
            Row(
              children: [
                _summaryCard('Keranjang', '${txnProvider.cartCount}',
                    Icons.shopping_bag_outlined, AppColors.infoBg,
                    AppColors.info, () => onNavigasi(2)),
                const SizedBox(width: 10),
                _summaryCard('Pesanan Saya', '${transactions.length}',
                    Icons.receipt_long_rounded, AppColors.successBg,
                    AppColors.success, () => onNavigasi(3)),
                const SizedBox(width: 10),
                _summaryCard(
                    'Novel Tersedia',
                    '${books.where((b) => b.isAvailable).length}',
                    Icons.menu_book_rounded,
                    AppColors.primaryBg,
                    AppColors.primary,
                    () => onBukaKatalog()),
              ],
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => onBukaKatalog(),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.mint.withOpacity(0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.auto_stories,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Temukan novel favoritmu berikutnya',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark),
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios,
                        size: 13, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),

          // === PRODUK PILIHAN: KARUSEL ===
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pilihan Pembaca', style: AppTextStyles.h2),
                  Text('Cerita yang sedang ramai dibaca',
                      style: AppTextStyles.caption),
                ],
              ),
              TextButton(
                onPressed: () => onBukaKatalog(),
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 208,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recentBooks.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final book = recentBooks[index];
                return _ProdukUnggulan(
                  book: book,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => BookDetailPage(book: book)),
                  ),
                  onAdd: () => tambahKeKeranjangCepat(context, book),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // Kenapa belanja di sini
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Belanja lebih mudah', style: AppTextStyles.h3),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _fitur(Icons.inventory_2_outlined, 'Stok jelas',
                        AppColors.primaryBg, AppColors.primary),
                    _fitur(Icons.local_shipping_outlined, 'Data penerima',
                        AppColors.infoBg, AppColors.info),
                    _fitur(Icons.analytics_outlined, 'Laporan real-time',
                        AppColors.warningBg, AppColors.warning),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Bantuan / kontak admin
          Card(
            color: AppColors.primaryBg,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18)),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.support_agent_rounded,
                    color: AppColors.primary),
              ),
              title: const Text('Butuh bantuan? Hubungi admin',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('$emailAdmin • $teleponAdmin'),
              onTap: () async {
                await Clipboard.setData(const ClipboardData(text: emailAdmin));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Email admin disalin')),
                  );
                }
              },
              trailing: IconButton(
                tooltip: 'Salin nomor telepon',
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

          if (isAdmin) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Tambah Buku Baru (Admin)'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BookFormPage()),
                ),
              ),
            ),
          ],

          if (isAdmin && lowStockBooks.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Segera Habis', style: AppTextStyles.h2),
                TextButton(
                  onPressed: () => onBukaKatalog(stokMenipis: true),
                  child: const Text('Lihat semua'),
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
        ],
      ),
    );
  }

  Widget _fitur(IconData icon, String label, Color bg, Color fg) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: fg, size: 22),
          ),
          const SizedBox(height: 8),
          Text(label,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: fg),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  IconData _ikonKategori(String kategori) {
    switch (kategori) {
      case 'Romansa':
        return Icons.favorite_border_rounded;
      case 'Mystery':
        return Icons.travel_explore_rounded;
      case 'Fantasi':
        return Icons.auto_stories_rounded;
      case 'Sejarah':
        return Icons.account_balance_rounded;
      case 'Anak':
        return Icons.child_care_rounded;
      default:
        return Icons.menu_book_rounded;
    }
  }

  Widget _summaryCard(String label, String value, IconData icon, Color bg,
      Color fg, VoidCallback onTap) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: fg, size: 19),
                const SizedBox(height: 8),
                Text(value,
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800, color: fg),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(label,
                    style: TextStyle(fontSize: 9, color: fg.withOpacity(0.8)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ilustrasi tumpukan buku tanpa aset gambar — ringan untuk web.
class _BookStackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final books = [
      (Colors.orange.shade300, -0.20, 0.0),
      (AppColors.mint, 0.16, 18.0),
      (const Color(0xFF80CBC4), -0.08, 36.0),
    ];
    for (final entry in books) {
      final warna = entry.$1;
      final sudut = entry.$2;
      final bawah = entry.$3;
      canvas.save();
      canvas.translate(size.width / 2, size.height - 26 - bawah);
      canvas.rotate(sudut);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(-42, -56, 84, 56),
        const Radius.circular(7),
      );
      canvas.drawRRect(
        rect.shift(const Offset(0, 5)),
        Paint()..color = Colors.black.withOpacity(0.10),
      );
      canvas.drawRRect(rect, Paint()..color = warna);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(-35, -49, 8, 42), const Radius.circular(3)),
        Paint()..color = Colors.white.withOpacity(0.45),
      );
      for (var i = 0; i < 3; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(-20, -42 + i * 11, 42 - i * 6, 3),
              const Radius.circular(2)),
          Paint()..color = Colors.white.withOpacity(0.75),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ProdukUnggulan extends StatelessWidget {
  final Book book;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  const _ProdukUnggulan({
    required this.book,
    required this.onTap,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final warna = BookCard.warnaKategori(book.kategori);
    return SizedBox(
      width: 250,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [warna, Color.lerp(warna, Colors.black, 0.3)!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      book.judul.isEmpty ? 'B' : book.judul[0].toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(book.judul,
                          style: AppTextStyles.h3.copyWith(fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Text(book.penulis,
                          style: AppTextStyles.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const Spacer(),
                      Text(formatRupiah(book.harga),
                          style: AppTextStyles.price.copyWith(fontSize: 14)),
                      const SizedBox(height: 6),
                      if (book.isAvailable)
                        SizedBox(
                          height: 30,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: Size.zero,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            icon: const Icon(Icons.add, size: 14),
                            label: const Text('Keranjang',
                                style: TextStyle(fontSize: 11)),
                            onPressed: onAdd,
                          ),
                        )
                      else
                        const Text('Stok habis',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.error)),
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
