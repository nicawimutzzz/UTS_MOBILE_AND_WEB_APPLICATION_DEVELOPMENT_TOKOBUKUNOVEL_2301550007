import 'dart:async';

import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import '../services/layanan_firestore.dart';
import '../utils/auth_errors.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;

  /// Lapisan servis opsional (widget test boleh tanpa ini). Bila ada, peran
  /// diambil dari `users/{uid}` — bukan dari email di sisi klien.
  final LayananTokoBuku? _layanan;
  StreamSubscription<User?>? _langganan;
  StreamSubscription<dynamic>? _langgananProfil;
  bool _ditutup = false;

  User? _user;
  AuthStatus _status = AuthStatus.initial;
  String _errorMessage = '';

  AuthProvider(this._authRepository, {LayananTokoBuku? layanan})
      : _layanan = layanan {
    // Minggu 9: dengarkan perubahan status login.
    // Firebase mengirim user yang masih aktif saat aplikasi dibuka ulang,
    // sehingga sesi bertahan setelah browser di-refresh.
    _langganan = _authRepository.authStateChanges.listen((user) {
      _user = user;
      _dengarkanProfil(user);
      if (_status != AuthStatus.loading && _status != AuthStatus.error) {
        _status = user != null
            ? AuthStatus.authenticated
            : AuthStatus.unauthenticated;
      }
      _notifyAman();
    });
  }

  /// RBAC lapis 2: peran pengguna diambil dari dokumen `users/{uid}`.
  /// Profil yang belum ada tidak mengubah peran sementara dari Auth.
  void _dengarkanProfil(User? user) {
    _langgananProfil?.cancel();
    _langgananProfil = null;
    if (user == null || _layanan == null) return;
    final uid = user.id;
    _langgananProfil = _layanan!.streamProfil(uid).listen((profil) {
      if (_ditutup || _user == null || _user!.id != uid || profil == null) {
        return;
      }
      _user = User(
        id: _user!.id,
        nama: profil.namaLengkap.isNotEmpty ? profil.namaLengkap : _user!.nama,
        email: profil.email.isNotEmpty ? profil.email : _user!.email,
        password: _user!.password,
        peran: profil.peran,
      );
      _notifyAman();
    });
  }

  User? get user => _user;
  AuthStatus get status => _status;
  String get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;
  bool get isPemilik => _user?.isPemilik ?? false;

  /// Dipakai StreamBuilder pada app.dart (Latihan 3).
  Stream<User?> get authStateChanges => _authRepository.authStateChanges;

  Future<void> login(String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final user = await _authRepository.login(email, password);
      if (user != null) {
        _user = user;
        _dengarkanProfil(user);
        _status = AuthStatus.authenticated;
      } else {
        _errorMessage = 'Email atau password salah';
        _status = AuthStatus.error;
      }
    } on AuthFailure catch (e) {
      _errorMessage = e.pesan;
      _status = AuthStatus.error;
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan. Silakan coba lagi.';
      _status = AuthStatus.error;
    }
    notifyListeners();
  }

  Future<bool> register(String nama, String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final user = await _authRepository.register(nama, email, password);
      if (user != null) {
        _user = user;
        _dengarkanProfil(user);
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      }
      _errorMessage = 'Email sudah terdaftar. Silakan masuk.';
      _status = AuthStatus.error;
    } on AuthFailure catch (e) {
      _errorMessage = e.pesan;
      _status = AuthStatus.error;
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan. Silakan coba lagi.';
      _status = AuthStatus.error;
    }
    notifyListeners();
    return false;
  }

  /// Lupa kata sandi: email reset dikirim oleh Firebase Authentication.
  Future<bool> resetPassword(String email) async {
    _errorMessage = '';
    notifyListeners();
    try {
      final berhasil = await _authRepository.resetPassword(email.trim());
      if (!berhasil) {
        _errorMessage = 'Gagal mengirim tautan reset kata sandi';
      }
      notifyListeners();
      return berhasil;
    } on AuthFailure catch (e) {
      _errorMessage = e.pesan;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Gagal mengirim email. Periksa alamat email Anda.';
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _authRepository.logout();
    _langgananProfil?.cancel();
    _langgananProfil = null;
    _user = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = '';
    notifyListeners();
  }

  void resetStatus() {
    _status = AuthStatus.initial;
    _errorMessage = '';
    notifyListeners();
  }

  void _notifyAman() {
    Future.microtask(() {
      if (!_ditutup) notifyListeners();
    });
  }

  @override
  void dispose() {
    _ditutup = true;
    _langganan?.cancel();
    _langgananProfil?.cancel();
    super.dispose();
  }
}
