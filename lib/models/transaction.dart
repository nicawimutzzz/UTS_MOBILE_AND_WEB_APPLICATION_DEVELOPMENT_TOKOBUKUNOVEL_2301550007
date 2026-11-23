import 'checkout_info.dart';
import 'transaction_item.dart';

class Transaction {
  final String id;
  final List<TransactionItem> items;
  final int total;
  final DateTime tanggal;
  final String status;
  final String userId;

  /// Data pemesan dari halaman Checkout. Null untuk transaksi lama/contoh.
  final CheckoutInfo? pemesanan;

  const Transaction({
    required this.id,
    required this.items,
    required this.total,
    required this.tanggal,
    required this.status,
    required this.userId,
    this.pemesanan,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      items: (json['items'] as List)
          .map((e) => TransactionItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int,
      tanggal: DateTime.parse(json['tanggal'] as String),
      status: json['status'] as String,
      userId: json['userId'] as String,
      pemesanan: json['pemesanan'] == null
          ? null
          : CheckoutInfo.fromJson(
              Map<String, dynamic>.from(json['pemesanan'] as Map)),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'items': items.map((e) => e.toJson()).toList(),
        'total': total,
        'tanggal': tanggal.toIso8601String(),
        'status': status,
        'userId': userId,
        'pemesanan': pemesanan?.toJson(),
      };

  // --- Minggu 10: dokumen collection `transactions` (auto-ID) ---
  // `tanggal` disimpan sebagai String ISO 8601 agar mudah diurutkan di sisi
  // Dart tanpa composite index (lihat Modul Minggu 10, hal. 14–15).
  // `dibuat_pada` (serverTimestamp) ditambahkan oleh layanan Firestore.
  Map<String, dynamic> toMap() => {
        'id_transaksi': id,
        'id_pengguna': userId,
        'items': items.map((e) => e.toMap()).toList(),
        'total': total,
        'tanggal': tanggal.toIso8601String(),
        'status': status,
        'penerima': pemesanan?.toMap(),
      };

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
      status: (map['status'] as String?) ?? 'selesai',
      userId: (map['id_pengguna'] as String?) ?? '',
      pemesanan: penerima == null
          ? null
          : CheckoutInfo.fromMap(Map<String, dynamic>.from(penerima as Map)),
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
