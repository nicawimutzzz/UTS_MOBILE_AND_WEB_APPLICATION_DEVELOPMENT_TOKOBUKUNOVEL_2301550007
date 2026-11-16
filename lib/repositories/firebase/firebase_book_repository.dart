import '../../models/book.dart';
import '../../services/layanan_firestore.dart';
import '../book_repository.dart';
import '../local/mock_data.dart';

/// Minggu 10 — BookRepository yang membaca/menulis collection `books`.
///
/// Tidak memanggil FirebaseFirestore.instance langsung: semua operasi
/// didelegasikan ke [LayananTokoBuku], sehingga widget test dapat memakai
/// `LayananMemori()` tanpa Firebase (Modul Minggu 10, hal. 9 & 18).
class FirebaseBookRepository implements BookRepository {
  final LayananTokoBuku _layanan;

  FirebaseBookRepository({LayananTokoBuku? layanan})
      : _layanan = layanan ?? LayananFirestore();

  LayananTokoBuku get layanan => _layanan;

  @override
  Future<List<Book>> getBooks({String? search, String? kategori}) async {
    // Auto-seed sekali saja bila collection masih kosong (Modul hal. 11).
    await _layanan.isiBukuAwalJikaKosong();
    var result = await _layanan.ambilDaftarBuku();

    if (kategori != null && kategori.isNotEmpty && kategori != 'Semua') {
      result = result.where((b) => b.kategori == kategori).toList();
    }
    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      result = result
          .where((b) =>
              b.judul.toLowerCase().contains(q) ||
              b.penulis.toLowerCase().contains(q))
          .toList();
    }
    return result;
  }

  @override
  Future<Book?> getBookById(String id) => _layanan.ambilBuku(id);

  @override
  Future<void> addBook(Book book) => _layanan.tambahBuku(book);

  @override
  Future<void> updateBook(Book book) => _layanan.ubahBuku(book);

  @override
  Future<void> deleteBook(String id) => _layanan.hapusBuku(id);

  @override
  Future<List<Book>> getLowStockBooks({int threshold = 5}) async {
    final semua = await _layanan.ambilDaftarBuku();
    return semua.where((b) => b.stok < threshold).toList();
  }

  @override
  Future<void> decreaseStock(String bookId, int qty) =>
      _layanan.kurangiStok(bookId, qty);

  /// ID berikutnya berbasis jumlah dokumen + 1 (B016, B017, ...).
  String generateNextId() =>
      'B${(mockBooks.length + 1).toString().padLeft(3, '0')}';
}
