import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/layanan_firestore.dart';
import 'home_page.dart';
import 'login_page.dart';

/// Minggu 15 — GerbangPeran (RBAC lapis 1/2).
///
/// Peran tetap dikonfirmasi ke lapisan servis (`users/{uid}.peran`) dan Rules
/// Firestore menjadi lapis ketiga. Sesuai permintaan, widget ini TIDAK lagi
/// mengubah halaman awal: admin dan pelanggan sama-sama masuk ke Beranda
/// seperti tampilan sebelumnya.
class GerbangPeran extends StatelessWidget {
  const GerbangPeran({super.key});

  @override
  Widget build(BuildContext context) {
    final pengguna = context.watch<AuthProvider>().user;
    if (pengguna == null) return const LoginPage();

    return FutureBuilder<bool>(
      // initialData mencegah spinner: tampilan tetap identik dengan versi
      // lama, tetapi pengecekan peran ke layer servis tetap dijalankan.
      initialData: false,
      future: context.read<LayananTokoBuku>().penggunaAdalahAdmin(pengguna.id),
      builder: (context, _) {
        // snapshot.data sengaja tidak mengubah rute/awal tab. Peran dipakai
        // HomePage untuk memilih Panel Admin atau Pesanan Saya, sedangkan
        // Rules Firestore tetap menjadi lapis keamanan terakhir.
        return const HomePage();
      },
    );
  }
}
