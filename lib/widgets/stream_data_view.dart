import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'empty_state.dart';

/// Minggu 10 + 14 — satu tempat untuk keadaan StreamBuilder:
///   1. ConnectionState.waiting  -> indikator loading
///   2. snapshot.hasError        -> pesan ramah + tombol Coba Lagi
///   3. daftar kosong            -> KeadaanKosong + aksi Coba Lagi
///   4. ada data                 -> [builder]
///
/// `ValueKey(_percobaan)` memaksa StreamBuilder membuka langganan baru saat
/// tombol Coba Lagi ditekan, sehingga koneksi yang pulih langsung terbaca.
class StreamDataView<T> extends StatefulWidget {
  final Stream<T> stream;
  final bool Function(T data) isEmpty;
  final Widget Function(BuildContext context, T data) builder;
  final String judulKosong;
  final String subKosong;
  final IconData ikonKosong;

  /// Opsi: memberi tahu lapisan data bahwa koneksi sudah pulih sebelum
  /// langganan dibuka kembali. Widget test memakai ini untuk mematikan
  /// simulasi offline.
  final VoidCallback? onCobaLagi;

  /// Pabrik stream opsional. Bila given, tombol Coba Lagi membuat langganan
  /// benar-benar baru (dipakai oleh simulasi offline di flutter test).
  final Stream<T> Function()? buatStream;
  final String labelCobaLagi;

  const StreamDataView({
    super.key,
    required this.stream,
    required this.isEmpty,
    required this.builder,
    required this.judulKosong,
    required this.subKosong,
    this.ikonKosong = Icons.inbox_outlined,
    this.onCobaLagi,
    this.buatStream,
    this.labelCobaLagi = 'Coba Lagi',
  });

  @override
  State<StreamDataView<T>> createState() => _StreamDataViewState<T>();
}

class _StreamDataViewState<T> extends State<StreamDataView<T>> {
  int _percobaan = 0;
  late Stream<T> _stream;

  @override
  void initState() {
    super.initState();
    _stream = widget.stream;
  }

  void _cobaLagi() {
    widget.onCobaLagi?.call();
    setState(() {
      _stream = widget.buatStream?.call() ?? widget.stream;
      _percobaan++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<T>(
      key: ValueKey(_percobaan),
      stream: _stream,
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
        if (widget.isEmpty(data)) {
          return EmptyState(
            title: widget.judulKosong,
            subtitle: widget.subKosong,
            icon: widget.ikonKosong,
            actionLabel: widget.labelCobaLagi,
            onAction: _cobaLagi,
          );
        }
        return widget.builder(context, data);
      },
    );
  }

  Widget _tampilanError(BuildContext context, Object? error) {
    final pesan = error.toString();
    final belumAktif = pesan.contains('permission-denied') ||
        pesan.contains('PERMISSION_DENIED') ||
        pesan.contains('SERVICE_DISABLED') ||
        pesan.contains('unavailable') ||
        pesan.contains('NOT_FOUND') ||
        pesan.contains('simulasi offline');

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
                  ? 'Pastikan koneksi internet dan Firestore aktif, lalu tekan Coba Lagi.'
                  : 'Periksa koneksi internet lalu tekan Coba Lagi.',
              style: AppTextStyles.bodySecondary,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _cobaLagi,
              icon: const Icon(Icons.refresh, size: 16),
              label: Text(widget.labelCobaLagi),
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
