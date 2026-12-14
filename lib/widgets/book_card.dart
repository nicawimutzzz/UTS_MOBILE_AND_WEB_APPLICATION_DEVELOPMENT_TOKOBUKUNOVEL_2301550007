import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/format.dart';

/// Tambah buku ke keranjang dari kartu produk (tanpa membuka detail).
/// Ditempatkan di sini agar Beranda dan Katalog memakai perilaku yang sama.
void tambahKeKeranjangCepat(BuildContext context, Book book) {
  if (!book.isAvailable) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Stok buku ini sedang habis')),
    );
    return;
  }
  context.read<TransactionProvider>().addToCart(book, 1);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('${book.judul} masuk keranjang'),
      duration: const Duration(seconds: 2),
    ),
  );
}

/// Kartu produk yang lebih informatif: sampul berwarna per kategori,
/// penulis, harga, status stok, dan ajakan "Lihat detail".
class BookCard extends StatelessWidget {
  final Book book;
  final VoidCallback? onTap;
  /// Tombol "+" di kartu: langsung menambah 1 buku ke keranjang.
  final ValueChanged<Book>? onAdd;

  const BookCard({super.key, required this.book, this.onTap, this.onAdd});

  /// Warna sampul per kategori — dipakai ulang di halaman Detail Buku.
  static Color warnaKategori(String kategori) {
    switch (kategori) {
      case 'Romansa':
        return Colors.pink.shade400;
      case 'Mystery':
        return Colors.indigo.shade700;
      case 'Fantasi':
        return Colors.teal.shade600;
      case 'Sejarah':
        return Colors.orange.shade700;
      case 'Anak':
        return Colors.green.shade600;
      default:
        return AppColors.primary;
    }
  }

  Color _warnaKategori() => warnaKategori(book.kategori);

  @override
  Widget build(BuildContext context) {
    final warna = _warnaKategori();
    final awal = book.judul.trim().isEmpty
        ? 'B'
        : book.judul.trim()[0].toUpperCase();

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Sampul bergaya dengan huruf inisial judul
              Container(
                width: 70,
                height: 94,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      warna,
                      Color.lerp(warna, Colors.black, 0.28) ?? warna,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: warna.withValues(alpha: 0.28),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Text(
                        awal,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'NOVEL',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.judul,
                      style: AppTextStyles.h3.copyWith(fontSize: 15),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.person_outline,
                            size: 13, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            book.penulis,
                            style: AppTextStyles.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(formatRupiah(book.harga),
                            style: AppTextStyles.price.copyWith(fontSize: 15)),
                        const SizedBox(width: 8),
                        _buildStockBadge(),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: warna.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            book.kategori,
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: warna),
                          ),
                        ),
                        const Spacer(),
                        if (book.isAvailable && onAdd != null)
                          Tooltip(
                            message: 'Tambah ke keranjang',
                            child: InkWell(
                              onTap: () => onAdd!(book),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.add_shopping_cart,
                                    size: 15, color: Colors.white),
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        const Text(
                          'Lihat detail',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary),
                        ),
                        const Icon(Icons.chevron_right,
                            size: 14, color: AppColors.primary),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStockBadge() {
    if (book.stok == 0) {
      return _badge('Habis', AppColors.errorBg, AppColors.error);
    } else if (book.isLowStock) {
      return _badge('Stok ${book.stok}', AppColors.warningBg, AppColors.warning);
    } else {
      return _badge('Stok ${book.stok}', AppColors.successBg, AppColors.success);
    }
  }

  Widget _badge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 10, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}
