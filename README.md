# Toko Buku Novel — Aplikasi Katalog & Kasir Multi-Role (Mobile & Web)

Aplikasi toko buku novel lintas platform (**Mobile & Web**) yang dibangun dari satu basis kode **Flutter** dengan backend **Firebase Spark** (Authentication, Cloud Firestore, dan Firebase Hosting). Repository ini adalah proyek individu mata kuliah **Mobile and Web Application Development**, Program Studi Sistem Informasi, UNISBANK, semester ganjil 2026/2027.

- **Demo Web Publik (Firebase Hosting):** https://toko-buku-novel.web.app
- **Repository GitHub:** https://github.com/nicawimutzzz/UTS_MOBILE_AND_WEB_APPLICATION_DEVELOPMENT_TOKOBUKUNOVEL_2301550007
- **Proposal UTS:** [docs/Proposal_UTS_Annisa_Asti_Indriyani.docx](https://github.com/nicawimutzzz/UTS_MOBILE_AND_WEB_APPLICATION_DEVELOPMENT_TOKOBUKUNOVEL_2301550007/blob/main/docs/Proposal_UTS_Annisa_Asti_Indriyani.docx)
- **Status Verifikasi:** Flutter `3.47.7` (Dart `3.13.5`), `firebase_core` `5.1.0`, `firebase_auth` `7.0.1`, `cloud_firestore` `7.1.0` — `flutter analyze` bersih (**No issues found!**), **53 test lulus** (unit + widget test), dan `flutter build web --release` berhasil.

**Identitas:** Annisa Asti Indriyani · NIM 2301550007 · Kelas A1 & A2DLC

---

## 1. Masalah & Solusi

Pembelian novel secara manual (pesan chat atau catatan kertas) membuat stok tidak terkontrol, status pesanan tidak transparan, dan pemilik toko tidak punya ringkasan penjualan. **Toko Buku Novel** menyelesaikan alur tersebut secara *end-to-end* untuk dua kelompok peran:

| Peran (`users.peran`) | Antarmuka | Fitur Utama |
|---|---|---|
| **Pelanggan** (`pegawai` / `pelanggan`) | `HomePage` (Beranda, Buku, Pesanan, Profil) | **Beranda** (kategori & katalog), **Daftar Buku** (cari/filter kategori), **Detail Buku**, **Keranjang + Checkout** (validasi telepon min. 9 digit, kode pos 5 digit, alamat min. 10 karakter, 4 metode pembayaran), **Pesanan Saya** (timeline Menunggu → Diproses → Dikirim → Selesai, alasan penolakan, tanpa filter admin). |
| **Admin** (`admin`) | `HomePage` → tab **Kelola** (`AdminPage`) | **Dashboard Bisnis** (kartu KPI: total pesanan, perlu keputusan, tingkat persetujuan, utilisasi per kategori, buku terlaris, stok menipis), **Pesanan Terbaru** (Ubah status / **Tolak** dengan alasan wajib ≥5 karakter), **Kelola Katalog** (tambah/ubah/hapus buku), **Laporan Penjualan** (filter periode & status), dan **Keluar**. |

> **Catatan tampilan:** halaman awal tetap **Beranda** untuk kedua peran; tidak ada perpindahan tab otomatis. Fitur Minggu 14/15 ditambahkan secara aditif tanpa menghapus elemen tampilan sebelumnya.

---

## 2. Arsitektur, Skema Data, & Keamanan

### Tech Stack (Paket Gratis Firebase Spark)
- **Frontend:** Flutter `3.47.7` (Material 3, `NavigationBar`, responsif untuk mobile & web).
- **Autentikasi:** Firebase Authentication (Email/Password) + reset kata sandi.
- **Database:** Cloud Firestore (real-time lewat `StreamBuilder`, cache lokal web).
- **Hosting:** Firebase Hosting (`firebase.json` → `build/web` dengan *SPA rewrite* ke `/index.html` dan header `no-cache`).
- **State management:** Provider; **arsitektur:** Repository Pattern + lapisan servis.

### Koleksi Cloud Firestore
1. **`users/{uid}`** — profil pengguna (`id_pengguna`, `nama_lengkap`, `email`, `peran`, `dibuat_pada`). Dibuat otomatis saat daftar/masuk.
2. **`books/{id_buku}`** — katalog (`B001`–`B024`: `judul`, `penulis`, `kategori`, `harga`, `stok`, `deskripsi`, `status`). Di-*auto-seed* saat koleksi kosong.
3. **`transactions/{auto-id}`** — transaksi (`id_pengguna`, `items[]`, `total`, `tanggal`, `status`, `metode_pembayaran`, `alasan_penolakan`, `dibuat_pada`, `diubah_pada`). `items[]` menyimpan `judul_buku` + `harga_saat_transaksi` (denormalisasi agar riwayat cukup 1× baca dan harga historis tetap benar).

### Keamanan Multi-Role (RBAC 3 Lapis)
1. **UI (`GerbangPeran`):** memeriksa peran dari `users/{uid}.peran` tanpa menambah spinner; `HomePage` memilih `AdminPage` atau `ReportPage(untukPelanggan: true)`.
2. **Layanan (`LayananFirestore`):** `penggunaAdalahAdmin(uid)` memverifikasi hak admin sebelum operasi; aturan bisnis menolak checkout bila stok tidak cukup.
3. **Server (`firestore.rules`):** menegakkan RBAC di sisi server dan mencegah ***privilege escalation*** (pendaftaran hanya `pegawai`/`pelanggan`; `peran` tidak bisa diubah sendiri). Uji REST tanpa login → `403 PERMISSION_DENIED`.

---

## 3. Cara Menjalankan Lokal

### Prasyarat
- Flutter SDK (`>= 3.6`, Dart `^3.6.0`); teruji dengan Flutter `3.47.7` / Dart `3.13.5`.
- Google Chrome untuk uji web.
- Node.js + Firebase CLI (`npm install -g firebase-tools`) untuk deploy.

### Langkah Menjalankan
1. Unduh dependensi:
   ```bash
   flutter pub get
   ```
2. Pastikan project Firebase `toko-buku-novel` aktif: **Authentication → Sign-in method → Email/Password**, database **Cloud Firestore `(default)`** di `asia-southeast2`, dan Rules dari `firestore.rules` sudah di-*publish*.
3. Jalankan di Chrome:
   ```bash
   flutter run -d chrome
   ```
4. Cek kualitas kode dan seluruh pengujian:
   ```bash
   flutter analyze
   flutter test
   ```

> Jika `flutter test` gagal dengan `WebSocketException: Invalid WebSocket upgrade request`, penyebabnya adalah variabel proxy lingkungan. Jalankan:
> ```bash
> env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy NO_PROXY=localhost,127.0.0.1 flutter test
> ```

---

## 4. Panduan Penggunaan & Aktivasi Akun Admin

### A. Alur Pelanggan
1. Buka https://toko-buku-novel.web.app → klik **Daftar** (email valid + password min. 6 karakter) atau **Masuk** untuk akun simulasi.
2. Pilih buku di tab **Buku** → atur jumlah → **Tambah ke Keranjang**.
3. Klik **Lanjut Checkout** → isi nama, telepon (min. 9 digit), alamat (min. 10 karakter), kota, kode pos (tepat 5 digit). Penanda merah tampil langsung sebelum tombol ditekan.
4. Pilih metode pembayaran (**Transfer Bank / E-Wallet / QRIS / Bayar di Tempat**) → **Buat Pesanan**.
5. Pantau di tab **Pesanan** → timeline **Menunggu → Diproses → Dikirim → Selesai**, atau baca alasan bila pesanan **Ditolak**.

### B. Mengaktifkan Akun Admin
Demi mencegah *privilege escalation*, pendaftaran lewat aplikasi selalu berperan `pegawai`. Untuk menjadikan satu akun admin:
1. Daftar akun baru seperti biasa melalui halaman **Daftar**.
2. Buka **Firebase Console → Cloud Firestore → koleksi `users` → dokumen `{uid}`**.
3. Tambah/ubah field `peran` menjadi `"admin"` (huruf kecil), lalu *refresh* browser.

### C. Alur Admin
1. Masuk dengan akun ber-`peran: "admin"` → halaman awal tetap **Beranda** → buka tab **Kelola**.
2. **Panel Admin**: baca KPI dari data Firestore, lalu pada **Pesanan Terbaru** klik **Ubah ke …** atau **Tolak** (alasan wajib min. 5 karakter).
3. Kelola katalog lewat **Tambah Buku** / **Kelola Katalog**; buka **Laporan Lengkap** untuk filter periode/status; gunakan ikon **Keluar** di AppBar.

---

## 5. Build & Deploy ke Firebase Hosting

```bash
# 1. Pastikan kualitas kode & seluruh test lulus
flutter analyze
flutter test

# 2. Login Firebase CLI (--reauth bila 401)
npm install -g firebase-tools
firebase login --reauth
firebase projects:list

# 3. (Opsional) Buat database bila belum ada
firebase firestore:databases:create "(default)" --location asia-southeast2 --project toko-buku-novel

# 4. Bangun versi produksi & publikasikan Hosting + Rules
flutter build web --release
npx firebase-tools deploy --only hosting,firestore:rules --project toko-buku-novel
```

Aplikasi sudah di-deploy di **https://toko-buku-novel.web.app** (juga `https://toko-buku-novel.firebaseapp.com`). Setelah deploy, tautan diuji dalam konteks browser segar (setara Incognito), login dua peran, dan refresh/F5 untuk memastikan *SPA rewrite* tidak menghasilkan 404.

---

## 6. Struktur Proyek

```text
tokobukunovel/
├── firebase.json                     # Hosting (build/web, SPA rewrite, no-cache) & Rules
├── firestore.rules                   # Aturan RBAC berbasis users/{uid}.peran
├── .firebaserc                       # Alias project toko-buku-novel
├── lib/
│   ├── main.dart                     # Firebase init, DI, auto-seed & auth listener
│   ├── app.dart                      # MaterialApp + authStateChanges gate
│   ├── firebase_options.dart         # Konfigurasi web Firebase (bukan password)
│   ├── models/                       # Book, Transaction, User, Category (+ toMap/fromMap)
│   ├── repositories/                 # Repository Pattern (local/ & firebase/)
│   ├── services/
│   │   └── layanan_firestore.dart    # Kontrak LayananTokoBuku + Firestore + Memori
│   ├── providers/                    # auth, book, report, transaction (ChangeNotifier)
│   ├── pages/                        # Login, Register, Home, Buku, Checkout, Konfirmasi,
│   │                                 # Laporan/Pesanan Saya, Profil, Admin, GerbangPeran
│   ├── widgets/                      # StatusPesananTimeline, StreamDataView, BookCard, dll.
│   ├── theme/                        # Warna, tipografi Poppins, gaya tombol
│   └── utils/                        # validators, status_pesanan, metrik_bisnis, ringkasan, dll.
├── docs/                             # Modul & lembar kerja Minggu 9/10/14/15 + bukti screenshot
└── test/                             # 3 berkas pengujian (53 unit & widget test)
```

**Catatan arsitektur:** UI tidak pernah memanggil `FirebaseFirestore.instance` langsung — semua lewat `LayananTokoBuku`. Widget test memakai `LayananMemori`, sehingga tetap berjalan tanpa Firebase.

---

## 7. Pengujian & Pemecahan Masalah Singkat

| Materi | Ringkasan bukti |
|---|---|
| Minggu 9 | Login Firebase, sesi bertahan refresh, 8 kode error diterjemahkan, **10/10 kasus uji**, 8 screenshot di `docs/` |
| Minggu 10 | 3 collection terisi, denormalisasi, cegah stok tidak cukup, 5 kasus uji Firestore, screenshot Console (Lampiran C modul) |
| Minggu 14 | **8 test case** (benar, salah, kosong, offline), Bug Log P0/P1/P2, tombol **Coba Lagi**, simulasi offline deterministik |
| Minggu 15 | RBAC 3 lapis, alur **Tolak + alasan ≥5 karakter**, KPI/utilisasi, Firebase Hosting, README & panduan |
| Terkini | `flutter analyze` **No issues found!**, **53/53 test lulus**, build web sukses, Rules published |

Detail: `docs/Lembar_Kerja_Minggu14_Pengujian_dan_Bug.md` dan `docs/Lembar_Kerja_Minggu15_MultiRole_Deploy_Dokumentasi.md`.

| Gejala | Solusi Cepat |
|---|---|
| `401 Unauthenticated` saat `firebase projects:list` | Jalankan `firebase login --reauth`. |
| Data tidak muncul / `SERVICE_DISABLED` | Pastikan database Firestore `(default)` dibuat di Console, lalu deploy `firestore:rules`. |
| `operation-not-allowed` saat Daftar/Masuk | Aktifkan **Authentication → Sign-in method → Email/Password**. |
| `permission-denied` saat admin mengubah status | Deploy ulang `firestore.rules` dan pastikan `users/{uid}.peran` tepat `"admin"`. |
| Halaman `404` saat refresh di `*.web.app` | Pastikan `firebase.json` memiliki `rewrites` ke `/index.html`. |
| Web menampilkan tampilan lama | Build ulang dan bump `?v=` pada `web/index.html`; header `no-cache` sudah aktif. |
| `flutter test` gagal `Invalid WebSocket upgrade request` | Nonaktifkan variabel proxy seperti pada perintah di bagian 3. |

### Dokumen Pendukung
| Dokumen | Lokasi |
|---|---|
| Proposal UTS | `docs/Proposal_UTS_Annisa_Asti_Indriyani.docx` |
| Modul resmi Minggu 9 & 10 (terisi) | `docs/Modul_Minggu9_Annisa_Asti_Indriyani_Terisi.docx`, `docs/Modul_Minggu10_Annisa_Asti_Indriyani_Terisi.docx` |
| Panduan Minggu 9 & 10 | `docs/Panduan_Minggu9_Firebase_Login.md`, `docs/Panduan_Minggu10_Cloud_Firestore.md` |
| Lembar kerja Minggu 14 & 15 | `docs/Lembar_Kerja_Minggu14_Pengujian_dan_Bug.md`, `docs/Lembar_Kerja_Minggu15_MultiRole_Deploy_Dokumentasi.md` |
| Aturan keamanan | `firestore.rules` |

---

## 8. Tangkapan Layar

| Bukti | Gambar |
|---|---|
| Beranda aplikasi | ![Beranda](docs/screenshot-beranda.png) |
| Authentication → Users (Minggu 9) | ![Users](docs/screenshot-auth-users.png) |
| `books` — koleksi Firestore | ![books](docs/screenshot-m10-books.png) |
| `transactions` — `items[]` denormalisasi | ![transactions](docs/screenshot-m10-transactions.png) |
| `users` — field `peran` | ![users](docs/screenshot-m10-users.png) |
| Login berhasil di browser publik | ![Login](docs/screenshot-m15-login-berhasil.png) |
| Tautan publik dibuka di konteks segar | ![Incognito](docs/screenshot-m15-inkognito.png) |

> **Catatan kejujuran:** bukti kondisi koneksi gagal memakai `flutter test` deterministik (`TC-07`/`TC-08`), bukan screenshot Chrome DevTools Offline. Screenshot browser offline yang tersedia (`docs/screenshot-m15-daftar-buku-saat-offline.png`) menunjukkan data tetap terbaca dari cache Firestore.

---

## Lisensi & Kredit

Disusun sebagai tugas individu mata kuliah **Mobile and Web Application Development**, Program Studi Sistem Informasi, Universitas Stikubank (UNISBANK) Semarang, semester ganjil 2026/2027. Struktur dokumentasi mengikuti contoh README proyek acuan [`iggbudi/orderruangan`](https://github.com/iggbudi/orderruangan) dengan seluruh nama, peran, koleksi, bukti, dan tautan disesuaikan dengan studi kasus Toko Buku Novel.
