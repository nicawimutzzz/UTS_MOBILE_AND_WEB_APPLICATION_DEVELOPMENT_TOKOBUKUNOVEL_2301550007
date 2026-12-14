import 'checkout_info.dart';
import 'transaction_item.dart';
import '../utils/metode_pembayaran.dart';
import '../utils/status_pesanan.dart';

class Transaction {
  final String id;
  final List<TransactionItem> items;
  final int total;
  final DateTime tanggal;
  final String status;
  final String userId;

  /// Metode pembayaran yang dipilih pelanggan saat checkout.
  final String metodePembayaran;

  /// Data pemesan dari halaman Checkout. Null untuk transaksi lama/contoh.
  final CheckoutInfo? pemesanan;

  /// Alasan admin menolak pesanan (minimal 5 karakter).
  final String? alasanPenolakan;

  const Transaction({
    required this.id,
    required this.items,
    required this.total,
    required this.tanggal,
    required this.status,
    required this.userId,
    this.metodePembayaran = bayarTransfer,
    this.pemesanan,
    this.alasanPenolakan,
  });

  Transaction copyWith({
    String? status,
    String? metodePembayaran,
    String? alasanPenolakan,
  }) {
    return Transaction(
      id: id,
      items: items,
      total: total,
      tanggal: tanggal,
      status: status ?? this.status,
      userId: userId,
      metodePembayaran: metodePembayaran ?? this.metodePembayaran,
      pemesanan: pemesanan,
      alasanPenolakan: alasanPenolakan ?? this.alasanPenolakan,
    );
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      items: (json['items'] as List)
          .map((e) => TransactionItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int,
      tanggal: DateTime.parse(json['tanggal'] as String),
      status: json['status'] as String? ?? statusMenunggu,
      userId: json['userId'] as String,
      metodePembayaran:
          json['metodePembayaran'] as String? ?? bayarTransfer,
      pemesanan: json['pemesanan'] == null
          ? null
          : CheckoutInfo.fromJson(
              Map<String, dynamic>.from(json['pemesanan'] as Map)),
      alasanPenolakan: json['alasanPenolakan'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'items': items.map((e) => e.toJson()).toList(),
        'total': total,
        'tanggal': tanggal.toIso8601String(),
        'status': status,
        'userId': userId,
        'metodePembayaran': metodePembayaran,
        'pemesanan': pemesanan?.toJson(),
        'alasanPenolakan': alasanPenolakan,
      };

  // --- Minggu 10: dokumen collection `transactions` (auto-ID) ---
  // `tanggal` disimpan sebagai String ISO 8601 agar mudah diurutkan di sisi
  // Dart tanpa composite index (lihat Modul Minggu 10, hal. 14–15).
  // `dibuat_pada` (serverTimestamp) ditambahkan oleh layanan Firestore.
  Map<String, dynamic> toMap() {
    final peta = <String, dynamic>{
      'id_transaksi': id,
      'id_pengguna': userId,
      'items': items.map((e) => e.toMap()).toList(),
      'total': total,
      'tanggal': tanggal.toIso8601String(),
      'status': status,
      'metode_pembayaran': metodePembayaran,
      'penerima': pemesanan?.toMap(),
    };
    if (alasanPenolakan != null) {
      peta['alasan_penolakan'] = alasanPenolakan;
    }
    return peta;
  }

  factory Transaction.fromMap(Map<String, dynamic> map, String docId) {
    final items = (map['items'] as List<dynamic>? ?? [])
        .map((e) => TransactionItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final penerima = map['penerima'];
    return Transaction(
      id: (map['id_transaksi'] as String?) ?? docId,
      items: items,
      total: (map['total'] as num?)?.toInt() ?? 0,
      tanggal: _parseTanggal(map['tanggal']),
      status: (map['status'] as String?) ?? statusMenunggu,
      userId: (map['id_pengguna'] as String?) ?? '',
      metodePembayaran: (map['metode_pembayaran'] as String?) ?? bayarTransfer,
      pemesanan: penerima == null
          ? null
          : CheckoutInfo.fromMap(Map<String, dynamic>.from(penerima as Map)),
      alasanPenolakan: map['alasan_penolakan'] as String?,
    );
  }

  /// Mendukung String ISO (tulisan aplikasi), DateTime, dan Timestamp
  /// Firestore (mempunyai `.toDate()`), tanpa mengimpor cloud_firestore
  /// ke dalam model supaya widget test tetap ringan.
  static DateTime _parseTanggal(dynamic nilai) {
    if (nilai is DateTime) return nilai;
    if (nilai is String) return DateTime.tryParse(nilai) ?? DateTime.now();
    try {
      return (nilai as dynamic).toDate() as DateTime;
    } catch (_) {
      return DateTime.now();
    }
  }
}
