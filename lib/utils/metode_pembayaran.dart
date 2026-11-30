import 'package:flutter/material.dart';

class MetodePembayaran {
  final String id;
  final String nama;
  final String keterangan;
  final IconData ikon;

  const MetodePembayaran({
    required this.id,
    required this.nama,
    required this.keterangan,
    required this.ikon,
  });
}

const String bayarTransfer = 'transfer';
const String bayarEwallet = 'ewallet';
const String bayarQris = 'qris';
const String bayarCod = 'cod';

const List<MetodePembayaran> daftarMetodePembayaran = [
  MetodePembayaran(
    id: bayarTransfer,
    nama: 'Transfer Bank',
    keterangan: 'BCA, Mandiri, BNI, BRI',
    ikon: Icons.account_balance_outlined,
  ),
  MetodePembayaran(
    id: bayarEwallet,
    nama: 'E-Wallet',
    keterangan: 'GoPay, OVO, DANA',
    ikon: Icons.wallet_outlined,
  ),
  MetodePembayaran(
    id: bayarQris,
    nama: 'QRIS',
    keterangan: 'Scan QRIS dari aplikasi apa pun',
    ikon: Icons.qr_code_rounded,
  ),
  MetodePembayaran(
    id: bayarCod,
    nama: 'Bayar di Tempat',
    keterangan: 'Bayar saat pesanan diterima',
    ikon: Icons.local_shipping_outlined,
  ),
];

String labelMetodePembayaran(String id) {
  for (final metode in daftarMetodePembayaran) {
    if (metode.id == id) return metode.nama;
  }
  return id.isEmpty ? 'Transfer Bank' : id;
}
