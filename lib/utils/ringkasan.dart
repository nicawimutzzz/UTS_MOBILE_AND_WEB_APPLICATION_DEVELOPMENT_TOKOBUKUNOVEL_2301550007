import '../models/transaction.dart';

/// Fungsi murni untuk menghitung ringkasan penjualan dari daftar transaksi.
/// Dipakai baik oleh repository maupun UI StreamBuilder, sehingga angka di
/// Beranda dan halaman Laporan selalu identik dan mudah diuji tanpa Firebase.
Map<String, dynamic> hitungRingkasan(List<Transaction> transactions) {
  final totalPendapatan =
      transactions.fold<int>(0, (sum, t) => sum + t.total);
  final totalBukuTerjual = transactions.fold<int>(
    0,
    (sum, t) => sum + t.items.fold<int>(0, (s, i) => s + i.qty),
  );
  return {
    'totalPendapatan': totalPendapatan,
    'jumlahTransaksi': transactions.length,
    'totalBukuTerjual': totalBukuTerjual,
    'transactions': transactions,
  };
}

/// Filter rentang tanggal di sisi Dart (bukan query Firestore) agar tidak
/// memicu composite index — sesuai Modul Minggu 10, hal. 14.
List<Transaction> filterTanggal(
  List<Transaction> sumber, {
  DateTime? from,
  DateTime? to,
}) {
  var result = List<Transaction>.from(sumber);
  if (from != null) {
    final batas = DateTime(from.year, from.month, from.day);
    result = result.where((t) => !t.tanggal.isBefore(batas)).toList();
  }
  if (to != null) {
    final batas =
        DateTime(to.year, to.month, to.day).add(const Duration(days: 1));
    result = result.where((t) => t.tanggal.isBefore(batas)).toList();
  }
  result.sort((a, b) => b.tanggal.compareTo(a.tanggal));
  return result;
}

/// Transaksi hari ini (dipakai kartu dashboard Beranda).
List<Transaction> transaksiHariIni(List<Transaction> sumber, DateTime hari) {
  return sumber
      .where((t) =>
          t.tanggal.year == hari.year &&
          t.tanggal.month == hari.month &&
          t.tanggal.day == hari.day)
      .toList();
}
