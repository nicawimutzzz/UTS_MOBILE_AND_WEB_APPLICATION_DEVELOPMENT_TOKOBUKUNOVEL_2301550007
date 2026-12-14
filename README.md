# Toko Buku Novel

Aplikasi toko buku novel dengan fitur manajemen katalog, transaksi penjualan, dan laporan. Proyek individu MK Mobile and Web Application Development.

## Identitas

- **Nama**: Annisa Asti Indriyani
- **NIM**: 2301550007
- **Kelas**: A1 & A2DLC
- **Semester**: Ganjil 2026/2027

## Tautan

- **Aplikasi web publik (Firebase Hosting)**: **https://toko-buku-novel.web.app** (atau https://toko-buku-novel.firebaseapp.com)
- **Repository GitHub**: [UTS_MOBILE_AND_WEB_APPLICATION_DEVELOPMENT_TOKOBUKUNOVEL_2301550007](https://github.com/nicawimutzzz/UTS_MOBILE_AND_WEB_APPLICATION_DEVELOPMENT_TOKOBUKUNOVEL_2301550007)
- **Desain Figma (Wireframe Minggu 4)**: [TokoBukuNovel – Wireframe](https://www.figma.com/design/MyIaaWgf0s38K0u3TrqRdP/-2301550007--%E2%80%93--TokoBukuNovel--%E2%80%93--Wireframe)
- **Proposal UTS**: [docs/Proposal_UTS_Annisa_Asti_Indriyani.docx](docs/Proposal_UTS_Annisa_Asti_Indriyani.docx)

## Deskripsi Singkat

Toko Buku Novel adalah aplikasi kasir dan katalog untuk toko buku. Pengguna dapat login, melihat ringkasan penjualan di beranda, mengelola data buku (tambah/edit, cari, filter kategori), melakukan transaksi penjualan dengan keranjang dan validasi stok, serta melihat laporan penjualan per periode.

**Fitur utama:**
- Login & Register Firebase Auth + reset kata sandi
- Dua peran: **Pelanggan** (katalog, keranjang, checkout, Pesanan Saya) dan **Admin** (Panel Admin, kelola katalog, ubah status, tolak pesanan)
- Checkout dengan validasi identitas merah (telepon min. 9 angka, kode pos 5 angka, alamat min. 10 karakter) dan 4 metode pembayaran
- Status pesanan: Menunggu → Diproses → Dikirim → Selesai, atau **Ditolak** dengan alasan ≥5 karakter
- Dashboard bisnis: pendapatan, transaksi, buku terjual, utilisasi per kategori, buku terlaris
- Error state ramah dengan pesan dan instruksi muat ulang saat koneksi gagal

> **Catatan tampilan (14 Desember 2026)**: tampilan lama dipertahankan — admin tetap masuk **Beranda**, tidak ada perpindahan tab otomatis, dan tidak ada elemen lama yang dihapus. Fitur Minggu 14/15 (KPI, **Tolak** + alasan, **Coba Lagi**, `GerbangPeran`) ditambahkan secara aditif di atas tampilan tersebut.

**Akun login (Minggu 9 — Firebase Authentication):**
Sejak Minggu 9, login memakai **Firebase Auth Email/Password**, bukan lagi akun demo lokal. Sebelum menjalankan aplikasi:
1. Aktifkan **Email/Password** di Firebase Console → *Build → Authentication → Sign-in method* untuk project `toko-buku-novel` (paket Spark, tanpa billing account).
2. Tekan **Daftar** di aplikasi untuk membuat akun simulasi, misalnya `annisa@toko.com` / `toko123456`. **Jangan memakai password asli.**
3. Akun yang berhasil dibuat akan muncul di **Authentication > Users** (salah satu luaran wajib Minggu 9).

> Akun demo lama (`annisa@toko.com` / `123456`, `pegawai@toko.com` / `123456`) hanya berlaku pada `LocalAuthRepository`, yang kini dipakai oleh widget test.

## Cara Menjalankan

```bash
cd tokobukunovel
flutter pub get
flutter run -d chrome   # atau: flutter run (untuk device lain)
```

## Screenshot

![Screenshot Beranda Aplikasi](docs/screenshot-beranda.png)

*Halaman beranda aplikasi TokoBukuNovel menampilkan dashboard ringkasan penjualan, katalog buku, dan navigasi bottom bar.*

### Bukti Minggu 9 — Firebase Login

![Daftar pengguna Firebase Authentication](docs/screenshot-auth-users.png)

*Firebase Console → Authentication → Users: **3 akun** (`annisa@toko.com`, `teman1@toko.com`, `teman2@toko.com`) terdaftar dengan provider Email/Password, Created & Signed In 9 Nov 2026, `1–3 of 3`, pada paket Spark No-cost $0/month.*

![Beranda setelah daftar akun](docs/screenshot-beranda-setelah-login.png)

*Beranda tampil otomatis setelah menekan **Daftar**, dengan sapaan "Selamat datang, Annisa Simulasi!" yang berasal dari `displayName` Firebase — bukti `_AuthGate` berpindah halaman mengikuti `authStateChanges()`.*

### Bukti perbaikan temuan uji (sebelum / sesudah)

![SEBELUM — kotak merah sisa di halaman Daftar](docs/screenshot-temuan-sebelum.png)

*Screenshot 3 (sebelum perbaikan): halaman Daftar masih memuat kotak merah `Email atau password salah` yang terbawa dari login gagal sebelumnya — inilah temuan uji.*

![Titik awal — halaman Masuk bersih](docs/screenshot-temuan-awal-masuk.png)

*Screenshot 4: titik awal alur uji. Tautan kecil **Belum punya akun? Daftar** berada tepat di bawah tombol **Masuk**.*

![SESUDAH — halaman Daftar bersih](docs/screenshot-temuan-sesudah.png)

*Screenshot 5 (sesudah `resetStatus()` + hot reload): setelah login gagal lalu klik **Daftar**, halaman Daftar bersih tanpa kotak merah sisa. Bukti kualitatif; verifikasi objektif lewat modul DDC ada di Bagian L.2 lembar kerja.*

### Bukti kasus 1 dan 10 (tabel uji 10/10)

![Kasus 1 — Beranda setelah login benar](docs/screenshot-kasus1-login-berhasil.png)

*Screenshot 6: login `annisa@toko.com` / `toko123456` membuka Beranda dengan sapaan "Selamat datang, Annisa Simulasi!" tanpa pesan error.*

![Kasus 10 — SEBELUM refresh](docs/screenshot-kasus10-sebelum-refresh.png)

*Screenshot 7: setelah 1 transaksi Rp 85.000 → Penjualan Hari Ini **Rp 85.000**, Transaksi Hari Ini **1**, stok Bumi Manusia **11**.*

![Kasus 10 — SESUDAH refresh](docs/screenshot-kasus10-sesudah-refresh.png)

*Screenshot 8: sesudah refresh → **Rp 0**, **0 transaksi**, stok kembali **12**. Sesi login tetap bertahan, data bisnis belum persisten (in-memory) → materi Minggu 10: Cloud Firestore.*

## Struktur Project

```
lib/
├── main.dart              # Entry point + dependency injection
├── app.dart               # MaterialApp + auth gate
├── models/                # Book, Transaction, User, Category (+ toMap/fromMap)
├── repositories/          # Interface + implementasi (local/, firebase/)
├── services/              # Minggu 10: LayananTokoBuku / LayananFirestore / LayananMemori
├── providers/             # State management (ChangeNotifier)
├── pages/                 # Halaman aplikasi
├── widgets/               # Komponen reusable (+ StreamDataView)
├── theme/                 # Warna, tipografi, gaya tombol
└── utils/                 # Format Rupiah, validators, auth_errors, aturan_bisnis, ringkasan
```

**Catatan arsitektur**: Repository Pattern. **Autentikasi memakai Firebase Authentication** sejak Minggu 9 (`FirebaseAuthRepository`, `authStateChanges()` + `_AuthGate`), sehingga sesi login bertahan setelah refresh. **Sejak Minggu 10, katalog buku, transaksi, dan laporan tersimpan di Cloud Firestore** melalui `FirebaseBookRepository` / `FirebaseTransactionRepository` yang mendelegasikan ke `lib/services/layanan_firestore.dart`. Kode UI tidak pernah memanggil `FirebaseFirestore.instance` langsung; widget test tetap memakai `LayananMemori()` tanpa koneksi Firebase. Implementasi lokal (`LocalBookRepository`, `LocalTransactionRepository`) dipertahankan untuk keperluan uji.

## Dokumen UTS

| Dokumen | Lokasi |
|---------|--------|
| Proposal UTS (DOCX) | `docs/Proposal_UTS_Annisa_Asti_Indriyani.docx` |
| Proposal UTS (Markdown) | `docs/Proposal_UTS_Annisa_Asti_Indriyani.md` |
| Rencana Video Remotion | `docs/Rencana_Video_Remotion_UTS.md` |
| Skrip Video Presentasi | `docs/Skrip_Video_UTS_Annisa_Asti_Indriyani.md` |
| Panduan Minggu 9 — Firebase Login | `docs/Panduan_Minggu9_Firebase_Login.md` |
| Lembar Kerja Minggu 9 (siap kumpul) | `docs/Lembar_Kerja_Minggu9_Annisa_Asti_Indriyani.docx` |
| **Modul resmi Minggu 9 — sudah terisi** | `docs/Modul_Minggu9_Annisa_Asti_Indriyani_Terisi.docx` |
| **Modul resmi Minggu 10 — sudah terisi** | `docs/Modul_Minggu10_Annisa_Asti_Indriyani_Terisi.docx` |
| **Panduan Minggu 10 — Cloud Firestore** | `docs/Panduan_Minggu10_Cloud_Firestore.md` |
| Security Rules | `firestore.rules` |
| Lembar Kerja Minggu 14 — pengujian & Bug Log | `docs/Lembar_Kerja_Minggu14_Pengujian_dan_Bug.md` |
| Lembar Kerja Minggu 15 — multi-role, deploy & dokumentasi | `docs/Lembar_Kerja_Minggu15_MultiRole_Deploy_Dokumentasi.md` |

## Minggu 9 — Firebase Login

| Butir | Keterangan |
|---|---|
| Project Firebase | `toko-buku-novel` (paket Spark, tanpa billing account) |
| Penyedia login | Email/Password |
| Inisialisasi | `await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` di `lib/main.dart` |
| Status login | `_AuthGate` + `StreamBuilder` + `authStateChanges()` di `lib/app.dart` |
| Pesan kesalahan | `lib/utils/auth_errors.dart` — 8 kode `FirebaseAuthException` diterjemahkan ke bahasa pengguna |
| Target uji | Chrome (`flutter run -d chrome`) |
| Verifikasi | `flutter pub get` ✅ · `flutter analyze` **0 error** ✅ · `flutter build web` ✅ |
| Tabel uji | **10 dari 10 kasus terisi** ✅ — jauh melebihi syarat minimal 5 |
| Bukti | 8 screenshot di `docs/`: 2 bukti Firebase, 3 bukti sebelum/sesudah perbaikan temuan, 3 bukti kasus 1 & 10 |
| Uji teman | 1 temuan diperbaiki: pesan error terbawa antar halaman → `resetStatus()` sebelum navigasi Masuk ↔ Daftar; **terverifikasi visual** di Chrome 9 Nov 2026 pukul 20:52 |
| Hot reload | `Reloaded application in 6,540ms`; modul DDC `login_page.dart.lib.js` & `register_page.dart.lib.js` memuat panggilan `resetStatus()` |

Panduan langkah demi langkah, tabel uji 10 kasus, jawaban refleksi, **Bagian L.2 (temuan uji teman dan perbaikannya)**, **Bagian L.3 (bukti visual sebelum/sesudah)**, serta **Bagian M (bukti kasus 1 & 10)** tersedia di `docs/Panduan_Minggu9_Firebase_Login.md` dan `docs/Lembar_Kerja_Minggu9_Annisa_Asti_Indriyani.docx`. **Seluruh 10 kasus uji sudah terisi hasil nyatanya**; 8 screenshot bukti tertanam di lembar kerja DOCX. Kasus 1 dan 10 diverifikasi dengan otomasi browser (Playwright + Chrome) terhadap aplikasi dan Firebase asli — dicatat transparan di Bagian M. Temuan kasus 10 (data bisnis belum persisten) menjadi pengantar Minggu 10: Cloud Firestore.

**Modul resmi juga sudah diisi** di `docs/Modul_Minggu9_Annisa_Asti_Indriyani_Terisi.docx` (salinan berkas `modul-minggu-09-firebase-login.docx`, berkas asli di Downloads dibiarkan utuh). Tujuh tabel isian terisi: identitas, jalur koneksi yang dipakai, Latihan 1–3, tabel uji yang **diperluas dari 5 menjadi 10 kasus**, daftar periksa luaran, dan refleksi. Tiga lampiran ditambahkan: **A** pemetaan RoomBook → Toko Buku Novel, **B** bukti uji teman + 8 screenshot + catatan kejujuran (akun REST API bukan uji teman, kasus 1/10 via Playwright, hot reload `r` bukan F5), **C** riwayat commit. Isian sengaja tetap menggambarkan keadaan Minggu 9 (belum memakai Firestore) sesuai batas modul.

> Catatan lingkungan (diperbarui 16 Nov 2026): `flutter test` sempat gagal dengan `WebSocketException: Invalid WebSocket upgrade request`. **Penyebabnya ternyata variabel `HTTP_PROXY` pada lingkungan**, bukan kode. Menjalankan `env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy NO_PROXY=localhost,127.0.0.1 flutter test` membuat **16/16 tes lulus**.

## Minggu 10 — Cloud Firestore (Tiga Collection)

| Butir | Keterangan |
|---|---|
| Paket | `cloud_firestore: 7.1.0` (versi persis sesuai modul) |
| Project | `toko-buku-novel`, paket **Spark**, tanpa billing account |
| Tiga collection | `users` (doc ID = uid Auth) · `books` (`B001`–`B015`, auto-seed 15 judul) · `transactions` (auto-ID) |
| Pemetaan | Modul memakai contoh RoomBook → dipetakan ke ERD TokoBukuNovel; rincian ada di Lampiran A modul terisi |
| Denormalisasi | `judul_buku` + `harga_saat_transaksi` disalin ke `items[]` (padanan `nama_ruang`), agar riwayat cukup 1× baca tanpa JOIN dan harga historis tetap benar |
| Aturan bisnis | "Cegah bentrok jadwal" → **cegah stok tidak cukup** (`StokTidakCukupException` sebelum `.set()`) |
| Security Rules | `firestore.rules` RBAC sudah di-publish: peran dari `users/{uid}.peran`, anti-escalation, dan akses tanpa login ditolak (REST 14 Des → `403 PERMISSION_DENIED`) |
| Real-time | `StreamBuilder` + `.snapshots()` di Beranda, Daftar Buku, Laporan; 3 keadaan (waiting / error / kosong) lewat `StreamDataView` |
| Isolasi | Satu `.where('id_pengguna', isEqualTo: uid)` + sort/filter di Dart → **tanpa composite index** |
| Pemisahan data | `lib/services/layanan_firestore.dart`: kontrak `LayananTokoBuku` + `LayananFirestore` + `LayananMemori` (widget test tanpa Firebase) |
| Verifikasi | `flutter analyze` **0 error** ✅ · `flutter test` **16/16 lulus** ✅ · `flutter build web` ✅ |
| Tabel uji | 5 kasus terisi pada modul resmi, dengan **catatan kejujuran** mana yang sudah teruji dan mana yang menunggu Console |

### Tabel uji Firestore (5 kasus)

| # | Kasus | Hasil nyata |
|---|---|---|
| 1 | Tambah transaksi valid | **LULUS** — `LayananMemori` (dokumen + stream) dan dokumen `transactions` tampil di Console (Lampiran C modul) |
| 2 | Cegah stok tidak cukup | **LULUS** — `B006` stok 0 & `B005` stok 3 diminta 5 ditolak, dokumen tidak bertambah |
| 3 | Bertahan saat F5 | **LULUS** — sesi Firebase dan data Firestore tetap terbaca setelah refresh; pembanding Minggu 9 kasus 10 (data lokal dulu hilang) |
| 4 | Isolasi antar akun | **LULUS** pada `LayananMemori` — uid-a/uid-b masing-masing 1 transaksi, uid-c kosong |
| 5 | Security Rules | REST 14 Des 2026 → **HTTP 403 PERMISSION_DENIED** untuk baca tanpa login; Rules RBAC sudah dipublikasikan |

> **Status terkini (14 Desember 2026)**: tabel uji 5 kasus di atas adalah catatan awal 16 November. Cloud Firestore kini **aktif** di region `asia-southeast2`, ketiga collection terisi, dan `firestore.rules` RBAC sudah di-publish via Firebase CLI. Regresi terakhir: **53/53 test lulus**, `flutter analyze` bersih, build web sukses.

### Bukti Console Firestore

Console: https://console.firebase.google.com/u/0/project/toko-buku-novel/firestore/databases/-default-/data

| Collection | Bukti |
|---|---|
| `books` — 24 dokumen (`B001`–`B024`) | ![books](docs/screenshot-m10-books.png) |
| `transactions` — dokumen transaksi dengan `items[]` denormalisasi | ![transactions](docs/screenshot-m10-transactions.png) |
| `users` — dokumen profil dengan field `peran` | ![users](docs/screenshot-m10-users.png) |

## Minggu 14 — Pengujian & Bug Log

| Butir | Keterangan |
|---|---|
| Test case | **8 kasus** mencakup input benar, input salah, data kosong, dan koneksi gagal |
| Simulasi offline | `LayananMemori.gagalMuat` / `gagalTulis` + `aturSimulasiGagal()` |
| Pemulihan | `StreamDataView` menampilkan pesan ramah dan tombol **Coba Lagi** dengan `ValueKey(_percobaan)`; widget test memverifikasi pemulihan |
| Bug Log | 4 temuan (BUG-01 … BUG-04) dengan prioritas P0/P1/P2, semuanya tertangani |
| Verifikasi | `flutter analyze` 0 error/warning · **53/53 test lulus** |
| Catatan | Bukti offline deterministik lewat `flutter test`; screenshot browser tersedia di `docs/screenshot-m15-inkognito.png`, `docs/screenshot-m15-login-berhasil.png`, dan `docs/screenshot-m15-daftar-buku-saat-offline.png` |

## Minggu 15 — Multi-Role, Deploy & Dokumentasi

| Butir | Keterangan |
|---|---|
| Peran | Pelanggan → Pesanan Saya; Admin → Panel Admin lewat tab **Kelola** (halaman awal tetap Beranda) |
| RBAC 3 lapis | UI (`GerbangPeran` di `app.dart`, tanpa spinner) · servis (`penggunaAdalahAdmin`) · `firestore.rules` (`users/{uid}.peran`) |
| Anti-escalation | Pendaftaran hanya `pegawai`/`pelanggan`; `peran` & `id_pengguna` tidak bisa diubah sendiri |
| Alur admin | Ubah status **atau** **Tolak** dengan alasan minimal 5 karakter; alasan tampil di **Pesanan Saya** pelanggan |
| Dashboard | KPI aktif di Panel Admin dari data Firestore: total pesanan, perlu keputusan, tingkat persetujuan, utilisasi kategori, dan buku terlaris |
| Deploy | `flutter build web --release` + `npx firebase-tools deploy --only hosting,firestore:rules` |
| Link publik | **https://toko-buku-novel.web.app** (diuji dan bisa dibuka tanpa login) |
| Aktivasi admin | Firebase Console → Firestore → `users/{uid}` → set `peran: "admin"` |
| Verifikasi | **53/53 test lulus**, `flutter analyze` bersih, build web sukses |

Detail lengkap ada di `docs/Lembar_Kerja_Minggu14_Pengujian_dan_Bug.md` dan `docs/Lembar_Kerja_Minggu15_MultiRole_Deploy_Dokumentasi.md`.

## Panduan Pakai (singkat)

**Pelanggan**: masuk/daftar → pilih buku → tambah ke keranjang → **Lanjut Checkout** → isi identitas (syarat merah) → pilih metode pembayaran → **Buat Pesanan** → pantau status di tab **Pesanan**.

**Admin**: masuk sebagai akun yang sudah diberi `peran: admin` → Beranda → tab **Kelola** → Panel Admin (kartu KPI tetap tampil) → **Ubah ke …** atau **Tolak** pesanan → kelola katalog dan stok.

## Video Presentasi UTS

Video dibuat menggunakan Remotion (React video framework) + edge-tts (TTS gratis Bahasa Indonesia).

```bash
cd video-uts
npm install
npm run dev      # preview di Remotion Studio
npm run render   # render ke out/uts-tokobukunovel.mp4
```

**Voice**: id-ID-GadisNeural (Microsoft Edge TTS)
**Durasi**: ~6.5 menit | **Resolusi**: 720p | **7 scene**

## Riwayat Commit

| # | Commit | Tanggal | Pesan |
|---|--------|---------|-------|
| 1 | `b28f148` | 26 Okt 2026 | Inisialisasi project Flutter TokoBukuNovel |
| 2 | `9cbadf4` | 26 Okt 2026 | Tambah README dan screenshot |
| 3 | `fd04d4a` | 2 Nov 2026 | Perbaiki widget test: ganti test bawaan template dengan test halaman login |
| 4 | `dd25263` | 2 Nov 2026 | Initial commit (merge remote) |
| 5 | `b5b15a7` | 2 Nov 2026 | UTS: Tambah proposal, video Remotion + TTS, dan perbarui README |
| 6 | `31ed940` | 2 Nov 2026 | Merge remote README, keep local version |
| 7 | `347d975` | 4 Nov 2026 | README: tambah section Screenshot dan Riwayat Commit |
| 8 | `9b3f13d` | 9 Nov 2026 | README: lengkapi tabel Riwayat Commit dengan commit ke-7 |
| 9 | `d2349ab` | 9 Nov 2026 | Minggu 9 (Latihan 1): Hubungkan project ke Firebase |
| 10 | `5ffd89c` | 9 Nov 2026 | Minggu 9 (Latihan 2–4): login Firebase, auth gate, pesan kesalahan, panduan + lembar kerja |
| 11 | `18a8812` | 9 Nov 2026 | README: status Minggu 9 (Firebase Auth), dokumen, dan riwayat commit |
| 12 | `5732dc7` | 9 Nov 2026 | Minggu 9: lengkapi lembar kerja dengan hash commit aktual |
| 13 | `1deb073` | 9 Nov 2026 | Minggu 9: tambah 2 screenshot bukti dan tempelkan ke lembar kerja |
| 14 | `81277a6` | 9 Nov 2026 | Minggu 9: isi hasil nyata kasus 8 (refresh) dan 9 (keluar) |
| 15 | `c942d95` | 9 Nov 2026 | Minggu 9: isi hasil nyata kasus 2–4, tabel uji kini 5 kasus terpenuhi |
| 16 | `42eda55` | 9 Nov 2026 | Minggu 9: perbaiki temuan uji (resetStatus saat navigasi), tabel uji jadi 8 kasus, Bagian L.2 |
| 17 | `00f40bb` | 9 Nov 2026 | Minggu 9: bukti Authentication > Users diperbarui menjadi 3 akun, caption DOCX/README disamakan |
| 18 | `c299164` | 9 Nov 2026 | Minggu 9: sinkronisasi bukti commit ke README dan lembar kerja |
| 19 | `066746d` | 9 Nov 2026 | README: catat commit bukti 3 akun di Riwayat Commit |
| 20 | `e358542` | 9 Nov 2026 | Minggu 9: catat bukti hot reload dan verifikasi modul DDC `resetStatus()` di lembar kerja |
| 21 | `1e71cd0` | 9 Nov 2026 | Minggu 9: Bagian L.3 — 3 screenshot bukti sebelum/sesudah perbaikan temuan + verifikasi visual |
| 22 | `f15186c` | 9 Nov 2026 | Minggu 9: catat commit bukti L.3 di README dan lembar kerja |
| 23 | `95bdb5b` | 9 Nov 2026 | Minggu 9: lengkapi 10/10 kasus uji (kasus 1 & 10) + Bagian M, 3 screenshot baru |
| 24 | `77cc2fe` | 9 Nov 2026 | Minggu 9: catat commit tabel uji 10/10 di README dan lembar kerja |
| 25 | `d3d0043` | 16 Nov 2026 | Minggu 10 (Latihan 1–3): Cloud Firestore, 3 collection, auto-seed, cegah stok tidak cukup, StreamBuilder, 16/16 widget test |
| 26 | `8569344` | 16 Nov 2026 | Minggu 10 (Latihan 4): modul resmi terisi, panduan praktik, tabel uji 5 kasus, pembaruan README |
| 27 | `4bfeb62` | 16 Nov 2026 | Minggu 10: catat hash commit dokumentasi di README dan modul terisi |
| 28 | `f1a7853` | 16 Nov 2026 | Minggu 9: isi modul resmi (7 tabel, 10 kasus uji, 8 screenshot, Lampiran A–C) + sinkron README |

| 29 | `d9fc1f1` | 30 Nov 2026 | Lengkapi checkout, akun admin, katalog 24 buku |
| 30 | `d7c1610` | 30 Nov 2026 | Interaksi UI, peran admin/pelanggan, reset sandi |
| 31 | `5e8077a` | 30 Nov 2026 | Tampilan beranda baru + font Poppins |
| 32 | `fb6f0ee` | 30 Nov 2026 | Sembunyikan kredensial demo dari login |
| 33 | `efe894f` | 30 Nov 2026 | Status pesanan, timeline, metode pembayaran |
| 34 | `c4df1d4` | 30 Nov 2026 | Bedakan Panel Admin dan Pesanan Saya |
| 35 | `b0bf919` | 30 Nov 2026 | Judul & metadata web |
| 36 | `a941bfd` | 30 Nov 2026 | Sesuaikan konten Beranda pelanggan/admin |
| 37 | `a04595a` | 30 Nov 2026 | Hilangkan preset periode & kartu statistik pelanggan |
| 38 | `7b8a2fe` | 3 Des 2026 | Tombol keluar di Panel Admin |
| 39 | `001f4c7` | 3 Des 2026 | Konfigurasi Firestore rules untuk deploy |
| 40 | `dfb8ef8` | 3 Des 2026 | Abaikan cache Firebase CLI |
| 41 | `c3d8a7c` | 3 Des 2026 | Validasi identitas checkout dengan penanda merah |
| 42 | `d5162f9` | 3 Des 2026 | Error checkout langsung muncul + nonaktifkan cache |
| 43 | `034c6ef` | 3 Des 2026 | Bintang & syarat wajib merah pada checkout |
| 44 | `0b90304` | 3 Des 2026 | Paksa muat ulang versi baru checkout |

Riwayat lengkap dari minggu 5 sampai Minggu 15 mencakup inisialisasi project, UTS, Firebase Authentication, Cloud Firestore, modul resmi Minggu 9–10, perbaikan UI/role, status pesanan, deployment Firebase Hosting, pengujian empat kondisi, RBAC tiga lapis, dan dokumentasi final. Gunakan `git log --oneline` untuk melihat seluruh commit terbaru.
