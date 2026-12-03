import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tokobukunovel/app.dart';
import 'package:tokobukunovel/models/book.dart';
import 'package:tokobukunovel/models/transaction.dart';
import 'package:tokobukunovel/models/transaction_item.dart';
import 'package:tokobukunovel/pages/checkout_page.dart';
import 'package:tokobukunovel/pages/login_page.dart';
import 'package:tokobukunovel/providers/auth_provider.dart';
import 'package:tokobukunovel/providers/book_provider.dart';
import 'package:tokobukunovel/providers/report_provider.dart';
import 'package:tokobukunovel/providers/transaction_provider.dart';
import 'package:tokobukunovel/repositories/local/local_auth_repository.dart';
import 'package:tokobukunovel/repositories/local/local_book_repository.dart';
import 'package:tokobukunovel/repositories/local/local_transaction_repository.dart';
import 'package:tokobukunovel/services/layanan_firestore.dart';
import 'package:tokobukunovel/utils/auth_errors.dart';
import 'package:tokobukunovel/utils/metode_pembayaran.dart';
import 'package:tokobukunovel/utils/ringkasan.dart';
import 'package:tokobukunovel/utils/status_pesanan.dart';
import 'package:tokobukunovel/utils/validators.dart';

/// Minggu 9, hal. 23: test memakai `halamanAwal` supaya tidak membuka
/// auth gate yang bergantung pada Firebase.initializeApp().
/// Minggu 10, hal. 9 & 18: `LayananMemori` disuntikkan, sehingga halaman
/// yang memakai StreamBuilder tetap dapat diuji TANPA koneksi Firebase.
Widget _bangunAplikasi() {
  final authRepo = LocalAuthRepository();
  final bookRepo = LocalBookRepository();
  final txRepo = LocalTransactionRepository();

  return MultiProvider(
    providers: [
      Provider<LayananTokoBuku>(create: (_) => LayananMemori()),
      ChangeNotifierProvider(create: (_) => AuthProvider(authRepo)),
      ChangeNotifierProvider(create: (_) => BookProvider(bookRepo)),
      ChangeNotifierProvider(
          create: (_) => TransactionProvider(txRepo, bookRepo)),
      ChangeNotifierProvider(create: (_) => ReportProvider(txRepo)),
    ],
    child: const TokoBukuNovelApp(halamanAwal: LoginPage()),
  );
}

Widget _bangunCheckout() {
  final bookRepo = LocalBookRepository();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider(LocalAuthRepository())),
      ChangeNotifierProvider(
          create: (_) => TransactionProvider(LocalTransactionRepository(), bookRepo)),
    ],
    child: const MaterialApp(home: CheckoutPage()),
  );
}

