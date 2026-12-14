import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/status_pesanan.dart';

/// Timeline empat tahap: Menunggu → Diproses → Dikirim → Selesai.
/// Dipakai di halaman Konfirmasi dan detail transaksi Laporan.
class StatusPesananTimeline extends StatelessWidget {
  final String status;
  final bool kompak;
  final String? alasanPenolakan;

  const StatusPesananTimeline({
    super.key,
    required this.status,
    this.kompak = false,
    this.alasanPenolakan,
  });

  @override
  Widget build(BuildContext context) {
    if (status == statusDitolak) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.errorBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.cancel_outlined,
                    size: 18, color: Color(0xFFC62828)),
                SizedBox(width: 8),
                Text('Pesanan ditolak',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFC62828))),
              ],
            ),
            if (alasanPenolakan != null && alasanPenolakan!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Alasan: $alasanPenolakan',
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFFC62828))),
            ],
          ],
        ),
      );
    }

    final indek = indeksStatusPesanan(status);
    final warna = warnaStatusPesanan(status);
    final ukuran = kompak ? 22.0 : 28.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          alignment: Alignment.centerLeft,
          children: [
            Positioned(
              left: ukuran / 2,
              right: ukuran / 2,
              top: ukuran / 2 - 1.5,
              child: Container(height: 3, color: AppColors.border),
            ),
            Positioned(
              left: ukuran / 2,
              right: ukuran / 2,
              top: ukuran / 2 - 1.5,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: (indek + 1) / daftarStatusPesanan.length,
                child: Container(height: 3, color: warna),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: daftarStatusPesanan.asMap().entries.map((entry) {
                final i = entry.key;
                final sudah = i <= indek;
                final ikon = [
                  Icons.hourglass_top_rounded,
                  Icons.inventory_2_outlined,
                  Icons.local_shipping_outlined,
                  Icons.check_rounded,
                ][i];
                return Column(
                  children: [
                    Container(
                      width: ukuran,
                      height: ukuran,
                      decoration: BoxDecoration(
                        color: sudah ? warna : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: sudah ? warna : AppColors.border,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        ikon,
                        size: kompak ? 12 : 15,
                        color: sudah ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                    if (!kompak) ...[
                      const SizedBox(height: 5),
                      Text(
                        labelStatusPesanan(entry.value),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              sudah ? FontWeight.w700 : FontWeight.w500,
                          color: sudah ? warna : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                );
              }).toList(),
            ),
          ],
        ),
        if (kompak) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: daftarStatusPesanan.map((s) => Text(
                  labelStatusPesanan(s),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight:
                        daftarStatusPesanan.indexOf(s) <= indek
                            ? FontWeight.w700
                            : FontWeight.w500,
                    color: daftarStatusPesanan.indexOf(s) <= indek
                        ? warna
                        : AppColors.textSecondary,
                  ),
                )).toList(),
          ),
        ],
      ],
    );
  }
}
