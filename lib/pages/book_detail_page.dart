import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../providers/auth_provider.dart';
import '../providers/book_provider.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_button_styles.dart';
import '../theme/app_text_styles.dart';
import '../utils/format.dart';
import '../widgets/book_card.dart';
import '../widgets/quantity_picker.dart';
import 'book_form_page.dart';
import 'checkout_page.dart';
import 'transaction_page.dart';

class BookDetailPage extends StatefulWidget {
  final Book book;

  const BookDetailPage({super.key, required this.book});

  @override
  State<BookDetailPage> createState() => _BookDetailPageState();
}

class _BookDetailPageState extends State<BookDetailPage> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final txnProvider = context.watch<TransactionProvider>();
    final isAdmin = context.watch<AuthProvider>().user?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(book.judul,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Salin info buku',
            icon: const Icon(Icons.share_outlined),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(
                text: '${book.judul} — ${book.penulis}\n'
                    '${formatRupiah(book.harga)} • Stok ${book.stok}\n'
                    '${book.deskripsi}',
              ));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Info buku disalin')),
                );
              }
            },
          ),
          if (isAdmin) ...[
            IconButton(
              tooltip: 'Ubah buku',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => BookFormPage(book: book)),
              ),
            ),
            IconButton(
              tooltip: 'Hapus buku',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _konfirmasiHapus(context, book),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sampul bergaya sesuai kategori
            Center(
              child: Builder(builder: (context) {
                final warna = BookCard.warnaKategori(book.kategori);
                final inisial = book.judul.trim().isEmpty
                    ? 'B'
                    : book.judul.trim()[0].toUpperCase();
                return Container(
                  width: 160,
                  height: 220,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        warna,
                        Color.lerp(warna, Colors.black, 0.3) ?? warna,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: warna.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Text(
                          inisial,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 76,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            book.kategori.toUpperCase(),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            // Kategori
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(book.kategori, style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 8),
            // Judul
            Text(book.judul, style: AppTextStyles.h1),
            const SizedBox(height: 4),
            Text(book.penulis, style: AppTextStyles.bodySecondary),
            const SizedBox(height: 16),
            // Harga
            Text(formatRupiah(book.harga), style: AppTextStyles.price.copyWith(fontSize: 22)),
            const SizedBox(height: 16),
            // Stok
            Row(
              children: [
                const Icon(Icons.inventory_2_outlined, size: 18, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                if (book.stok == 0)
                  const Text('Stok tidak tersedia', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600))
                else if (book.isLowStock)
                  Text('Stok: ${book.stok} (menipis)', style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w600))
                else
                  Text('Stok: ${book.stok}', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 20),
            // Deskripsi
            const Text('Deskripsi', style: AppTextStyles.h3),
            const SizedBox(height: 6),
            Text(book.deskripsi, style: AppTextStyles.body),
            const SizedBox(height: 28),

            // Quantity & Tombol
            if (book.isAvailable) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Jumlah', style: AppTextStyles.h3),
                  QuantityPicker(
                    maxQty: book.stok,
                    onChanged: (q) => setState(() => _qty = q),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: AppButtonStyles.primary,
                  icon: const Icon(Icons.flash_on_outlined, size: 18),
                  onPressed: () {
                    txnProvider.addToCart(book, _qty);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const CheckoutPage()),
                    );
                  },
                  label: const Text('Beli Sekarang'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: AppButtonStyles.outline,
                  icon: const Icon(Icons.add_shopping_cart_outlined, size: 18),
                  onPressed: () {
                    txnProvider.addToCart(book, _qty);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('${book.judul} ($_qty) ditambah ke keranjang'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                    Navigator.pop(context);
                  },
                  label: const Text('Tambah ke Keranjang'),
                ),
              ),
            ] else ...[
              ElevatedButton(
                style: AppButtonStyles.disabled,
                onPressed: null,
                child: const Text('Stok Habis'),
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: AppButtonStyles.outline,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TransactionPage()),
              ),
              icon: const Icon(Icons.shopping_cart_outlined),
              label: Text('Lihat Keranjang (${txnProvider.cartCount})'),
            ),
          ],
        ),
      ),
    );
  }

  /// Konfirmasi hapus produk — hanya dipakai akun admin.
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
    if (berhasil) Navigator.pop(context);
  }
}
