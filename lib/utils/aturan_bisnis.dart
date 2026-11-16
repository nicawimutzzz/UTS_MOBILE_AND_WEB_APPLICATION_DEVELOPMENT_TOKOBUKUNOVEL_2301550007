/// Aturan bisnis ERD yang dijalankan SEBELUM dokumen ditulis ke Firestore
/// (Modul Minggu 10, hal. 12). Padanan `JadwalBentrokException` pada
/// contoh RoomBook: di TokoBukuNovel bentrok digantikan "stok tidak cukup".
///
/// Sengaja berada di file tersendiri (tanpa import cloud_firestore) supaya
/// provider dan widget test dapat menangkapnya tanpa menarik Firebase.
class StokTidakCukupException implements Exception {
  final String pesan;
  const StokTidakCukupException(this.pesan);

  @override
  String toString() => pesan;
}
