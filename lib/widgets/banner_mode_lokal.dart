import 'package:flutter/material.dart';

import '../utils/mode_aplikasi.dart';

/// Pita kuning di atas halaman utama: penanda jujur bahwa data berasal dari
/// penyimpanan lokal browser, BUKAN dari Cloud Firestore.
class BannerModeLokal extends StatelessWidget {
  const BannerModeLokal({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: modeLokalAktif,
      builder: (context, aktif, _) {
        if (!aktif) return const SizedBox.shrink();
        return Container(
          width: double.infinity,
          color: const Color(0xFFFFF3CD),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: const Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: Color(0xFF8A6D00)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mode Lokal: 15 produk contoh siap dipakai, Tambah Buku & Transaksi berjalan. '
                  'Data tersimpan di browser ini, BUKAN di Cloud Firestore.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B5200)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
