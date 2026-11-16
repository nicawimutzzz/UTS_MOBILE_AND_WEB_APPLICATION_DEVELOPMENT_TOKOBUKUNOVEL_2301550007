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
import 'services/layanan_firestore.dart';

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
  final layanan = LayananFirestore();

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
      );
      await layanan.isiBukuAwalJikaKosong();
    } catch (_) {
      // Firestore belum dibuat / Rules belum dipublikasikan: UI akan
      // menampilkan keadaan error yang ramah lewat StreamBuilder.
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
          create: (_) => AuthProvider(authRepository),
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
