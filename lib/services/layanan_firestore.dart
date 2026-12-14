import 'dart:async';

// `hide Transaction`: cloud_firestore juga punya kelas Transaction (batch
// atomik). Di project ini nama Transaction merujuk ke model transaksi
// penjualan, sehingga tipe bawaan Firestore disembunyikan.
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;

import '../models/book.dart';
import '../models/transaction.dart';
import '../repositories/local/mock_data.dart';
import '../utils/aturan_bisnis.dart';

export '../utils/aturan_bisnis.dart' show StokTidakCukupException;

// ============================================================================
// Minggu 10 — Cloud Firestore: tiga collection, Tambah (Create) & Tampilkan
// (Read). Modul memakai contoh RoomBook; di sini dipetakan ke TokoBukuNovel:
//
//   users          -> users          (doc ID = uid Firebase Auth)
//   rooms          -> books          (doc ID = kode buku B001..B015)
//   reservations   -> transactions   (doc ID = auto-ID)
//   cegah bentrok  -> cegah stok tidak cukup
//
// Kode UI TIDAK boleh memanggil FirebaseFirestore.instance langsung. Semua
// akses lewat kontrak `LayananTokoBuku`, sehingga widget test cukup memakai
// `LayananMemori()` tanpa koneksi internet / inisialisasi Firebase.
// ============================================================================

/// Nama collection. Dipakai bersama oleh layanan, repository, dan dokumentasi.
const String koleksiUsers = 'users';
const String koleksiBooks = 'books';
const String koleksiTransactions = 'transactions';

/// Profil pengguna pada collection `users/{uid}`.
///
/// Sengaja TIDAK menyimpan password: kredensial dikelola Firebase Auth
/// (Minggu 9). Firestore hanya menyimpan data profil yang boleh dibaca UI.
class ProfilPengguna {
  final String idPengguna;
  final String namaLengkap;
  final String email;
  final String nomorTelepon;
  final String peran;
  final DateTime? dibuatPada;

  const ProfilPengguna({
    required this.idPengguna,
    required this.namaLengkap,
    required this.email,
    this.nomorTelepon = '',
    this.peran = 'pegawai',
    this.dibuatPada,
  });

  Map<String, dynamic> toMap() => {
        'id_pengguna': idPengguna,
        'nama_lengkap': namaLengkap,
        'email': email,
        'nomor_telepon': nomorTelepon,
        'peran': peran,
      };

