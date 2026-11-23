/// Kredensial & identitas akun administrator Toko Buku Novel.
///
/// Akun ini dibuat di Firebase Authentication (email + password) dan profilnya
/// disimpan di Firestore `users/{uid}` dengan `peran: 'admin'`.
/// Dipakai sebagai kontak resmi sekaligus akun masuk dengan hak akses admin.
const String emailAdmin = 'admin@toko.com';
const String passwordAdmin = 'admin123456';
const String namaAdmin = 'Admin Toko Buku Novel';
const String teleponAdmin = '0812-0000-0000';

/// Email Firebase Auth bersifat unik dan terverifikasi, sehingga aman dipakai
/// sebagai penentu peran di sisi klien untuk kebutuhan demo/tugas.
bool emailAdalahAdmin(String email) =>
    email.trim().toLowerCase() == emailAdmin;
