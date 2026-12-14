import '../models/book.dart';
import '../models/transaction.dart';
import 'status_pesanan.dart';

/// Minggu 15 — KPI bisnis murni (fungsi tanpa widget / Firebase).
/// Dipetakan dari RoomBook ke Toko Buku Novel:
///   reservations -> transactions, rooms -> books.
class MetrikBisnis {
  final int totalPesanan;
  final int perluKeputusan;
  final double tingkatPersetujuan;
  final int totalBukuTerjual;
  final List<MapEntry<String, int>> penjualanPerKategori;
  final List<MapEntry<String, int>> bukuTerlaris;
  final int bukuTersedia;
  final int bukuStokMenipis;

  const MetrikBisnis({
    required this.totalPesanan,
    required this.perluKeputusan,
    required this.tingkatPersetujuan,
    required this.totalBukuTerjual,
    required this.penjualanPerKategori,
    required this.bukuTerlaris,
    required this.bukuTersedia,
    required this.bukuStokMenipis,
  });
}

MetrikBisnis hitungMetrikBisnis({
  required List<Transaction> transaksi,
  required List<Book> buku,
}) {
  final total = transaksi.length;
  final menunggu =
      transaksi.where((t) => t.status == statusMenunggu).length;
  final ditolak = transaksi.where((t) => t.status == statusDitolak).length;
  final disetujui = total - ditolak;
  final persentase =
      total == 0 ? 0.0 : (disetujui / total * 100).roundToDouble();

  final kategori = <String, int>{};
  final judul = <String, int>{};
  var terjual = 0;
  for (final txn in transaksi) {
    if (txn.status == statusDitolak) continue;
    for (final item in txn.items) {
      terjual += item.qty;
      final namaKategori = buku
              .where((b) => b.id == item.bookId)
              .map((b) => b.kategori)
              .firstOrNull ??
          'Lainnya';
      kategori[namaKategori] = (kategori[namaKategori] ?? 0) + item.qty;
      judul[item.judul] = (judul[item.judul] ?? 0) + item.qty;
    }
  }

  List<MapEntry<String, int>> urut(Map<String, int> data) {
    final entri = data.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entri;
  }

  return MetrikBisnis(
    totalPesanan: total,
    perluKeputusan: menunggu,
    tingkatPersetujuan: persentase,
    totalBukuTerjual: terjual,
    penjualanPerKategori: urut(kategori),
    bukuTerlaris: urut(judul).take(3).toList(),
    bukuTersedia: buku.where((b) => b.stok > 0).length,
    bukuStokMenipis: buku.where((b) => b.stok > 0 && b.stok <= 3).length,
  );
}
