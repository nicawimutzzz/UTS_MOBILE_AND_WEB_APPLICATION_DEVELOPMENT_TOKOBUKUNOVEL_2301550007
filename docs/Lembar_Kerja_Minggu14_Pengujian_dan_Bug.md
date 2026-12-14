# Lembar Kerja Minggu 14 — Pengujian Aplikasi, Empat Kondisi Uji & Bug Log

**Nama**: Annisa Asti Indriyani · **NIM**: 2301550007 · **Kelas**: A1 & A2DLC
**Project**: Toko Buku Novel (Flutter Web + Firebase)
**Tanggal**: 14 Desember 2026

> **Penyesuaian tampilan (14 Desember 2026)**: sesuai permintaan pemilik project, seluruh perubahan **tampilan** dari pembaruan Minggu 14/15 dikembalikan ke versi sebelumnya. Kode fitur, `firestore.rules`, seluruh test, dan dokumentasi ini tetap dipertahankan.

## 1. Tabel Test Case (8 kasus — empat kondisi uji)

| ID | Kondisi | Skenario uji | Ekspektasi terukur | Hasil nyata |
|---|---|---|---|---|
| TC-01 | Input benar | Login dengan email valid | `validateEmail()` menerima `annisa@toko.com` | LULUS (`flutter test`) |
| TC-02 | Input salah | Password kurang dari 6 karakter | Pesan tepat: `Kata sandi minimal 6 karakter` | LULUS |
| TC-03 | Kosong | Form checkout dibiarkan kosong | Telepon, alamat, dan kode pos semua menghasilkan pesan error | LULUS |
| TC-04 | Input benar | Tambah → ubah stok → hapus buku di `LayananMemori` | Stok berubah jadi 2, lalu buku hilang dari katalog | LULUS |
| TC-05 | Input salah | Checkout qty melebihi stok | `StokTidakCukupException`, dokumen tidak dibuat | LULUS |
| TC-06 | Data kosong | Cari judul yang tidak cocok | Daftar hasil kosong, bukan error | LULUS |
| TC-07 | Koneksi gagal | `gagalMuat: true`, stream daftar buku | Stream memancarkan error, UI menampilkan pesan ramah versi sebelumnya | LULUS |
| TC-08 | Koneksi gagal | `gagalTulis: true`, tambah/checkout | Tulis ditolak; data tidak berubah | LULUS |

Catatan kejujuran: TC-07/08 diuji secara deterministik lewat `LayananMemori.gagalMuat/gagalTulis` di `flutter test`, bukan rekaman manual Chrome DevTools. Setelah tampilan dikembalikan, widget test memverifikasi pesan error versi lama dan pemulihan lewat stream baru saat simulasi dimatikan.

## 2. Bug Log (prioritas P0/P1/P2)

| ID | Prioritas | Berkas | Masalah | Perbaikan | Status |
|---|---|---|---|---|---|
| BUG-01 | P0 · Kritis | `lib/widgets/stream_data_view.dart` | `snapshot.hasError` hanya menampilkan teks; pengguna tidak punya jalan pemulihan saat koneksi gagal | Perbaikan awal: tombol **Coba Lagi** + `ValueKey`. Sesuai permintaan, tombolnya dikembalikan; pemulihan tetap tersedia lewat stream baru di layer data | DITAMPILAN DIKEMBALIKAN |
| BUG-02 | P1 · Tinggi | `lib/services/layanan_firestore.dart` | `LayananMemori` tidak bisa menyimulasikan kegagalan jaringan, sehingga kondisi offline tidak bisa diuji otomatis | Tambah `gagalMuat`, `gagalTulis`, dan `aturSimulasiGagal()` | TERATASI |
| BUG-03 | P1 · Tinggi | `lib/pages/report_page.dart` | Admin bisa mengubah status tetapi tidak punya cara menolak pesanan beserta alasan | Layer data & rules menyimpan penolakan + alasan minimal 5 karakter; dialog UI dikembalikan sesuai permintaan tampilan | DITAMPILAN DIKEMBALIKAN |
| BUG-04 | P2 · Sedang | `lib/pages/checkout_page.dart` | Error validasi baru muncul setelah tombol ditekan | `AutovalidateMode.always`, bintang `*` merah, helper merah, panel error langsung terlihat | TERATASI |

## 3. Bukti Ketahanan

- `flutter analyze`: 0 error, 0 warning.
- `flutter test`: **53/53 test lulus** (8 test case M14 + regresi sebelumnya).
- Simulasi offline: `LayananMemori.aturSimulasiGagal(muat: true/false, tulis: true/false)`.
- Pemulihan: stream baru setelah `aturSimulasiGagal(muat: false)` (diverifikasi widget test); tampilan error dikembalikan seperti versi sebelum M14/M15.
- Bukti browser: `docs/screenshot-m15-inkognito.png` (konteks browser segar) dan `docs/screenshot-m15-daftar-buku-saat-offline.png` (jaringan diputus setelah login).
- Catatan jujur: simulasi offline di browser tidak memunculkan pesan galat karena data Firestore masih tersimpan di cache stream; bukti kondisi koneksi gagal tetap mengandalkan widget test deterministik TC-07/TC-08.

## 4. Daftar Periksa Minggu 14

- [x] Tabel ≥5 test case (8 kasus) dengan 4 kondisi
- [x] Bug Log P0/P1/P2
- [x] Perbaikan bug kritis + regresi
- [x] `flutter analyze` bersih & `flutter test` lulus
- [x] Minimal 2 commit ter-push
- [ ] Bukti screenshot Chrome DevTools Offline — **tidak dibuat**; pengganti yang setara dan lebih deterministik ada pada test otomatis TC-07/TC-08
