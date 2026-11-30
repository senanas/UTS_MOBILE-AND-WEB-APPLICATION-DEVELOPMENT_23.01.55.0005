import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/user_account.dart';
import '../repositories/auth_repository.dart';
import '../services/auth_error.dart';
import '../services/kebijakan_peran.dart';
import '../services/layanan_chronostore.dart';
import '../services/layanan_firestore.dart';

/// State management autentikasi. Peran kini berasal dari `users/{uid}`
/// di Cloud Firestore (Minggu 10), bukan lagi sekadar penyimpanan lokal.
class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepo;
  final LayananChronoStore _layanan;

  UserAccount? _currentUser;
  bool _isLoading = false;
  bool _roleLoaded = false;
  String? _error;

  AuthProvider({LayananChronoStore? layanan})
      : _layanan = layanan ?? LayananFirestore(),
        _authRepo = AuthRepository(layanan: layanan) {
    _currentUser = _authRepo.currentUser;
    _authRepo.authState.listen((user) {
      _currentUser = user;
      _roleLoaded = true;
      notifyListeners();
    });
  }

  UserAccount? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.role == UserRole.admin;
  bool get isCustomer => _currentUser?.role == UserRole.customer;
  bool get isLoading => _isLoading;
  /// True setelah peran dibaca dari Firestore (bukan hanya dari cache).
  /// AuthGate menunggu flag ini sebelum menampilkan MainShell agar role
  /// tidak sempat bernilai default "Pelanggan" saat refresh browser.
  bool get isRoleLoaded => _roleLoaded;
  String? get error => _error;

  /// Login dengan email + password, menunggu jawaban Firebase.
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _currentUser = await _authRepo.login(email: email, password: password);
      _roleLoaded = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = AuthError.message(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Terjadi kesalahan. Coba lagi.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Register akun baru.
  ///
  /// Pendaftaran publik SELALU menghasilkan akun Pelanggan: parameter `role`
  /// dipertahankan untuk kompatibilitas pemanggil lama, tetapi diabaikan
  /// kecuali untuk email bootstrap admin (`KebijakanPeran`). Admin lain
  /// dipromosikan lewat halaman "Kelola Pengguna" oleh admin yang sudah ada.
  ///
  /// Setelah akun dibuat, katalog produk ikut dipastikan tersedia supaya
  /// pelanggan baru langsung melihat produk pada layar pertamanya (bukan
  /// halaman kosong). Kegagalan langkah ini tidak menggagalkan pendaftaran.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    UserRole role = UserRole.customer,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _currentUser = await _authRepo.register(
        name: name,
        email: email,
        password: password,
        role: KebijakanPeran.tentukan(email, UserRole.customer),
      );
      _roleLoaded = true;
      notifyListeners();

      // Siapkan koleksi produk bila masih kosong (tanpa memblokir UI lama).
      unawaited(_pastikanProdukAwal());
      return true;
    } on FirebaseAuthException catch (e) {
      _error = AuthError.message(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Terjadi kesalahan. Coba lagi.';
      _isLoading = false;
      notifyListeners();
      return false;
    } finally {
      if (_isLoading) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Panggil `isiJamAwalJikaKosong` dan telan error: produk awal bersifat
  /// pelengkap, bukan syarat berhasilnya pendaftaran.
  Future<void> _pastikanProdukAwal() async {
    try {
      await _layanan.pastikanProdukAwal();
    } catch (e) {
      debugPrint('Tidak dapat menyiapkan produk awal: $e');
    }
  }

  /// Status pengguna dikosongkan otomatis oleh aliran authState.
  /// Reset _roleLoaded agar AuthGate menunggu Firestore lagi saat login berikutnya.
  Future<void> logout() {
    _roleLoaded = false;
    notifyListeners();
    return _authRepo.logout();
  }

  /// Clear error.
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
