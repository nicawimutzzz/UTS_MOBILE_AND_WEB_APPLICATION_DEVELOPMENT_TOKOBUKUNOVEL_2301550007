import '../../models/transaction.dart';
import '../../services/layanan_firestore.dart';
import '../../utils/ringkasan.dart';
import '../transaction_repository.dart';

/// Minggu 10 — TransactionRepository untuk collection `transactions`.
///
/// Isolasi antar akun: seluruh pembacaan dibatasi pada `id_pengguna == uid`
/// yang sedang login (Modul hal. 14 & kasus uji 4).
class FirebaseTransactionRepository implements TransactionRepository {
  final LayananTokoBuku _layanan;

  /// Fungsi yang mengembalikan uid pengguna aktif. Diambil lazily agar
  /// repository tidak perlu menyimpan sesi (AuthProvider adalah sumbernya).
  final String Function() uidSaatIni;

  FirebaseTransactionRepository({
    LayananTokoBuku? layanan,
    required this.uidSaatIni,
  }) : _layanan = layanan ?? LayananFirestore();

  LayananTokoBuku get layanan => _layanan;

  @override
  Future<List<Transaction>> getTransactions({
    DateTime? from,
    DateTime? to,
  }) async {
    var result = await _layanan.ambilTransaksiSaya(uidSaatIni());
    return filterTanggal(result, from: from, to: to);
  }

  @override
  Future<Transaction?> getTransactionById(String id) async {
    final semua = await _layanan.ambilTransaksiSaya(uidSaatIni());
    return semua.where((t) => t.id == id).firstOrNull;
  }

  @override
  Future<String> addTransaction(Transaction txn) =>
      _layanan.tambahTransaksi(txn);

  @override
  Future<Map<String, dynamic>> getReportSummary({
    DateTime? from,
    DateTime? to,
  }) async {
    final transactions = await getTransactions(from: from, to: to);
    return hitungRingkasan(transactions);
  }
}
