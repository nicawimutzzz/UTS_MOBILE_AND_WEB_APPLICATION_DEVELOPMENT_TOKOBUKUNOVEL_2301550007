# Panduan Praktik Minggu 10 — Cloud Firestore (Toko Buku Novel)

**Annisa Asti Indriyani · 2301550007 · A1 & A2DLC · Ganjil 2026/2027**
Project Flutter: `D:\dev\tokobukunovel` · Firebase: `toko-buku-novel` (paket Spark)

---

## Ringkasan: apa yang SUDAH dikerjakan

| Bagian | Status | Bukti |
|---|---|---|
| `cloud_firestore: 7.1.0` terpasang | Selesai | `pubspec.yaml`, `flutter pub add` 16 Nov 2026 |
| Model `toMap` / `fromMap` untuk 3 collection | Selesai | `book.dart`, `transaction.dart`, `transaction_item.dart`, `layanan_firestore.dart` (`ProfilPengguna`) |
| Lapisan servis terpisah (UI tidak menyentuh `FirebaseFirestore.instance`) | Selesai | `lib/services/layanan_firestore.dart`: `LayananTokoBuku` + `LayananFirestore` + `LayananMemori` |
| Repository Pattern tetap dipertahankan | Selesai | `firebase_book_repository.dart`, `firebase_transaction_repository.dart` |
| Auto-seed 15 buku, simpan profil `users/{uid}` saat login | Selesai | `isiBukuAwalJikaKosong()`, `simpanPenggunaSaatLogin()`, dipicu dari `authStateChanges` di `main.dart` |
| Aturan bisnis cegah stok tidak cukup | Selesai | `StokTidakCukupException`, ditolak sebelum `.set()` |
| StreamBuilder + 3 keadaan (waiting / error / kosong) | Selesai | `stream_data_view.dart`, dipakai Beranda, Daftar Buku, Laporan |
| Isolasi per `id_pengguna` + sort di Dart (tanpa composite index) | Selesai | `streamTransaksiSaya()`, `lib/utils/ringkasan.dart` |
| `firestore.rules` siap salin | Selesai | berkas `firestore.rules` di root |
| `flutter analyze` | **0 error** | 81 info lama dari Minggu 5–9 |
| `flutter test` | **16/16 lulus** | 12 di antaranya uji Minggu 10 |
| `flutter build web` | Berhasil | target Chrome |
| Modul resmi terisi | Selesai | `docs/Modul_Minggu10_Annisa_Asti_Indriyani_Terisi.docx` |

**Yang belum bisa dikerjakan tanpa akun Google Anda:** membuat database dan mempublikasikan Security Rules di Firebase Console. Dua klik itu tidak bisa diotomatisasi (tidak ada `gcloud` / Firebase CLI, dan API menolak tanpa kredensial pemilik project).

> Bukti objektif: `GET https://firestore.googleapis.com/v1/projects/toko-buku-novel/databases/(default)/documents/books` dengan `idToken` valid mengembalikan **HTTP 403 SERVICE_DISABLED** — "Cloud Firestore API has not been used in project ... before or it is disabled". Artinya database memang belum ada, bukan kode yang salah.

---

## PETA: RoomBook (modul) → TokoBukuNovel (proyek Anda)

| RoomBook | TokoBukuNovel | Doc ID | Catatan |
|---|---|---|---|
| `users` | `users` | uid Firebase Auth | Profil, **tanpa password** |
| `rooms` | `books` | `B001` … `B015` | Master katalog, auto-seed 15 judul |
| `reservations` | `transactions` | auto-ID | `items[]` berisi `judul_buku` + `harga_saat_transaksi` |
| cegah jadwal bentrok | **cegah stok tidak cukup** | | Aturan bisnis ERD sebelum `.set()` |
| `nama_ruang` didenormalisasi | **`judul_buku` didenormalisasi** | | Firestore tidak punya JOIN |

---

## LANGKAH 1 — Buat database (Firebase Console, ±2 menit)

