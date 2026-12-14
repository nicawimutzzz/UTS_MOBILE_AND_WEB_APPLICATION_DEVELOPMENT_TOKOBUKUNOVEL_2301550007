import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/book_provider.dart';
import 'providers/report_provider.dart';
import 'providers/transaction_provider.dart';
import 'repositories/firebase/firebase_auth_repository.dart';
import 'repositories/firebase/firebase_book_repository.dart';
import 'repositories/firebase/firebase_transaction_repository.dart';
import 'repositories/local/mock_data.dart';
import 'services/layanan_firestore.dart';
import 'services/layanan_lokal.dart';
import 'utils/akun_admin.dart';
import 'utils/mode_aplikasi.dart';

/// Minggu 9: main menjadi async, Firebase diinisialisasi SEBELUM runApp.
/// Minggu 10: katalog & transaksi pindah dari memori ke Cloud Firestore.
/// Urutan wajib: ensureInitialized() -> await initializeApp() -> runApp().
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // --- Minggu 10: satu instance layanan dipakai bersama semua repository ---
  // UI tidak pernah memanggil FirebaseFirestore.instance langsung.
  //
  // Mode Lokal (17 Nov 2026): dipakai HANYA bila database Firestore benar-benar
  // belum ada (NOT_FOUND / SERVICE_DISABLED). Sejak database dibuat di Console,
  // `permission-denied` saat belum login BUKAN alasan untuk jatuh ke lokal —
  // itu justru tanda Rules aktif dan aplikasi harus menunggu pengguna masuk.
  // `?mode=lokal` memaksa lokal; `?mode=firestore` memaksa cloud.
  final mode = Uri.base.queryParameters['mode'];
  late final LayananTokoBuku layanan;

  if (mode == 'lokal') {
    layanan = await LayananLokal.buat();
    modeLokalAktif.value = true;
  } else if (mode == 'firestore') {
    layanan = LayananFirestore();
    modeLokalAktif.value = false;
  } else {
    final calon = LayananFirestore();
    try {
      await calon.ambilDaftarBuku().timeout(const Duration(seconds: 8));
      layanan = calon;
      modeLokalAktif.value = false;
    } catch (e) {
      final teks = e.toString().toLowerCase();
      final databaseAda = teks.contains('permission-denied') ||
          teks.contains('unauthenticated') ||
          teks.contains('failed-precondition');
      if (databaseAda) {
        // Database + Rules sudah aktif; StreamDataView akan menampilkan
        // pesan ramah sampai pengguna masuk, lalu data langsung tampil.
        layanan = calon;
        modeLokalAktif.value = false;
      } else {
        layanan = await LayananLokal.buat();
        modeLokalAktif.value = true;
      }
    }
  }

  // Saat pengguna daftar / masuk / sesinya dipulihkan setelah refresh,
  // pastikan dokumen `users/{uid}` ada dan collection `books` ter-seed.
  // Diletakkan di sini supaya AuthRepository tetap murni (widget test aman).
  fb.FirebaseAuth.instance.authStateChanges().listen((pengguna) async {
    if (pengguna == null) return;
    try {
      await layanan.simpanPenggunaSaatLogin(
        uid: pengguna.uid,
        email: pengguna.email ?? '',
        namaLengkap: pengguna.displayName,
        peran: emailAdalahAdmin(pengguna.email ?? '') ? 'admin' : 'pegawai',
      );
      // Hanya admin (atau mode lokal) yang boleh mengisi katalog. Pelanggan
      // cukup membaca koleksi `books`; aturan Firestore juga membatasi tulis.
      if (emailAdalahAdmin(pengguna.email ?? '') || layanan is LayananLokal) {
        await layanan.isiBukuAwalJikaKosong();
        // Lengkapi katalog B016–B024 hanya jika belum ada. Buku buatan admin
        // tidak akan ditimpa karena pengecekan memakai ID dokumen.
        final yangAda = await layanan.ambilDaftarBuku();
        final idAda = yangAda.map((b) => b.id).toSet();
        for (final buku in katalogTambahan) {
          if (!idAda.contains(buku.id)) await layanan.tambahBuku(buku);
        }
      }
      // Mode Lokal saja: isi 3 transaksi contoh agar halaman Laporan/Riwayat
      // tidak kosong saat pertama kali dipakai. Tidak menyentuh Firestore.
      if (layanan is LayananLokal) {
        await layanan.isiTransaksiContohJikaKosong(pengguna.uid);
      }
    } catch (_) {
      // Hanya relevan pada mode Firestore: bila database/Rules belum siap,
      // StreamDataView menampilkan pesan ramah. Mode Lokal tidak masuk sini.
    }
  });

  final authRepository = FirebaseAuthRepository();
  final bookRepository = FirebaseBookRepository(layanan: layanan);
  final transactionRepository = FirebaseTransactionRepository(
    layanan: layanan,
    uidSaatIni: () => fb.FirebaseAuth.instance.currentUser?.uid ?? '',
  );

  runApp(
    MultiProvider(
      providers: [
        // Kontrak layanan data — widget test menggantinya dengan LayananMemori.
        Provider<LayananTokoBuku>.value(value: layanan),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authRepository, layanan: layanan),
        ),
        ChangeNotifierProvider(
          create: (_) => BookProvider(bookRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => TransactionProvider(transactionRepository, bookRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => ReportProvider(transactionRepository),
        ),
      ],
      child: const TokoBukuNovelApp(),
    ),
  );
}
