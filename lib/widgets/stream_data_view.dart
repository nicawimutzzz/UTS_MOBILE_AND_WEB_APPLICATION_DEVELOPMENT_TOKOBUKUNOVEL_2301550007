import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'empty_state.dart';

/// Minggu 10, Modul hal. 15 — satu tempat untuk TIGA keadaan StreamBuilder:
///   1. ConnectionState.waiting  -> indikator loading
///   2. snapshot.hasError        -> pesan ramah (Firestore belum aktif / Rules)
///   3. daftar kosong            -> KeadaanKosong
///   4. ada data                 -> [builder]
///
/// Dipakai bersama oleh Daftar Buku, Beranda, dan Laporan supaya perlakuan
/// error konsisten dan tidak ada halaman yang "berputar terus".
class StreamDataView<T> extends StatelessWidget {
  final Stream<T> stream;
  final bool Function(T data) isEmpty;
  final Widget Function(BuildContext context, T data) builder;
  final String judulKosong;
  final String subKosong;
  final IconData ikonKosong;

  const StreamDataView({
    super.key,
    required this.stream,
    required this.isEmpty,
    required this.builder,
    required this.judulKosong,
    required this.subKosong,
    this.ikonKosong = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<T>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _tampilanError(context, snapshot.error);
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data as T;
        if (isEmpty(data)) {
          return EmptyState(
            title: judulKosong,
            subtitle: subKosong,
            icon: ikonKosong,
          );
        }
        return builder(context, data);
      },
    );
  }

  Widget _tampilanError(BuildContext context, Object? error) {
    final pesan = error.toString();
    final belumAktif = pesan.contains('permission-denied') ||
        pesan.contains('PERMISSION_DENIED') ||
        pesan.contains('SERVICE_DISABLED') ||
        pesan.contains('unavailable') ||
        pesan.contains('NOT_FOUND');

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_outlined,
                size: 56, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text(
              belumAktif
                  ? 'Data cloud belum dapat dibaca'
                  : 'Gagal memuat data',
              style: AppTextStyles.h2,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              belumAktif
                  ? 'Pastikan Cloud Firestore sudah dibuat di Firebase Console '
                      '(Build > Firestore Database) dan Security Rules '
                      'request.auth != null sudah dipublikasikan, lalu muat ulang halaman.'
                  : 'Periksa koneksi internet lalu muat ulang halaman.',
              style: AppTextStyles.bodySecondary,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              pesan.length > 160 ? '${pesan.substring(0, 160)}…' : pesan,
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
