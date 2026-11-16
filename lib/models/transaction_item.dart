class TransactionItem {
  final String bookId;
  final String judul;
  final int qty;
  final int harga;

  const TransactionItem({
    required this.bookId,
    required this.judul,
    required this.qty,
    required this.harga,
  });

  int get subtotal => qty * harga;

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    return TransactionItem(
      bookId: json['bookId'] as String,
      judul: json['judul'] as String,
      qty: json['qty'] as int,
      harga: json['harga'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
    'bookId': bookId,
    'judul': judul,
    'qty': qty,
    'harga': harga,
  };

  // --- Minggu 10: denormalisasi terkontrol ---
  // `judul_buku` dan `harga_saat_transaksi` disalin ke dalam dokumen
  // `transactions`, padanan `nama_ruang` pada reservations RoomBook.
  // Tujuannya: riwayat transaksi tetap dapat ditampilkan hanya dengan
  // SATU kali baca, tanpa JOIN / query tambahan ke collection `books`,
  // dan harga historis tidak berubah ketika harga buku diperbarui.
  Map<String, dynamic> toMap() => {
        'id_buku': bookId,
        'judul_buku': judul,
        'qty': qty,
        'harga_saat_transaksi': harga,
        'subtotal': subtotal,
      };

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      bookId: (map['id_buku'] as String?) ?? '',
      judul: (map['judul_buku'] as String?) ?? '',
      qty: (map['qty'] as num?)?.toInt() ?? 0,
      harga: (map['harga_saat_transaksi'] as num?)?.toInt() ?? 0,
    );
  }
}
