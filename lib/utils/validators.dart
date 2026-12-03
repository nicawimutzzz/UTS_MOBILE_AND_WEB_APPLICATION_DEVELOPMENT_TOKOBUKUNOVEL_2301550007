/// Validasi email sederhana
String? validateEmail(String? value) {
  if (value == null || value.isEmpty) {
    return 'Email tidak boleh kosong';
  }
  if (!value.contains('@') || !value.contains('.')) {
    return 'Format email tidak valid';
  }
  return null;
}

/// Validasi kata sandi
String? validatePassword(String? value) {
  if (value == null || value.isEmpty) {
    return 'Kata sandi tidak boleh kosong';
  }
  if (value.length < 6) {
    return 'Kata sandi minimal 6 karakter';
  }
  return null;
}

/// Validasi field wajib
String? validateRequired(String? value, String fieldName) {
  if (value == null || value.isEmpty) {
    return '$fieldName tidak boleh kosong';
  }
  return null;
}

/// Validasi angka positif
String? validatePositiveInt(String? value, String fieldName) {
  if (value == null || value.isEmpty) {
    return '$fieldName tidak boleh kosong';
  }
  final n = int.tryParse(value);
  if (n == null || n < 0) {
    return '$fieldName harus angka positif';
  }
  return null;
}

/// Nama penerima: wajib dan minimal 3 karakter.
String? validateNamaPenerima(String? value) {
  final teks = value?.trim() ?? '';
  if (teks.isEmpty) return 'Nama penerima tidak boleh kosong';
  if (teks.length < 3) return 'Nama penerima minimal 3 karakter';
  return null;
}

/// Nomor HP/WhatsApp: wajib angka, minimal 9 digit, maksimal 15 digit.
/// Boleh diawali +62 dan mengandung spasi/tanda hubung/kurung.
String? validateTelepon(String? value) {
  final teks = value?.trim() ?? '';
  if (teks.isEmpty) return 'No. HP / WhatsApp tidak boleh kosong';
  if (!RegExp(r'^[0-9+\s()\-]+$').hasMatch(teks)) {
    return 'No. HP hanya boleh angka, +, spasi, dan tanda hubung';
  }
  final digit = teks.replaceAll(RegExp(r'[^0-9]'), '');
  if (digit.length < 9) {
    return 'No. HP minimal 9 angka (saat ini ${digit.length})';
  }
  if (digit.length > 15) return 'No. HP maksimal 15 angka';
  return null;
}

/// Alamat pengiriman: wajib dan cukup lengkap (minimal 10 karakter).
String? validateAlamat(String? value) {
  final teks = value?.trim() ?? '';
  if (teks.isEmpty) return 'Alamat tidak boleh kosong';
  if (teks.length < 10) return 'Alamat terlalu singkat (minimal 10 karakter)';
  return null;
}

/// Kota: wajib dan minimal 2 karakter.
String? validateKota(String? value) {
  final teks = value?.trim() ?? '';
  if (teks.isEmpty) return 'Kota tidak boleh kosong';
  if (teks.length < 2) return 'Nama kota minimal 2 karakter';
  return null;
}

/// Kode pos Indonesia: tepat 5 angka.
String? validateKodePos(String? value) {
  final teks = value?.trim() ?? '';
  if (teks.isEmpty) return 'Kode pos tidak boleh kosong';
  if (!RegExp(r'^\d{5}$').hasMatch(teks)) {
    return 'Kode pos harus 5 angka, contoh: 40132';
  }
  return null;
}
