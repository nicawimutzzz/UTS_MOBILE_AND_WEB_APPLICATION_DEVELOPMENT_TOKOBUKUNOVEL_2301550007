import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Alur status pesanan yang dipakai diCheckout, Konfirmasi, dan Laporan.
const String statusMenunggu = 'menunggu';
const String statusDiproses = 'diproses';
const String statusDikirim = 'dikirim';
const String statusSelesai = 'selesai';

/// Status alternatif ketika admin menolak pesanan. Tidak termasuk
/// `daftarStatusPesanan` karena alurnya bukan tahap kelanjutan.
const String statusDitolak = 'ditolak';

const List<String> daftarStatusPesanan = [
  statusMenunggu,
  statusDiproses,
  statusDikirim,
  statusSelesai,
];

String labelStatusPesanan(String status) {
  switch (status) {
    case statusMenunggu:
      return 'Menunggu';
    case statusDiproses:
      return 'Diproses';
    case statusDikirim:
      return 'Dikirim';
    case statusSelesai:
      return 'Selesai';
    case statusDitolak:
      return 'Ditolak';
    default:
      return status.isEmpty ? 'Menunggu' : status;
  }
}

String deskripsiStatusPesanan(String status) {
  switch (status) {
    case statusMenunggu:
      return 'Pesanan diterima, menunggu diproses admin';
    case statusDiproses:
      return 'Pesanan sedang disiapkan';
    case statusDikirim:
      return 'Pesanan sedang dalam pengiriman';
    case statusSelesai:
      return 'Pesanan selesai diterima';
    case statusDitolak:
      return 'Pesanan ditolak admin. Lihat alasan di bawah.';
    default:
      return 'Status pesanan';
  }
}

int indeksStatusPesanan(String status) {
  final indeks = daftarStatusPesanan.indexOf(status);
  return indeks < 0 ? 0 : indeks;
}

Color warnaStatusPesanan(String status) {
  switch (status) {
    case statusMenunggu:
      return AppColors.warning;
    case statusDiproses:
      return AppColors.info;
    case statusDikirim:
      return const Color(0xFF7E57C2);
    case statusSelesai:
      return AppColors.success;
    case statusDitolak:
      return AppColors.error;
    default:
      return AppColors.textSecondary;
  }
}

Color latarStatusPesanan(String status) {
  switch (status) {
    case statusMenunggu:
      return AppColors.warningBg;
    case statusDiproses:
      return AppColors.infoBg;
    case statusDikirim:
      return const Color(0xFFF3E5F5);
    case statusSelesai:
      return AppColors.successBg;
    case statusDitolak:
      return AppColors.errorBg;
    default:
      return AppColors.background;
  }
}

/// Status berikutnya untuk tombol admin. Null berarti sudah selesai.
String? statusBerikutnya(String status) {
  if (status == statusDitolak) return null;
  final indeks = indeksStatusPesanan(status);
  if (indeks >= daftarStatusPesanan.length - 1) return null;
  return daftarStatusPesanan[indeks + 1];
}