void main() {
  testWidgets('Halaman login menampilkan form email dan password',
      (WidgetTester tester) async {
    await tester.pumpWidget(_bangunAplikasi());
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsWidgets);
    expect(find.byType(TextField), findsNWidgets(2));
  });

  testWidgets('Halaman login tidak menampilkan akun dan password uji', (tester) async {
    await tester.pumpWidget(_bangunAplikasi());
    await tester.pumpAndSettle();

    expect(find.textContaining('annisa@toko.com'), findsNothing);
    expect(find.textContaining('admin@toko.com'), findsNothing);
    expect(find.textContaining('123456'), findsNothing);
  });

  testWidgets('Tombol Masuk tersedia dan aktif', (tester) async {
    await tester.pumpWidget(_bangunAplikasi());
    await tester.pumpAndSettle();

    final tombol = find.widgetWithText(ElevatedButton, 'Masuk');
    expect(tombol, findsOneWidget);
    expect(tester.widget<ElevatedButton>(tombol).onPressed, isNotNull);
  });

  // Latihan 4: pesan kesalahan tidak boleh membocorkan email terdaftar.
  group('pesanKesalahanAuth', () {
    test('email tak dikenal dan password salah diberi pesan sama', () {
      expect(pesanKesalahanAuth('user-not-found'), 'Email atau password salah');
      expect(pesanKesalahanAuth('wrong-password'), 'Email atau password salah');
      expect(
          pesanKesalahanAuth('invalid-credential'), 'Email atau password salah');
    });

    test('kode utama modul diterjemahkan dengan benar', () {
      expect(pesanKesalahanAuth('invalid-email'), 'Format email belum benar');
      expect(pesanKesalahanAuth('email-already-in-use'),
          'Email sudah terdaftar. Silakan masuk.');
      expect(pesanKesalahanAuth('weak-password'),
          'Password terlalu lemah, minimal 6 karakter');
      expect(pesanKesalahanAuth('network-request-failed'),
          'Tidak dapat terhubung. Periksa koneksi internet.');
      expect(pesanKesalahanAuth('operation-not-allowed'),
          'Login email/password belum diaktifkan');
    });
  });

  // ------------------------------------------------------------------
  // Minggu 10 — Latihan 1 s.d. 4: pemetaan 3 collection, denormalisasi,
  // aturan bisnis "cegah stok tidak cukup", dan isolasi antar akun.
  // Seluruhnya memakai LayananMemori, tanpa Firebase sama sekali.
  // ------------------------------------------------------------------
  group('Minggu 10 — model dokumen Firestore', () {
    test('Book.toMap/fromMap bolak-balik tanpa kehilangan field', () {
      const buku = Book(
        id: 'B001',
        judul: 'Bumi Manusia',
        penulis: 'Pramoedya Ananta Toer',
        kategori: 'Sejarah',
        harga: 85000,
        stok: 12,
        deskripsi: 'Novel pertama tetralogi Buru.',
      );
      final hasil = Book.fromMap(buku.toMap(), 'B001');
      expect(hasil.id, 'B001');
      expect(hasil.judul, 'Bumi Manusia');
      expect(hasil.harga, 85000);
      expect(hasil.stok, 12);
      expect(hasil.toMap()['status'], 'tersedia');
    });

    test('denormalisasi: judul & harga tersimpan di dalam items transaksi', () {
      const item = TransactionItem(
        bookId: 'B001',
        judul: 'Bumi Manusia',
        qty: 2,
        harga: 85000,
      );
      final map = item.toMap();
      expect(map['judul_buku'], 'Bumi Manusia');
      expect(map['harga_saat_transaksi'], 85000);
      expect(map['subtotal'], 170000);

      final kembali = TransactionItem.fromMap(map);
      expect(kembali.judul, 'Bumi Manusia');
      expect(kembali.subtotal, 170000);
    });

    test('Transaction.toMap/fromMap membaca tanggal ISO tanpa Timestamp', () {
      final txn = Transaction(
        id: 'TRX001',
        items: const [
          TransactionItem(
              bookId: 'B001', judul: 'Bumi Manusia', qty: 1, harga: 85000)
        ],
        total: 85000,
        tanggal: DateTime(2026, 11, 16, 10, 30),
        status: 'selesai',
        userId: 'uid-annisa',
      );
      final kembali = Transaction.fromMap(txn.toMap(), 'doc-abc');
      expect(kembali.id, 'TRX001');
      expect(kembali.userId, 'uid-annisa');
      expect(kembali.total, 85000);
      expect(kembali.tanggal.year, 2026);
      expect(kembali.tanggal.month, 11);
      expect(kembali.tanggal.day, 16);
    });
  });

  group('Minggu 10 — LayananMemori (aturan bisnis & isolasi)', () {
    late LayananMemori layanan;

    setUp(() => layanan = LayananMemori());
    tearDown(() => layanan.tutup());

    Transaction buatTxn(String uid, String bookId, int qty) => Transaction(
          id: '',
          items: [
            TransactionItem(
                bookId: bookId, judul: 'Bumi Manusia', qty: qty, harga: 85000)
          ],
          total: qty * 85000,
          tanggal: DateTime(2026, 11, 16),
          status: 'selesai',
          userId: uid,
        );

    test('auto-seed: collection books berisi 15 judul awal', () async {
      await layanan.isiBukuAwalJikaKosong();
      final daftar = await layanan.ambilDaftarBuku();
      expect(daftar.length, 15);
      expect(daftar.first.id, 'B001');
    });

    test('transaksi valid menambah dokumen & stream mengemit data', () async {
      await layanan.isiBukuAwalJikaKosong();
      final id = await layanan.tambahTransaksi(buatTxn('uid-a', 'B001', 2));
      expect(id, isNotEmpty);

      final semua = await layanan.ambilTransaksiSaya('uid-a');
      expect(semua.length, 1);
      expect(semua.first.items.first.judul, 'Bumi Manusia');
      expect(await layanan.streamTransaksiSaya('uid-a').first, hasLength(1));
    });

    test('aturan bisnis: stok tidak cukup ditolak, dokumen tak bertambah',
        () async {
      await layanan.isiBukuAwalJikaKosong();
      // B006 Filosofi Kopi stok = 0
      expect(
        () => layanan.tambahTransaksi(buatTxn('uid-a', 'B006', 1)),
        throwsA(isA<StokTidakCukupException>()),
      );
      expect(await layanan.ambilTransaksiSaya('uid-a'), isEmpty);

      // B005 Surat Kecil untuk Tuhan stok = 3, diminta 5
      expect(
        () => layanan.tambahTransaksi(buatTxn('uid-a', 'B005', 5)),
        throwsA(isA<StokTidakCukupException>()),
      );
      expect(await layanan.ambilTransaksiSaya('uid-a'), isEmpty);
    });

    test('isolasi antar akun: uid lain tidak melihat transaksi uid-a',
        () async {
      await layanan.isiBukuAwalJikaKosong();
      await layanan.tambahTransaksi(buatTxn('uid-a', 'B001', 1));
      await layanan.tambahTransaksi(buatTxn('uid-b', 'B002', 1));

      expect(await layanan.ambilTransaksiSaya('uid-a'), hasLength(1));
      expect(await layanan.ambilTransaksiSaya('uid-b'), hasLength(1));
      expect(await layanan.ambilTransaksiSaya('uid-c'), isEmpty);
      expect((await layanan.streamTransaksiSaya('uid-b').first).first.userId,
          'uid-b');
    });

    test('profil users/{uid} tersimpan tanpa field password', () async {
      await layanan.simpanPenggunaSaatLogin(
        uid: 'uid-a',
        email: 'annisa@toko.com',
        namaLengkap: 'Annisa Simulasi',
      );
      final profil =
          await layanan.streamProfil('uid-a').firstWhere((p) => p != null);
      expect(profil!.namaLengkap, 'Annisa Simulasi');
      expect(profil.toMap().containsKey('password'), isFalse);
    });
  });

  group('Minggu 10 — ringkasan & filter di sisi Dart', () {
    List<Transaction> contoh() => [
          Transaction(
            id: 'T1',
            items: const [
              TransactionItem(
                  bookId: 'B001', judul: 'Bumi Manusia', qty: 2, harga: 85000)
            ],
            total: 170000,
            tanggal: DateTime(2026, 11, 16),
            status: 'selesai',
            userId: 'u1',
          ),
          Transaction(
            id: 'T2',
            items: const [
              TransactionItem(
                  bookId: 'B002', judul: 'Laskar Pelangi', qty: 1, harga: 65000)
            ],
            total: 65000,
            tanggal: DateTime(2026, 10, 1),
            status: 'selesai',
            userId: 'u1',
          ),
        ];

    test('ringkasan menjumlahkan pendapatan & buku terjual', () {
      final r = hitungRingkasan(contoh());
      expect(r['totalPendapatan'], 235000);
      expect(r['jumlahTransaksi'], 2);
      expect(r['totalBukuTerjual'], 3);
    });

    test('filter tanggal & urutan terbaru dilakukan di Dart', () {
      final hasil = filterTanggal(
        contoh(),
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 30),
      );
      expect(hasil.length, 1);
      expect(hasil.first.id, 'T1');
    });

    test('transaksiHariIni hanya menghitung tanggal yang sama', () {
      final hasil = transaksiHariIni(contoh(), DateTime(2026, 11, 16));
      expect(hasil.length, 1);
      expect(hasil.first.total, 170000);
    });
  });

  group('Status pesanan & metode pembayaran', () {
    test('dokumen Firestore menyimpan status dan metode pembayaran', () {
      final txn = Transaction(
        id: 'T-STATUS',
        items: const [
          TransactionItem(
              bookId: 'B001', judul: 'Bumi Manusia', qty: 1, harga: 85000)
        ],
        total: 85000,
        tanggal: DateTime(2026, 11, 30),
        status: statusMenunggu,
        userId: 'u1',
        metodePembayaran: bayarQris,
      );
      final peta = txn.toMap();
      expect(peta['status'], statusMenunggu);
      expect(peta['metode_pembayaran'], bayarQris);

      final hasilBaca = Transaction.fromMap(peta, 'T-STATUS');
      expect(hasilBaca.status, statusMenunggu);
      expect(hasilBaca.metodePembayaran, bayarQris);
    });

    test('status berikutnya mengikuti alur menunggu → selesai', () {
      expect(statusBerikutnya(statusMenunggu), statusDiproses);
      expect(statusBerikutnya(statusDiproses), statusDikirim);
      expect(statusBerikutnya(statusDikirim), statusSelesai);
      expect(statusBerikutnya(statusSelesai), isNull);
    });
  });

  group('validasi identitas checkout', () {
    test('nomor HP wajib minimal 9 angka', () {
      expect(validateTelepon(''), 'No. HP / WhatsApp tidak boleh kosong');
      expect(validateTelepon('12345'),
          'No. HP minimal 9 angka (saat ini 5)');
      expect(validateTelepon('0812345678'), isNull);
      expect(validateTelepon('+62 812-3456-7890'), isNull);
      expect(validateTelepon('08123abc45'),
          'No. HP hanya boleh angka, +, spasi, dan tanda hubung');
    });

    test('kode pos harus tepat 5 angka', () {
      expect(validateKodePos(''), 'Kode pos tidak boleh kosong');
      expect(validateKodePos('123'), 'Kode pos harus 5 angka, contoh: 40132');
      expect(validateKodePos('40132'), isNull);
    });

    test('nama, alamat, dan kota memiliki syarat minimal', () {
      expect(validateNamaPenerima(''), 'Nama penerima tidak boleh kosong');
      expect(validateNamaPenerima('An'), 'Nama penerima minimal 3 karakter');
      expect(validateNamaPenerima('Annisa'), isNull);
      expect(validateAlamat('Jl. A'),
          'Alamat terlalu singkat (minimal 10 karakter)');
      expect(validateAlamat('Jl. Mawar No. 12'), isNull);
      expect(validateKota('B'), 'Nama kota minimal 2 karakter');
      expect(validateKota('Bandung'), isNull);
    });
  });

  testWidgets('Checkout menunjukkan tanda merah sebelum tombol ditekan',
      (tester) async {
    await tester.pumpWidget(_bangunCheckout());
    await tester.pumpAndSettle();

    final telepon = find.byType(TextFormField).at(1);
    expect(telepon, findsOneWidget);

    // Error langsung muncul tanpa menyentuh field atau menekan tombol.
    expect(find.text('No. HP / WhatsApp tidak boleh kosong'), findsOneWidget);
    expect(find.textContaining('Lengkapi data ini sebelum checkout'),
        findsOneWidget);
    expect(find.textContaining('Field bertanda * wajib diisi'), findsOneWidget);

    await tester.enterText(telepon, '12345');
    await tester.pumpAndSettle();

    expect(
        find.text('No. HP minimal 9 angka (saat ini 5)'), findsOneWidget);
    expect(find.textContaining('Lengkapi data ini sebelum checkout'),
        findsOneWidget);

    await tester.enterText(telepon, '0812345678');
    await tester.pumpAndSettle();
    expect(find.text('No. HP minimal 9 angka (saat ini 5)'), findsNothing);
  });
}
