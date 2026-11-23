/// Data pemesan/penerima yang diisi pada halaman Checkout.
///
/// Disimpan di dalam dokumen transaksi (field `penerima`) supaya riwayat
/// tetap lengkap walaupun profil pengguna berubah kemudian.
class CheckoutInfo {
  final String nama;
  final String telepon;
  final String alamat;
  final String kota;
  final String kodePos;
  final String catatan;

  const CheckoutInfo({
    required this.nama,
    required this.telepon,
    required this.alamat,
    required this.kota,
    required this.kodePos,
    this.catatan = '',
  });

  String get alamatLengkap {
    final bagian = <String>[alamat, kota, kodePos]
        .where((s) => s.trim().isNotEmpty)
        .toList();
    return bagian.join(', ');
  }

  factory CheckoutInfo.fromJson(Map<String, dynamic> json) {
    return CheckoutInfo(
      nama: json['nama'] as String? ?? '',
      telepon: json['telepon'] as String? ?? '',
      alamat: json['alamat'] as String? ?? '',
      kota: json['kota'] as String? ?? '',
      kodePos: json['kodePos'] as String? ?? '',
      catatan: json['catatan'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'nama': nama,
        'telepon': telepon,
        'alamat': alamat,
        'kota': kota,
        'kodePos': kodePos,
        'catatan': catatan,
      };

  /// Nama field mengikuti konvensi Firestore modul (snake_case).
  Map<String, dynamic> toMap() => {
        'nama_penerima': nama,
        'no_telepon': telepon,
        'alamat': alamat,
        'kota': kota,
        'kode_pos': kodePos,
        'catatan': catatan,
      };

  factory CheckoutInfo.fromMap(Map<String, dynamic> map) {
    return CheckoutInfo(
      nama: (map['nama_penerima'] as String?) ?? '',
      telepon: (map['no_telepon'] as String?) ?? '',
      alamat: (map['alamat'] as String?) ?? '',
      kota: (map['kota'] as String?) ?? '',
      kodePos: (map['kode_pos'] as String?) ?? '',
      catatan: (map['catatan'] as String?) ?? '',
    );
  }
}
