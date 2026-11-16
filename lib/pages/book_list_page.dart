import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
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
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookProvider>();
    final layanan = context.read<LayananTokoBuku>();

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Buku')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const BookFormPage())),
        child: const Icon(Icons.add),
      ),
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
          // Filter kategori (chips)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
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
                      color: isSelected ? Colors.white : AppColors.textMain,
                      fontSize: 12,
                    ),
                    backgroundColor: Colors.white,
                    side: BorderSide(color: AppColors.border),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),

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
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: hasil.length,
                  itemBuilder: (context, index) {
                    final book = hasil[index];
                    return BookCard(
                      book: book,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => BookDetailPage(book: book)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Book> _terapkanFilter(List<Book> sumber, BookProvider provider) {
    final q = provider.searchQuery.toLowerCase();
    final kategori = provider.selectedKategori;
    return sumber.where((b) {
      final cocokKategori = kategori == 'Semua' || b.kategori == kategori;
      final cocokCari = q.isEmpty ||
          b.judul.toLowerCase().contains(q) ||
          b.penulis.toLowerCase().contains(q);
      return cocokKategori && cocokCari;
    }).toList();
  }
}
