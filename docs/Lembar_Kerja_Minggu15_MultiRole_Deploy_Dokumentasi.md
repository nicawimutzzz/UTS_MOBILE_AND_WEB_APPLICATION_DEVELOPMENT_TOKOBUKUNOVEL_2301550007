# Lembar Kerja Minggu 15 — Multi-Role, Dashboard Bisnis, Deploy & Dokumentasi

**Nama**: Annisa Asti Indriyani · **NIM**: 2301550007 · **Kelas**: A1 & A2DLC
**Project**: Toko Buku Novel · **Link publik**: https://toko-buku-novel.web.app

> **Penyesuaian tampilan (14 Desember 2026)**: sesuai permintaan pemilik project, seluruh perubahan **tampilan** dari minggu ini dikembalikan ke versi sebelumnya (admin masuk Beranda, tanpa kartu KPI/dialog Tolak). Kode fitur, `firestore.rules`, test, dan dokumentasi tetap dipertahankan.

## 1. Pemetaan Materi RoomBook → Toko Buku Novel

| Materi (RoomBook) | Implementasi project |
|---|---|
| Pemohon | Pelanggan (checkout & Pesanan Saya) |
| Admin | Admin toko (Panel Admin, Ubah status, Tolak pesanan) |
| `reservations` | `transactions` |
| `rooms` | `books` |
| Setujui / Tolak | Ubah status / tolak + alasan ≥5 karakter di layer data & rules (UI dikembalikan) |
| Utilisasi ruang | Penjualan per kategori + buku terlaris di `lib/utils/metrik_bisnis.dart` (kartu UI dikembalikan) |
| `GerbangPeran` | `lib/pages/gerbang_peran.dart` (dipasang di `app.dart`, tidak mengubah halaman awal) |

## 2. RBAC Tiga Lapis

| Lapis | Bukti di kode |
|---|---|
| UI | `GerbangPeran` di `app.dart` memakai `initialData: false` (tanpa spinner); `HomePage` memilih `AdminPage` untuk admin dan `ReportPage(untukPelanggan: true)` untuk pelanggan, tanpa membuka tab Kelola otomatis |
| Servis | `LayananTokoBuku.penggunaAdalahAdmin(uid)` membaca `users/{uid}.peran` |
| Firestore Rules | `adalahAdmin()` memakai `get(/databases/.../users/$(uid)).data.peran == 'admin'`, bukan email |

Anti-escalation: pengguna hanya boleh membuat profil dengan `peran in ['pegawai','pelanggan']` dan tidak boleh mengubah `peran`/`id_pengguna` sendiri. Admin ditetapkan sadar lewat Firebase Console → Firestore → `users/{uid}` → `peran: "admin"`.

## 3. Alur End-to-End (dua peran)

1. Pelanggan login → Beranda → pilih buku → checkout (validasi identitas merah) → status **Menunggu**.
2. Admin login → Beranda → tab **Kelola** → Panel Admin → Pesanan Terbaru → **Ubah ke Diproses**. Penolakan + alasan tetap didukung di layer data/rules, tetapi tombolnya dikembalikan sesuai permintaan tampilan.
3. Pelanggan membuka **Pesanan Saya** → timeline status berubah.

## 4. Dashboard Bisnis (data nyata Firestore)

- Total pesanan, perlu keputusan (Menunggu), tingkat persetujuan, buku terjual.
- Utilisasi: penjualan per kategori, 3 buku terlaris, buku tersedia, stok menipis.
- Fungsi murni: `lib/utils/metrik_bisnis.dart` → `hitungMetrikBisnis()` — kode dan test dipertahankan; kartu KPI di Panel Admin dikembalikan sesuai permintaan tampilan.

## 5. Deploy Publik

```bash
cd /d D:\dev\tokobukunovel
flutter analyze
flutter test
flutter build web --release
npx firebase-tools deploy --only hosting,firestore:rules --project toko-buku-novel
```

Hasil: **https://toko-buku-novel.web.app** (juga `https://toko-buku-novel.firebaseapp.com`). `firebase.json` memuat `rewrites` SPA dan header `no-cache` agar pembaruan langsung tampil.

**Bukti browser (17 Desember 2026)**
- `docs/screenshot-m15-inkognito.png` — tautan publik dibuka dalam konteks browser segar setara Incognito.
- `docs/screenshot-m15-login-berhasil.png` — login berhasil dan Beranda tampil.
- `docs/screenshot-m15-daftar-buku-saat-offline.png` — daftar buku masih terbaca saat jaringan diputus (cache Firestore).

Catatan: uji lintas browser memakai satu mesin Chrome dengan konteks segar (setara Incognito), bukan perangkat/browser fisik berbeda. `GerbangPeran` sudah dipasang kembali di `app.dart` dengan `initialData: false` agar tidak memunculkan spinner — tampilan tetap identik dengan versi sebelumnya.

## 6. Daftar Periksa Minggu 15

- [x] Sisa bug prioritas Minggu 14 tertangani (BUG-01–BUG-04)
- [x] Multi-Role Pemohon/Pelanggan & Admin + alur persetujuan/penolakan
- [x] Dashboard KPI & utilisasi dari data nyata
- [x] `firestore.rules` RBAC sudah di-publish via Firebase CLI
- [x] Tautan Firebase Hosting aktif dan bisa dibuka publik
- [x] README & panduan penggunaan diperbarui
- [x] `flutter test`: **53/53 lulus** (target materi 51)
- [x] Minimal 2 commit ter-push

## 7. Catatan Kejujuran

Jumlah test project adalah 53, bukan persis 51 seperti contoh RoomBook; seluruh test ditulis untuk fitur Toko Buku Novel dan mencakup delapan kasus minggu 14. Bukti offline memakai simulasi deterministik di `flutter test`, bukan screenshot DevTools Chrome manual.
