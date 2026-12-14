import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tokobukunovel/models/book.dart';
import 'package:tokobukunovel/models/transaction.dart';
import 'package:tokobukunovel/models/transaction_item.dart';
import 'package:tokobukunovel/services/layanan_firestore.dart';
import 'package:tokobukunovel/utils/metode_pembayaran.dart';
import 'package:tokobukunovel/utils/metrik_bisnis.dart';
import 'package:tokobukunovel/utils/status_pesanan.dart';
import 'package:tokobukunovel/utils/validators.dart';
import 'package:tokobukunovel/widgets/stream_data_view.dart';

Transaction _txn({
  required String id,
  required String status,
  String? alasan,
  List<TransactionItem>? items,
}) {
  return Transaction(
    id: id,
    items: items ??
        [
          const TransactionItem(
              bookId: 'B001', judul: 'Bumi Manusia', qty: 1, harga: 85000)
        ],
    total: 85000,
    tanggal: DateTime(2026, 12, 3),
    status: status,
    userId: 'uid-1',
    metodePembayaran: bayarQris,
    alasanPenolakan: alasan,
  );
}

void main() {
  group('M14 — delapan test case, empat kondisi uji', () {
    test('TC-01 input benar: email valid diterima', () {
      expect(validateEmail('annisa@toko.com'), isNull);
    });

    test('TC-02 input salah: password pendek ditolak terukur', () {
      expect(validatePassword('123'), 'Kata sandi minimal 6 karakter');
    });

    test('TC-03 form kosong: telepon, alamat, kode pos semua bertanda', () {
      expect(validateTelepon(''), isNotNull);
      expect(validateAlamat(''), isNotNull);
      expect(validateKodePos(''), isNotNull);
    });

    test('TC-04 CRUD buku: tambah, ubah, hapus di LayananMemori', () async {
      final layanan = LayananMemori();
      const buku = Book(
          id: 'B900',
          judul: 'Novel Uji',
          penulis: 'Uji',
          kategori: 'Fiksi',
          harga: 10000,
          stok: 4);
      await layanan.tambahBuku(buku);
      await layanan.ubahBuku(buku.copyWith(stok: 2));
      expect((await layanan.ambilBuku('B900'))!.stok, 2);
      await layanan.hapusBuku('B900');
      expect(await layanan.ambilBuku('B900'), isNull);
      layanan.tutup();
    });

    test('TC-05 stok tidak cukup ditolak sebelum dokumen dibuat', () async {
      final layanan = LayananMemori();
      expect(
        layanan.tambahTransaksi(_txn(
          id: 'T-1',
          status: statusMenunggu,
          items: [
            const TransactionItem(
                bookId: 'B001', judul: 'Bumi Manusia', qty: 999, harga: 85000)
          ],
        )),
        throwsA(isA<StokTidakCukupException>()),
      );
      layanan.tutup();
    });

    test('TC-06 data kosong: pencarian tak cocok menghasilkan list kosong', () {
      final buku = [
        const Book(
            id: 'B001',
            judul: 'Bumi Manusia',
            penulis: 'Pramoedya',
            kategori: 'Fiksi',
            harga: 85000,
            stok: 12),
      ];
      expect(buku.where((b) => b.judul.contains('xyz')).toList(), isEmpty);
    });

    test('TC-07 koneksi gagal: stream daftar buku menghasilkan error', () async {
      final layanan = LayananMemori()..gagalMuat = true;
      await expectLater(layanan.streamDaftarBuku(), emitsError(isNotNull));
      layanan.tutup();
    });

    test('TC-08 putus saat tulis: tambah buku gagal dan tidak tersimpan',
        () async {
      final layanan = LayananMemori()..gagalTulis = true;
      expect(
        layanan.tambahBuku(const Book(
            id: 'B901',
            judul: 'Gagal',
            penulis: 'Uji',
            kategori: 'Fiksi',
            harga: 1000,
            stok: 1)),
        throwsException,
      );
      expect(await layanan.ambilDaftarBuku().catchError((_) => <Book>[]),
          isNotEmpty);
      layanan.tutup();
    });
  });

  group('M14 — simulasi offline dan pemulihan', () {
    test('gagalMuat membuat ambilDaftarBuku melempar galat', () async {
      final layanan = LayananMemori()..gagalMuat = true;
      expect(layanan.ambilDaftarBuku(), throwsException);
      layanan.tutup();
    });

    test('aturSimulasiGagal(muat: false) memulihkan pembacaan', () async {
      final layanan = LayananMemori()..gagalMuat = true;
      layanan.aturSimulasiGagal(muat: false);
      expect((await layanan.ambilDaftarBuku()).isNotEmpty, isTrue);
      layanan.tutup();
    });

    test('koneksi pulih: stream baru mengemit data setelah retry', () async {
      final layanan = LayananMemori()..gagalMuat = true;
      await expectLater(layanan.streamDaftarBuku(), emitsError(isNotNull));
      layanan.aturSimulasiGagal(muat: false);
      await expectLater(layanan.streamDaftarBuku(), emits(isNotEmpty));
      layanan.tutup();
    });

    test('gagalTulis menghalangi checkout', () async {
      final layanan = LayananMemori()..gagalTulis = true;
      expect(layanan.tambahTransaksi(_txn(id: 'T-2', status: statusMenunggu)),
          throwsException);
      layanan.tutup();
    });

    testWidgets('tampilan error sesuai versi lama dan pulih saat stream dibuat ulang',
        (tester) async {
      final layanan = LayananMemori()..gagalMuat = true;

      Widget tampilan(Stream<List<Book>> stream) => MaterialApp(
            home: Scaffold(
              body: StreamDataView<List<Book>>(
                stream: stream,
                isEmpty: (data) => data.isEmpty,
                builder: (_, data) => Text('Ada ${data.length} buku'),
                judulKosong: 'Belum ada buku',
                subKosong: 'Kosong',
              ),
            ),
          );

      // Sesuai permintaan, tampilan error dikembalikan ke versi sebelum
      // M14/M15: pesan ramah tanpa tombol Coba Lagi.
      await tester.pumpWidget(tampilan(layanan.streamDaftarBuku()));
      await tester.pumpAndSettle();
      expect(find.text('Gagal memuat data'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsNothing);

      layanan.aturSimulasiGagal(muat: false);
      await tester.pumpWidget(tampilan(layanan.streamDaftarBuku()));
      await tester.pumpAndSettle();
      expect(find.textContaining('Ada '), findsOneWidget);
      layanan.tutup();
    });
  });

  group('M15 — RBAC three layers & anti-escalation', () {
    test('pelanggan tidak dikenali sebagai admin', () async {
      final layanan = LayananMemori();
      await layanan.simpanPenggunaSaatLogin(
          uid: 'u1', email: 'annisa@toko.com');
      expect(await layanan.penggunaAdalahAdmin('u1'), isFalse);
      layanan.tutup();
    });

    test('peran admin dari users/{uid} dikenali layer servis', () async {
      final layanan = LayananMemori();
      await layanan.simpanPenggunaSaatLogin(
          uid: 'u2', email: 'admin@toko.com', peran: 'admin');
      expect(await layanan.penggunaAdalahAdmin('u2'), isTrue);
      layanan.tutup();
    });

    test('Rules membatasi pembuatan akun hanya sebagai pegawai/pelanggan', () {
      final teks = File('firestore.rules').readAsStringSync();
      expect(teks, contains("peran in ['pegawai', 'pelanggan']"));
    });

    test('Rules membaca peran dari dokumen users/{uid}', () {
      final teks = File('firestore.rules').readAsStringSync();
      expect(teks, contains(r'/documents/users/$(request.auth.uid)'));
      expect(teks, contains("data.peran == 'admin'"));
    });
  });

  group('M15 — tolak pesanan dengan alasan', () {
    test('pesanan ditolak tidak punya status berikutnya', () {
      expect(statusBerikutnya(statusDitolak), isNull);
    });

    test('label status ditolak terbaca jelas', () {
      expect(labelStatusPesanan(statusDitolak), 'Ditolak');
    });

    test('alasan penolakan ikut tersimpan di dokumen Firestore', () {
      final peta = _txn(id: 'T-3', status: statusDitolak, alasan: 'Stok habis')
          .toMap();
      expect(peta['alasan_penolakan'], 'Stok habis');
      final baca = Transaction.fromMap(peta, 'T-3');
      expect(baca.alasanPenolakan, 'Stok habis');
    });

    test('copyWith mempertahankan alasan saat status berubah', () {
      final asli = _txn(id: 'T-4', status: statusMenunggu);
      final ubah = asli.copyWith(
          status: statusDitolak, alasanPenolakan: 'Alamat tidak jelas');
      expect(ubah.status, statusDitolak);
      expect(ubah.alasanPenolakan, 'Alamat tidak jelas');
    });
  });

  group('M15 — KPI bisnis & utilisasi', () {
    final buku = [
      const Book(
          id: 'B001',
          judul: 'Bumi Manusia',
          penulis: 'Pramoedya',
          kategori: 'Fiksi',
          harga: 85000,
          stok: 12),
      const Book(
          id: 'B002',
          judul: 'Cinta Dalam Ikatan',
          penulis: 'Uji',
          kategori: 'Romansa',
          harga: 60000,
          stok: 2),
    ];

    test('total pesanan dihitung dari seluruh transaksi', () {
      final m = hitungMetrikBisnis(
          transaksi: [
            _txn(id: 'a', status: statusMenunggu),
            _txn(id: 'b', status: statusSelesai),
          ],
          buku: buku);
      expect(m.totalPesanan, 2);
    });

    test('perlu keputusan menghitung status menunggu', () {
      final m = hitungMetrikBisnis(
          transaksi: [
            _txn(id: 'a', status: statusMenunggu),
            _txn(id: 'b', status: statusSelesai),
          ],
          buku: buku);
      expect(m.perluKeputusan, 1);
    });

    test('tingkat persetujuan mengabaikan yang ditolak', () {
      final m = hitungMetrikBisnis(
          transaksi: [
            _txn(id: 'a', status: statusSelesai),
            _txn(id: 'b', status: statusDitolak, alasan: 'Stok habis'),
          ],
          buku: buku);
      expect(m.tingkatPersetujuan, 50.0);
    });

    test('utilisasi per kategori terurut dari yang terlaris', () {
      final m = hitungMetrikBisnis(
          transaksi: [
            _txn(
                id: 'a',
                status: statusSelesai,
                items: [
                  const TransactionItem(
                      bookId: 'B001',
                      judul: 'Bumi Manusia',
                      qty: 2,
                      harga: 85000),
                  const TransactionItem(
                      bookId: 'B002',
                      judul: 'Cinta Dalam Ikatan',
                      qty: 1,
                      harga: 60000),
                ]),
          ],
          buku: buku);
      expect(m.penjualanPerKategori.first.key, 'Fiksi');
      expect(m.penjualanPerKategori.first.value, 2);
    });

    test('buku terlaris membatasi tiga judul teratas', () {
      final m = hitungMetrikBisnis(
          transaksi: [
            _txn(
                id: 'a',
                status: statusSelesai,
                items: [
                  const TransactionItem(
                      bookId: 'B001',
                      judul: 'Bumi Manusia',
                      qty: 3,
                      harga: 85000),
                ]),
          ],
          buku: buku);
      expect(m.bukuTerlaris.length, 1);
      expect(m.bukuTerlaris.first.value, 3);
    });
  });
}
