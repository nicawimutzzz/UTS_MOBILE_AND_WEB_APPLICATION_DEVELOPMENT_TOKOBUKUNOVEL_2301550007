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
      future: context.read<LayananTokoBuku>().penggunaAdalahAdmin(pengguna.id),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        // Peran tetap dibaca untuk keperluan audit/RBAC, tetapi tidak
        // memindahkan tab awal—tampilan dikembalikan seperti sebelum M14/M15.
        return const HomePage();
      },
    );
  }
}
