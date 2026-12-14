import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/book.dart';
import '../models/checkout_info.dart';
import '../models/transaction.dart';
import '../models/transaction_item.dart';
import 'layanan_firestore.dart';

/// Kunci penyimpanan di browser (SharedPreferences -> localStorage di Web).
const String kunciBukuLokal = 'tbk_lokal_books_v1';
const String kunciTransaksiLokal = 'tbk_lokal_trx_v1';

/// Mode Lokal — fallback saat Cloud Firestore belum dibuat di Firebase Console.
///
/// Tujuan: mahasiswa tetap bisa melihat 15 produk contoh dan **menambahkan
/// data** (buku & transaksi) lewat UI yang sama, tanpa mengubah kode halaman.
/// Data disimpan di localStorage browser sehingga tidak hilang saat F5.
///
/// PENTING / kejujuran akademik: ini BUKAN bukti Cloud Firestore. Banner
/// "Mode Lokal" ditampilkan di aplikasi, dan mode Firestore tetap dipakai
/// otomatis begitu database + Security Rules aktif. Untuk memaksa Firestore
/// (keperluan pengujian modul) buka `?mode=firestore`.
class LayananLokal implements LayananTokoBuku {
  final SharedPreferences _prefs;
  final LayananMemori _memori = LayananMemori();

  LayananLokal._(this._prefs);

  static Future<LayananLokal> buat() async {
    final prefs = await SharedPreferences.getInstance();
    final layanan = LayananLokal._(prefs);
    await layanan._muatTersimpan();
    return layanan;
  }

  Future<void> _muatTersimpan() async {
    try {
      final teksBuku = _prefs.getString(kunciBukuLokal);
      if (teksBuku != null && teksBuku.isNotEmpty) {
        final daftar = (jsonDecode(teksBuku) as List<dynamic>)
            .map((e) => Book.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        // Kalau kosong, biarkan 15 buku seed bawaan LayananMemori.
        if (daftar.isNotEmpty) _memori.gantiDaftarBuku(daftar);
      }

      final teksTrx = _prefs.getString(kunciTransaksiLokal);
      if (teksTrx != null && teksTrx.isNotEmpty) {
        final daftar = (jsonDecode(teksTrx) as List<dynamic>)
            .map((e) => Transaction.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _memori.gantiDaftarTransaksi(daftar);
      }
    } catch (_) {
      // Data tersimpan rusak / format lama -> pakai seed bawaan, jangan crash.
    }
  }

  /// Menulis ulang seluruh snapshot ke localStorage setelah setiap perubahan.
  Future<void> _simpan() async {
    final buku = await _memori.ambilDaftarBuku();
    final trx = _memori.semuaTransaksi;
    await _prefs.setString(
      kunciBukuLokal,
      jsonEncode(buku.map((b) => b.toJson()).toList()),
    );
    await _prefs.setString(
      kunciTransaksiLokal,
      jsonEncode(trx.map((t) => t.toJson()).toList()),
    );
  }

  /// Mengembalikan katalog ke 15 judul contoh (dipakai tombol reset, bila ada).
  Future<void> kosongkanDataTersimpan() async {
    await _prefs.remove(kunciBukuLokal);
    await _prefs.remove(kunciTransaksiLokal);
  }

  /// Mode Lokal: isi 3 transaksi contoh milik akun yang sedang masuk supaya
  /// tab Laporan/Riwayat tidak kosong saat pertama kali dibuka. Hanya dijalankan
  /// sekali per akun (bila akun itu belum punya transaksi). TIDAK berlaku di
  /// Firestore — data cloud tidak boleh diisi data palsu.
  Future<void> isiTransaksiContohJikaKosong(String uid) async {
    if (uid.isEmpty) return;
    final sudahAda = await _memori.ambilTransaksiSaya(uid);
    if (sudahAda.isNotEmpty) return;

    final katalog = await _memori.ambilDaftarBuku();
    final jumlah = katalog.length < 3 ? katalog.length : 3;
    for (var i = 0; i < jumlah; i++) {
      final buku = katalog[i];
      final qty = i + 1;
      await _memori.tambahTransaksi(Transaction(
        id: 'TRX-CON-${i + 1}',
        items: [
          TransactionItem(
            bookId: buku.id,
            judul: buku.judul,
            qty: qty,
            harga: buku.harga,
          ),
        ],
        total: buku.harga * qty,
        tanggal: DateTime.now().subtract(Duration(days: i)),
        status: 'selesai',
        userId: uid,
        pemesanan: CheckoutInfo(
          nama: uid == 'uid-uji' ? 'Penerima Uji' : 'Annisa Simulasi',
          telepon: '08123456789${i + 1}',
          alamat: 'Jl. Melati No. ${12 + i}, RT 02/RW 04',
          kota: 'Bandung',
          kodePos: '4013${i + 2}',
          catatan: i == 0 ? 'Tolong dikirim siang hari' : '',
        ),
      ));
    }
    if (jumlah > 0) await _simpan();
  }

  @override
  Future<void> simpanPenggunaSaatLogin({
    required String uid,
    required String email,
    String? namaLengkap,
    String peran = 'pegawai',
  }) =>
      _memori.simpanPenggunaSaatLogin(
        uid: uid,
        email: email,
        namaLengkap: namaLengkap,
        peran: peran,
      );

  @override
  Stream<ProfilPengguna?> streamProfil(String uid) =>
      _memori.streamProfil(uid);

  @override
  Future<bool> penggunaAdalahAdmin(String uid) =>
      _memori.penggunaAdalahAdmin(uid);

  @override
  Future<void> isiBukuAwalJikaKosong() async {
    await _memori.isiBukuAwalJikaKosong();
    await _simpan();
  }

  @override
  Stream<List<Book>> streamDaftarBuku() => _memori.streamDaftarBuku();

  @override
  Future<List<Book>> ambilDaftarBuku() => _memori.ambilDaftarBuku();

  @override
  Future<Book?> ambilBuku(String id) => _memori.ambilBuku(id);

  @override
  Future<void> tambahBuku(Book book) async {
    await _memori.tambahBuku(book);
    await _simpan();
  }

  @override
  Future<void> ubahBuku(Book book) async {
    await _memori.ubahBuku(book);
    await _simpan();
  }

  @override
  Future<void> hapusBuku(String id) async {
    await _memori.hapusBuku(id);
    await _simpan();
  }

  @override
  Future<void> kurangiStok(String bookId, int qty) async {
    await _memori.kurangiStok(bookId, qty);
    await _simpan();
  }

  @override
  Future<String> tambahTransaksi(Transaction txn) async {
    final id = await _memori.tambahTransaksi(txn);
    await _simpan();
    return id;
  }

  @override
  Stream<List<Transaction>> streamTransaksiSaya(String uid) =>
      _memori.streamTransaksiSaya(uid);

  @override
  Future<List<Transaction>> ambilTransaksiSaya(String uid) =>
      _memori.ambilTransaksiSaya(uid);

  @override
  Stream<List<Transaction>> streamSemuaTransaksi() =>
      _memori.streamSemuaTransaksi();

  @override
  Future<void> ubahStatusTransaksi(
    String id,
    String status, {
    String? alasanPenolakan,
  }) async {
    await _memori.ubahStatusTransaksi(
      id,
      status,
      alasanPenolakan: alasanPenolakan,
    );
    await _simpan();
  }
}
