import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../providers/auth_provider.dart';
import '../providers/book_provider.dart';
import '../services/layanan_firestore.dart';
import '../theme/app_colors.dart';
import '../widgets/book_card.dart';
import '../widgets/stream_data_view.dart';
import 'book_detail_page.dart';
import 'book_form_page.dart';

class BookListPage extends StatefulWidget {
  const BookListPage({super.key});

  @override
  State<BookListPage> createState() => _BookListPageState();
}

class _BookListPageState extends State<BookListPage> {
  late final TextEditingController _searchController;
  String _urutan = 'default';

  @override
  void initState() {
    super.initState();
    final provider = context.read<BookProvider>();
    _searchController =
        TextEditingController(text: provider.searchQuery);
    // Beranda bisa mengirim kata kunci/kategori lewat provider. Jaga agar
    // field pencarian ikut berubah meski halaman ini sudah dibuat sebelumnya
    // di dalam IndexedStack.
    provider.addListener(_sinkronkanCari);
  }

  void _sinkronkanCari() {
    final nilai = context.read<BookProvider>().searchQuery;
    if (_searchController.text != nilai) {
      _searchController.text = nilai;
    }
  }

  @override
  void dispose() {
    context.read<BookProvider>().removeListener(_sinkronkanCari);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookProvider>();
    final layanan = context.read<LayananTokoBuku>();
    final isAdmin = context.watch<AuthProvider>().user?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Buku'),
        actions: [
          if (isAdmin)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.admin_panel_settings,
                  color: Colors.white, size: 22),
            ),
        ],
      ),
      // Hak kelola katalog (Tambah / Ubah / Hapus) hanya untuk Admin.
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              tooltip: 'Tambah Buku (Admin)',
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const BookFormPage())),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari judul atau penulis...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          provider.setSearch('');
                          setState(() {});
                        },
                      )
                    : null,
              ),
              onChanged: (v) {
                provider.setSearch(v);
                setState(() {});
              },
            ),
          ),
          // Filter kategori (chips) + tombol urutkan
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: provider.categories.map((cat) {
                        final isSelected = provider.selectedKategori == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(cat),
                            selected: isSelected,
                            onSelected: (_) => provider.setKategori(cat),
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color:
                                  isSelected ? Colors.white : AppColors.textMain,
                              fontSize: 12,
                            ),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.border),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Urutkan produk',
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.sort, color: AppColors.primary),
                    onSelected: (nilai) => setState(() => _urutan = nilai),
                    itemBuilder: (ctx) => const [
                      PopupMenuItem(
                          value: 'default', child: Text('Urutan bawaan')),
                      PopupMenuItem(
                          value: 'harga_asc', child: Text('Harga terendah')),
                      PopupMenuItem(
                          value: 'harga_desc', child: Text('Harga tertinggi')),
                      PopupMenuItem(value: 'judul', child: Text('Judul A–Z')),
                      PopupMenuItem(value: 'stok', child: Text('Stok terbanyak')),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                FilterChip(
                  avatar: const Icon(Icons.warning_amber_outlined, size: 15),
                  label: const Text('Stok menipis'),
                  selected: provider.hanyaStokMenipis,
                  onSelected: (aktif) =>
                      provider.setStokMenipis(aktif),
                  selectedColor: AppColors.warningBg,
                  checkmarkColor: AppColors.warning,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    color: provider.hanyaStokMenipis
                        ? AppColors.warning
                        : AppColors.textMain,
                  ),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppColors.border),
                ),
                const Spacer(),
                if (provider.searchQuery.isNotEmpty ||
                    provider.selectedKategori != 'Semua' ||
                    provider.hanyaStokMenipis ||
                    _urutan != 'default')
                  TextButton.icon(
                    onPressed: () {
                      provider.resetFilter();
                      setState(() => _urutan = 'default');
                    },
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                    label: const Text('Hapus filter'),
                  ),
              ],
            ),
          ),

          // Minggu 10: daftar buku REAL-TIME dari collection `books`.
          // Pencarian & filter kategori dilakukan di sisi Dart, TIDAK
          // digabungkan ke query Firestore (mencegah composite index).
          Expanded(
            child: StreamDataView<List<Book>>(
              stream: layanan.streamDaftarBuku(),
              isEmpty: (daftar) => _terapkanFilter(daftar, provider).isEmpty,
              judulKosong: 'Buku tidak ditemukan',
              subKosong: 'Coba kata kunci lain atau hapus filter kategori',
              ikonKosong: Icons.search_off,
              builder: (context, daftar) {
                final hasil = _terapkanFilter(daftar, provider);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 4),
                      child: Text(
                        '${hasil.length} buku ditemukan'
                        '${provider.selectedKategori == 'Semua' ? '' : ' • ${provider.selectedKategori}'}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: hasil.length,
                  itemBuilder: (context, index) {
                    final book = hasil[index];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BookCard(
                          book: book,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => BookDetailPage(book: book)),
                          ),
                          onAdd: (buku) =>
                              tambahKeKeranjangCepat(context, buku),
                        ),
                        if (isAdmin)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            BookFormPage(book: book)),
                                  ),
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 16),
                                  label: const Text('Ubah'),
                                ),
                                const SizedBox(width: 4),
                                TextButton.icon(
                                  onPressed: () =>
                                      _konfirmasiHapus(context, book),
                                  icon: const Icon(Icons.delete_outline,
                                      size: 16),
                                  label: const Text('Hapus'),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Minggu 11: konfirmasi sebelum menghapus dokumen `books`.
  Future<void> _konfirmasiHapus(BuildContext context, Book book) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus buku?'),
        content: Text(
            'Yakin ingin menghapus "${book.judul}"? Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (setuju != true || !context.mounted) return;

    final provider = context.read<BookProvider>();
    final berhasil = await provider.deleteBook(book.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(berhasil
            ? '${book.judul} dihapus'
            : (provider.errorMessage.isNotEmpty
                ? provider.errorMessage
                : 'Gagal menghapus buku')),
      ),
    );
  }

  List<Book> _terapkanFilter(List<Book> sumber, BookProvider provider) {
    final q = provider.searchQuery.toLowerCase();
    final kategori = provider.selectedKategori;
    final hasil = sumber.where((b) {
      final cocokKategori = kategori == 'Semua' || b.kategori == kategori;
      final cocokCari = q.isEmpty ||
          b.judul.toLowerCase().contains(q) ||
          b.penulis.toLowerCase().contains(q);
      final cocokStok = !provider.hanyaStokMenipis || b.isLowStock;
      return cocokKategori && cocokCari && cocokStok;
    }).toList();

    switch (_urutan) {
      case 'harga_asc':
        hasil.sort((a, b) => a.harga.compareTo(b.harga));
        break;
      case 'harga_desc':
        hasil.sort((a, b) => b.harga.compareTo(a.harga));
        break;
      case 'judul':
        hasil.sort((a, b) =>
            a.judul.toLowerCase().compareTo(b.judul.toLowerCase()));
        break;
      case 'stok':
        hasil.sort((a, b) => b.stok.compareTo(a.stok));
        break;
    }
    return hasil;
  }
}