1. Buka <https://console.firebase.google.com/> → pilih project **`toko-buku-novel`**.
2. Pastikan kanan atas masih **Spark · No-cost ($0/month)**. Jangan klik tombol *Upgrade* dan jangan mengaktifkan billing.
3. Menu kiri: **Build → Firestore Database**.
4. Klik **Create database**.
5. **Edisi**: biarkan **Standard** (gratis di paket Spark). Jangan pilih Enterprise.
6. **Lokasi**: pilih **`asia-southeast2` (Jakarta)** atau `asia-southeast1` (Singapura). ⚠️ Lokasi tidak bisa diubah setelah dibuat.
7. **Security rules**: pilih **Start in production mode** (bukan Test mode), lalu **Create**.
8. Tunggu sampai halaman *Data* Firestore muncul.

## LANGKAH 2 — Publikasikan Security Rules (±1 menit)

1. Masih di Firestore Database, klik tab **Rules**.
2. Hapus seluruh isi editor, ganti dengan isi berkas `firestore.rules`:

```js
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

3. Klik **Publish**. Tunggu notifikasi *Rules published*.

> Jangan biarkan `allow read, write: if true;` (Test Mode) aktif lebih dari 30 hari. Siapa pun di internet bisa membaca dan menghapus data Anda.

## LANGKAH 3 — Jalankan aplikasi

Di terminal project:

```bash
cd D:\dev\tokobukunovel
flutter pub get
flutter run -d chrome
```

Masuk dengan akun simulasi yang sudah ada sejak Minggu 9:

| Email | Password |
|---|---|
| `annisa@toko.com` | `toko123456` |
| `teman1@toko.com` | `toko123456` |
| `teman2@toko.com` | `toko123456` |

Begitu login berhasil, `authStateChanges` memicu dua hal otomatis:
- dokumen `users/{uid}` dibuat (sapaan nama di Beranda berubah real-time);
- `books` di-seed 15 judul jika masih kosong.

> Kalau sapaan masih menampilkan nama generik, tekan **Keluar** lalu **Masuk** kembali — ini solusi resmi Modul hal. 18.

## LANGKAH 4 — Isi ketiga collection

1. **books** — sudah otomatis terisi 15 dokumen setelah login. Cek di Console: *Firestore Database → Data*.
2. **users** — otomatis setelah login. Dokumen ID = uid Firebase Auth.
3. **transactions** — buat 1 transaksi:
   - tab **Buku** → pilih *Bumi Manusia* → **Tambah ke Keranjang**;
   - tab **Transaksi** → **Simpan Transaksi** → **Selesai**;
   - dokumen baru muncul di collection `transactions` dengan `items[]` berisi `judul_buku`.

## LANGKAH 5 — Tabel uji (5 kasus)

| # | Kasus (adaptasi TokoBukuNovel) | Cara | Hasil yang diharapkan |
|---|---|---|---|
| 1 | Tambah transaksi valid | Simpan 1 transaksi | Dokumen masuk `transactions`, Laporan langsung berubah tanpa reload |
| 2 | Cegah stok tidak cukup | Pilih *Filosofi Kopi* (stok 0) lewat keranjang, atau minta qty > stok | `StokTidakCukupException` → kotak merah, **dokumen tidak bertambah** |
| 3 | Bertahan saat refresh | Tekan **F5** / Ctrl+R di Chrome | Sapaan nama, 15 buku, dan transaksi tetap tampil |
| 4 | Isolasi antar akun | Keluar → masuk `teman1@toko.com` | Transaksi `annisa@toko.com` tidak muncul di Laporan teman1 |
| 5 | Security Rules | Buka Firestore REST tanpa token / coba akses sebelum login | `permission-denied` |

> ⚠️ **F5 vs `r`**: F5 = *refresh browser* (buktikan data bertahan). `r` di terminal Flutter = *hot reload* (memuat perubahan kode Dart). Untuk kasus 3 gunakan **F5**, bukan `r`.

## LANGKAH 6 — Screenshot wajib

Ambil 3 screenshot dari **Firestore Database → Data** (klik tiap collection):
- `users` → simpan `docs/screenshot-m10-users.png`
- `books` → simpan `docs/screenshot-m10-books.png`
- `transactions` → simpan `docs/screenshot-m10-transactions.png`

Kirim ketiganya ke saya, nanti saya sematkan ke modul DOCX, isi kolom **Hasil nyata** dengan bukti sungguhan, perbarui README, lalu commit & push.

---

## Troubleshooting

| Gejala | Penyebab | Solusi |
|---|---|---|
| `[cloud_firestore/permission-denied]` | Rules masih mode produksi `allow false`, atau belum login | Pastikan Rules `request.auth != null` sudah **Publish**, lalu Keluar–Masuk ulang |
| `failed-precondition ... requires an index` | `.where()` + `.orderBy()` pada field berbeda | Sudah dihindari: kode hanya 1 `.where()`, sort di Dart (`ringkasan.dart`) |
| Loading berputar terus | Database belum dibuat / koneksi terputus | Ulangi LANGKAH 1; `StreamDataView` menampilkan pesan ramah, bukan spinner abadi |
| Widget test gagal `Invalid WebSocket upgrade request` | Variabel `HTTP_PROXY` lingkungan mengganggu `flutter_tester` | Jalankan: `env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy NO_PROXY=localhost,127.0.0.1 flutter test` → 16/16 lulus |
| `The name 'Transaction' is defined in ...` | Bentrok `cloud_firestore.Transaction` dengan model sendiri | Sudah diatasi: `import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;` |
| Sapaan masih "Pengguna" | Dokumen `users/{uid}` belum terbentuk | Keluar lalu masuk kembali (Modul hal. 18) |
| Stok buku tidak berkurang | Pembaruan stok masih memakai `FieldValue.increment` yang dijalankan terpisah | Periksa koneksi; fitur Update/Delete penuh dibahas Minggu 11 |

---

## Batas Minggu 10 (sesuai modul)

- Target wajib **Chrome**, paket **Spark** tanpa billing account.
- Operasi yang diajarkan hanya **Create (Tambah)** dan **Read (Tampilkan)**.
- **Edit (Update) dan Hapus (Delete) → Minggu 11**, lengkap dengan dialog konfirmasi dan pemetaan GET/POST/PUT/DELETE.
- Aplikasi sudah punya form Tambah/Edit/Hapus buku sejak Minggu 6–7; method `ubahBuku` / `hapusBuku` disediakan agar fitur lama tidak rusak, tetapi tidak dijadikan fokus pengujian Minggu 10.

## Struktur berkas baru / berubah

```
firestore.rules                                   (baru)  aturan request.auth != null
lib/services/layanan_firestore.dart               (baru)  kontrak + Firestore + Memori
lib/utils/aturan_bisnis.dart                      (baru)  StokTidakCukupException
lib/utils/ringkasan.dart                          (baru)  hitung ringkasan & filter di Dart
lib/widgets/stream_data_view.dart                 (baru)  3 keadaan StreamBuilder
lib/models/{book,transaction,transaction_item}.dart      + toMap/fromMap
lib/repositories/firebase/firebase_book_repository.dart         implementasi penuh
lib/repositories/firebase/firebase_transaction_repository.dart  implementasi penuh
lib/providers/{book,transaction}_provider.dart   validasi stok baca Firestore
lib/pages/{home,book_list,report}_page.dart      StreamBuilder real-time
lib/main.dart                                    repository Firestore + auth listener
test/widget_test.dart                            + LayananMemori, 16 tes
docs/Modul_Minggu10_Annisa_Asti_Indriyani_Terisi.docx  modul resmi terisi
```

## Bukti Console (14 Desember 2026)

Database Firestore aktif di region `asia-southeast2`. Screenshot resmi hasil aktivasi pemilik project:

- `docs/screenshot-m10-books.png` — collection `books` berisi `B001`–`B024`; dokumen `B001` menampilkan `judul`, `harga`, `stok`, `kategori`, dan `status`.
- `docs/screenshot-m10-transactions.png` — collection `transactions` dengan `items[]` yang menyimpan `judul_buku` dan `harga_saat_transaksi` (denormalisasi).
- `docs/screenshot-m10-users.png` — collection `users` dengan field `peran` yang dipakai `firestore.rules` untuk RBAC.

Console: https://console.firebase.google.com/u/0/project/toko-buku-novel/firestore/databases/-default-/data
