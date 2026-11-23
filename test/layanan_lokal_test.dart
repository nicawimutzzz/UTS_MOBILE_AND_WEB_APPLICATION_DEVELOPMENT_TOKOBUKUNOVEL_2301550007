import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tokobukunovel/models/book.dart';
import 'package:tokobukunovel/models/checkout_info.dart';
import 'package:tokobukunovel/models/transaction.dart';
import 'package:tokobukunovel/services/layanan_lokal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('Mode Lokal: 15 produk contoh tersedia tanpa Firestore', () async {
    final layanan = await LayananLokal.buat();
    final daftar = await layanan.ambilDaftarBuku();
    expect(daftar.length, 15);
  });

  test('Mode Lokal: Tambah Buku tersimpan dan tetap ada setelah dimuat ulang', () async {
    final pertama = await LayananLokal.buat();
    await pertama.tambahBuku(const Book(
      id: 'B016',
      judul: 'Buku Uji Tambah',
      penulis: 'Annisa',
      kategori: 'Novel',
      harga: 75000,
      stok: 4,
    ));

    // Simulasikan refresh halaman: instance baru membaca penyimpanan yang sama.
    final setelahRefresh = await LayananLokal.buat();
    final daftar = await setelahRefresh.ambilDaftarBuku();
    expect(daftar.length, 16);
    expect(daftar.any((b) => b.judul == 'Buku Uji Tambah' && b.id == 'B016'), isTrue);

    final buku = await setelahRefresh.ambilBuku('B016');
    expect(buku?.harga, 75000);
    expect(buku?.stok, 4);
  });

  test('Checkout: nama & alamat ikut tersimpan di transaksi (JSON & Firestore map)', () async {
    const info = CheckoutInfo(
      nama: 'Annisa Asti',
      telepon: '081234567890',
      alamat: 'Jl. Melati No. 12',
      kota: 'Bandung',
      kodePos: '40132',
      catatan: 'Datang siang',
    );
    final txn = Transaction(
      id: 'TRX-1',
      items: const [],
      total: 85000,
      tanggal: DateTime(2026, 11, 17, 10),
      status: 'selesai',
      userId: 'uid-uji',
      pemesanan: info,
    );

    final dariJson = Transaction.fromJson(txn.toJson());
    final dariMap = Transaction.fromMap(txn.toMap(), 'doc-1');
    expect(dariJson.pemesanan?.nama, 'Annisa Asti');
    expect(dariJson.pemesanan?.alamatLengkap,
        'Jl. Melati No. 12, Bandung, 40132');
    expect(dariMap.pemesanan?.telepon, '081234567890');
    expect(dariMap.pemesanan?.kodePos, '40132');
  });

  test('Mode Lokal: riwayat transaksi contoh terisi per akun dan awet setelah refresh', () async {
    final layanan = await LayananLokal.buat();
    await layanan.isiTransaksiContohJikaKosong('uid-uji');
    await layanan.isiTransaksiContohJikaKosong('uid-uji'); // idempoten

    final setelahRefresh = await LayananLokal.buat();
    final riwayat = await setelahRefresh.ambilTransaksiSaya('uid-uji');
    expect(riwayat.length, 3);
    expect(riwayat.first.total, greaterThan(0));
    expect((await setelahRefresh.ambilTransaksiSaya('uid-lain')).isEmpty, isTrue);
  });

  test('Mode Lokal: stream daftar buku meng emit buku yang baru ditambahkan', () async {
    final layanan = await LayananLokal.buat();
    final emitter = layanan.streamDaftarBuku().firstWhere(
          (daftar) => daftar.any((b) => b.judul == 'Buku Stream'),
        );
    await layanan.tambahBuku(const Book(
      id: 'B017',
      judul: 'Buku Stream',
      penulis: 'Annisa',
      kategori: 'Novel',
      harga: 50000,
      stok: 2,
    ));
    final daftar = await emitter.timeout(const Duration(seconds: 2));
    expect(daftar.any((b) => b.judul == 'Buku Stream'), isTrue);
  });
}
