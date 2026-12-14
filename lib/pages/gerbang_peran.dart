import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/layanan_firestore.dart';
import 'home_page.dart';
import 'login_page.dart';

/// Minggu 15 — GerbangPeran (RBAC lapis 1/2).
///
/// Peran tidak hanya disembunyikan di UI: sebelum masuk, widget ini meminta
/// konfirmasi peran ke lapisan servis (`users/{uid}.peran`). Rules Firestore
/// adalah lapis ketiga yang memblokir akses langsung.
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
        // Fallback ke peran dari AuthProvider bila servis belum sempat
        // memuat dokumen (misalnya saat widget test memakai data lokal).
        final admin = snapshot.data ?? pengguna.isAdmin;
        return HomePage(bukaPanelAdmin: admin);
      },
    );
  }
}