  factory ProfilPengguna.fromMap(Map<String, dynamic> map, String docId) {
    return ProfilPengguna(
      idPengguna: (map['id_pengguna'] as String?) ?? docId,
      namaLengkap: (map['nama_lengkap'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      nomorTelepon: (map['nomor_telepon'] as String?) ?? '',
      peran: (map['peran'] as String?) ?? 'pegawai',
      dibuatPada: _parseWaktu(map['dibuat_pada']),
    );
  }

  static DateTime? _parseWaktu(dynamic nilai) {
    if (nilai == null) return null;
    if (nilai is DateTime) return nilai;
    if (nilai is String) return DateTime.tryParse(nilai);
    try {
      return (nilai as dynamic).toDate() as DateTime;
    } catch (_) {
      return null;
    }
  }
}

/// Kontrak lapisan data. Dua implementasi:
/// - [LayananFirestore] : Cloud Firestore asli (dipakai aplikasi)
/// - [LayananMemori]    : data di memori (dipakai widget test)
abstract class LayananTokoBuku {
  /// Membuat dokumen `users/{uid}` saat pengguna daftar / masuk / sesi pulih.
  Future<void> simpanPenggunaSaatLogin({
    required String uid,
    required String email,
    String? namaLengkap,
    String peran = 'pegawai',
  });

  /// Sapaan nama di Beranda dibaca real-time dari `users/{uid}`.
  Stream<ProfilPengguna?> streamProfil(String uid);

  /// Lapisan servis ikut memeriksa peran (RBAC lapis 2), bukan hanya UI.
  Future<bool> penggunaAdalahAdmin(String uid);

  /// Auto-seed master buku sekali saja jika collection `books` masih kosong.
  Future<void> isiBukuAwalJikaKosong();

  /// Real-time daftar buku (`.snapshots()`).
  Stream<List<Book>> streamDaftarBuku();
  Future<List<Book>> ambilDaftarBuku();
  Future<Book?> ambilBuku(String id);

  /// Create buku baru (fitur Tambah Buku, Minggu 6–7).
  Future<void> tambahBuku(Book book);
  Future<void> ubahBuku(Book book);
  Future<void> hapusBuku(String id);

  /// Pembaruan stok otomatis sebagai bagian dari transaksi penjualan.
  /// Ini bukan fitur Edit/Delete CRUD yang dibahas pada Minggu 11.
  Future<void> kurangiStok(String bookId, int qty);

  /// Create dokumen `transactions` + cegah stok tidak mencukupi.
  /// Mengembalikan document ID (auto-ID) yang dipakai sebagai no. transaksi.
  Future<String> tambahTransaksi(Transaction txn);

  /// Real-time transaksi MILIK PENGGUNA YANG LOGIN saja.
  /// Hanya satu `.where()`; pengurutan dilakukan di sisi Dart agar tidak
  /// memicu error `failed-precondition` / composite index (Modul hal. 14).
  Stream<List<Transaction>> streamTransaksiSaya(String uid);
  Future<List<Transaction>> ambilTransaksiSaya(String uid);

  /// Hak akses admin: semua transaksi lintas akun (dipakai tab Laporan).
  Stream<List<Transaction>> streamSemuaTransaksi();

  /// Admin mengubah status pesanan: menunggu → diproses → dikirim → selesai,
  /// atau menolak dengan alasan minimal 5 karakter.
  Future<void> ubahStatusTransaksi(
    String id,
    String status, {
    String? alasanPenolakan,
  });
}

// ============================================================================
// Implementasi Cloud Firestore
// ============================================================================
class LayananFirestore implements LayananTokoBuku {
  final FirebaseFirestore _db;

  LayananFirestore({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  @override
  Future<void> simpanPenggunaSaatLogin({
    required String uid,
    required String email,
    String? namaLengkap,
    String peran = 'pegawai',
  }) async {
    final docRef = _db.collection(koleksiUsers).doc(uid);
    final snap = await docRef.get();

    if (!snap.exists) {
      final namaBersih = (namaLengkap ?? '').trim().isNotEmpty
          ? namaLengkap!.trim()
          : (email.contains('@') ? email.split('@').first : 'Pengguna');
      final profil = ProfilPengguna(
        idPengguna: uid,
        namaLengkap: namaBersih,
        email: email,
      );
      await docRef.set({
        ...profil.toMap(),
        'peran': peran,
        'dibuat_pada': FieldValue.serverTimestamp(),
      });
      return;
    }

    // Akun dibuat sebelum Minggu 10 belum punya dokumen profil lengkap.
    // Lengkapi nama bila masih kosong, tanpa menimpa `dibuat_pada`.
    final data = snap.data() ?? {};
    final namaTersimpan = (data['nama_lengkap'] as String? ?? '').trim();
    if (namaTersimpan.isEmpty &&
        namaLengkap != null &&
        namaLengkap.trim().isNotEmpty) {
      await docRef.update({'nama_lengkap': namaLengkap.trim()});
    }
  }

  @override
  Stream<ProfilPengguna?> streamProfil(String uid) {
    if (uid.isEmpty) return Stream.value(null);
    return _db.collection(koleksiUsers).doc(uid).snapshots().map(
          (snap) => snap.exists
              ? ProfilPengguna.fromMap(snap.data()!, snap.id)
              : null,
        );
  }

  @override
  Future<bool> penggunaAdalahAdmin(String uid) async {
    if (uid.isEmpty) return false;
    final snap = await _db.collection(koleksiUsers).doc(uid).get();
    return (snap.data()?['peran'] as String?) == 'admin';
  }

  @override
  Future<void> isiBukuAwalJikaKosong() async {
    final cek = await _db.collection(koleksiBooks).limit(1).get();
    if (cek.docs.isNotEmpty) return;

    final batch = _db.batch();
    for (final buku in mockBooks) {
      batch.set(
        _db.collection(koleksiBooks).doc(buku.id),
        {
          ...buku.toMap(),
          'dibuat_pada': FieldValue.serverTimestamp(),
        },
      );
    }
    await batch.commit();
  }

  @override
  Stream<List<Book>> streamDaftarBuku() {
    return _db.collection(koleksiBooks).snapshots().map(_bukuDariSnapshot);
  }

  @override
  Future<List<Book>> ambilDaftarBuku() async {
    final snap = await _db.collection(koleksiBooks).get();
    return _bukuDariQuery(snap);
  }

  @override
  Future<Book?> ambilBuku(String id) async {
    final snap = await _db.collection(koleksiBooks).doc(id).get();
    if (!snap.exists) return null;
    return Book.fromMap(snap.data()!, snap.id);
  }

  @override
  Future<void> tambahBuku(Book book) async {
    await _db.collection(koleksiBooks).doc(book.id).set({
      ...book.toMap(),
      'dibuat_pada': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> ubahBuku(Book book) async {
    await _db.collection(koleksiBooks).doc(book.id).update(book.toMap());
  }

  @override
  Future<void> hapusBuku(String id) async {
    await _db.collection(koleksiBooks).doc(id).delete();
  }

  @override
  Future<void> kurangiStok(String bookId, int qty) async {
    await _db.collection(koleksiBooks).doc(bookId).update({
      'stok': FieldValue.increment(-qty),
      'status': 'tersedia',
    });
  }

  @override
  Future<String> tambahTransaksi(Transaction txn) async {
    // --- Aturan bisnis: cegah stok tidak cukup SEBELUM .set() ---
    // Padanan pengecekan jadwal bentrok pada Form Reservasi RoomBook.
    for (final item in txn.items) {
      final snap = await _db.collection(koleksiBooks).doc(item.bookId).get();
      if (!snap.exists) {
        throw StokTidakCukupException(
            'Buku "${item.judul}" tidak ditemukan di katalog');
      }
      final stok = (snap.data()?['stok'] as num?)?.toInt() ?? 0;
      if (stok <= 0) {
        throw StokTidakCukupException('Stok "${item.judul}" sudah habis');
      }
      if (stok < item.qty) {
        throw StokTidakCukupException(
            'Stok "${item.judul}" tidak mencukupi (tersisa $stok, diminta ${item.qty})');
      }
    }

    final docRef = _db.collection(koleksiTransactions).doc();
    await docRef.set({
      ...txn.toMap(),
      'id_transaksi': docRef.id,
      // `judul_buku` + `harga_saat_transaksi` sudah ikut di dalam `items`
      // (denormalisasi terkontrol, lihat transaction_item.dart).
      'dibuat_pada': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  @override
  Stream<List<Transaction>> streamTransaksiSaya(String uid) {
    if (uid.isEmpty) return Stream.value(const <Transaction>[]);
    return _db
        .collection(koleksiTransactions)
        .where('id_pengguna', isEqualTo: uid)
        .snapshots()
        .map(_transaksiDariQuery);
  }

  @override
  Future<List<Transaction>> ambilTransaksiSaya(String uid) async {
    if (uid.isEmpty) return [];
    final snap = await _db
        .collection(koleksiTransactions)
        .where('id_pengguna', isEqualTo: uid)
        .get();
    return _transaksiDariQuery(snap);
  }

  @override
  Stream<List<Transaction>> streamSemuaTransaksi() => _db
      .collection(koleksiTransactions)
      .snapshots()
      .map(_transaksiDariQuery);

  @override
  Future<void> ubahStatusTransaksi(
    String id,
    String status, {
    String? alasanPenolakan,
  }) async {
    final pembaruan = <String, dynamic>{
      'status': status,
      'diubah_pada': FieldValue.serverTimestamp(),
    };
    if (alasanPenolakan != null && alasanPenolakan.trim().isNotEmpty) {
      pembaruan['alasan_penolakan'] = alasanPenolakan.trim();
    }
    await _db.collection(koleksiTransactions).doc(id).update(pembaruan);
  }

  // --- Helper: konversi + urutkan di sisi Dart (bukan orderBy Firestore) ---
  List<Book> _bukuDariSnapshot(QuerySnapshot<Map<String, dynamic>> snap) =>
      _bukuDariQuery(snap);

  List<Book> _bukuDariQuery(QuerySnapshot<Map<String, dynamic>> snap) {
    final daftar = snap.docs
        .map((doc) => Book.fromMap(doc.data(), doc.id))
        .toList();
    daftar.sort((a, b) => a.id.compareTo(b.id));
    return daftar;
  }

  List<Transaction> _transaksiDariQuery(
      QuerySnapshot<Map<String, dynamic>> snap) {
    final daftar = snap.docs
        .map((doc) => Transaction.fromMap(doc.data(), doc.id))
        .toList();
    daftar.sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return daftar;
  }
}

// ============================================================================
// Implementasi memori — untuk widget test tanpa Firebase (Modul hal. 9, 18)
// ============================================================================
class LayananMemori implements LayananTokoBuku {
  final List<Book> _buku = List<Book>.from(mockBooks);
  final List<Transaction> _transaksi = [];
  final Map<String, ProfilPengguna> _profil = {};

  final StreamController<List<Book>> _bukuStream =
      StreamController<List<Book>>.broadcast();
  final StreamController<List<Transaction>> _transaksiStream =
      StreamController<List<Transaction>>.broadcast();
  final StreamController<ProfilPengguna?> _profilStream =
      StreamController<ProfilPengguna?>.broadcast();

  int _counter = 0;

  /// Simulasi koneksi gagal untuk pengujian deterministik di flutter test
  /// (Minggu 14). Tidak dipakai aplikasi produksi.
  bool gagalMuat = false;
  bool gagalTulis = false;

  void aturSimulasiGagal({bool? muat, bool? tulis}) {
    if (muat != null) gagalMuat = muat;
    if (tulis != null) gagalTulis = tulis;
  }

  void _cekGagal({bool tulis = false}) {
    if (tulis ? gagalTulis : gagalMuat) {
      throw Exception('Gagal memuat data (simulasi offline)');
    }
  }

  // --- Mode Lokal: mengganti isi memori dengan data yang tersimpan di browser.
  // Tidak mengubah perilaku widget test yang memakai LayananMemori polos.
  void gantiDaftarBuku(List<Book> daftar) {
    _buku
      ..clear()
      ..addAll(daftar);
    _bukuStream.add(List<Book>.from(_buku));
  }

  void gantiDaftarTransaksi(List<Transaction> daftar) {
    _transaksi
      ..clear()
      ..addAll(daftar);
    _counter = daftar.length;
    _transaksiStream.add(List<Transaction>.from(_transaksi));
  }

  List<Transaction> get semuaTransaksi => List<Transaction>.from(_transaksi);

  @override
  Future<void> simpanPenggunaSaatLogin({
    required String uid,
    required String email,
    String? namaLengkap,
    String peran = 'pegawai',
  }) async {
    _profil.putIfAbsent(
      uid,
      () => ProfilPengguna(
        idPengguna: uid,
        namaLengkap: namaLengkap?.trim().isNotEmpty == true
            ? namaLengkap!.trim()
            : 'Pengguna Simulasi',
        email: email,
        peran: peran,
        dibuatPada: DateTime.now(),
      ),
    );
    _profilStream.add(_profil[uid]);
  }

  @override
  Future<bool> penggunaAdalahAdmin(String uid) async =>
      _profil[uid]?.peran == 'admin';

  @override
  Stream<ProfilPengguna?> streamProfil(String uid) async* {
    yield _profil[uid];
    yield* _profilStream.stream;
  }

  @override
  Future<void> isiBukuAwalJikaKosong() async {
    if (_buku.isEmpty) _buku.addAll(mockBooks);
  }

  @override
  Stream<List<Book>> streamDaftarBuku() async* {
    _cekGagal();
    yield List<Book>.from(_buku);
    yield* _bukuStream.stream;
  }

  @override
  Future<List<Book>> ambilDaftarBuku() async {
    _cekGagal();
    return List<Book>.from(_buku);
  }

  @override
  Future<Book?> ambilBuku(String id) async {
    _cekGagal();
    return _buku.where((b) => b.id == id).firstOrNull;
  }

  @override
  Future<void> tambahBuku(Book book) async {
    _cekGagal(tulis: true);
    _buku.add(book);
    _bukuStream.add(List<Book>.from(_buku));
  }

  @override
  Future<void> ubahBuku(Book book) async {
    _cekGagal(tulis: true);
    final idx = _buku.indexWhere((b) => b.id == book.id);
    if (idx >= 0) _buku[idx] = book;
    _bukuStream.add(List<Book>.from(_buku));
  }

  @override
  Future<void> hapusBuku(String id) async {
    _cekGagal(tulis: true);
    _buku.removeWhere((b) => b.id == id);
    _bukuStream.add(List<Book>.from(_buku));
  }

  @override
  Future<void> kurangiStok(String bookId, int qty) async {
    _cekGagal(tulis: true);
    final idx = _buku.indexWhere((b) => b.id == bookId);
    if (idx >= 0) {
      _buku[idx] = _buku[idx].copyWith(stok: _buku[idx].stok - qty);
    }
    _bukuStream.add(List<Book>.from(_buku));
  }

  @override
  Future<String> tambahTransaksi(Transaction txn) async {
    _cekGagal(tulis: true);
    for (final item in txn.items) {
      final buku = await ambilBuku(item.bookId);
      if (buku == null) {
        throw StokTidakCukupException(
            'Buku "${item.judul}" tidak ditemukan di katalog');
      }
      if (buku.stok < item.qty) {
        throw StokTidakCukupException(
            'Stok "${item.judul}" tidak mencukupi (tersisa ${buku.stok})');
      }
    }
    _counter++;
    final id = 'TRX-MEM-${_counter.toString().padLeft(3, '0')}';
    _transaksi.add(Transaction(
      id: id,
      items: txn.items,
      total: txn.total,
      tanggal: DateTime.now(),
      status: txn.status,
      userId: txn.userId,
      metodePembayaran: txn.metodePembayaran,
      pemesanan: txn.pemesanan,
    ));
    _transaksiStream.add(List<Transaction>.from(_transaksi));
    return id;
  }

  @override
  Stream<List<Transaction>> streamTransaksiSaya(String uid) async* {
    _cekGagal();
    yield _transaksi.where((t) => t.userId == uid).toList();
    yield* _transaksiStream.stream.map(
      (semua) => semua.where((t) => t.userId == uid).toList(),
    );
  }

  @override
  Future<List<Transaction>> ambilTransaksiSaya(String uid) async {
    _cekGagal();
    return _transaksi.where((t) => t.userId == uid).toList();
  }

  @override
  Stream<List<Transaction>> streamSemuaTransaksi() async* {
    _cekGagal();
    yield List<Transaction>.from(_transaksi);
    yield* _transaksiStream.stream;
  }

  @override
  Future<void> ubahStatusTransaksi(
    String id,
    String status, {
    String? alasanPenolakan,
  }) async {
    _cekGagal(tulis: true);
    final indeks = _transaksi.indexWhere((t) => t.id == id);
    if (indeks < 0) return;
    _transaksi[indeks] = _transaksi[indeks].copyWith(
      status: status,
      alasanPenolakan: alasanPenolakan?.trim().isNotEmpty == true
          ? alasanPenolakan!.trim()
          : null,
    );
    _transaksiStream.add(List<Transaction>.from(_transaksi));
  }

  void tutup() {
    _bukuStream.close();
    _transaksiStream.close();
    _profilStream.close();
  }
}
