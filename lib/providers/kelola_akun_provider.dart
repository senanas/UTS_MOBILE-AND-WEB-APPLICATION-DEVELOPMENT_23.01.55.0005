import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/user_account.dart';
import '../services/layanan_chronostore.dart';

/// State untuk halaman **Kelola Pengguna** (khusus Admin).
///
/// Tugasnya satu: menampilkan semua dokumen `users` dari Firestore secara
/// real-time, lalu mempromosikan pelanggan menjadi admin atau menurunkannya
/// kembali. Perubahan langsung menulis field `peran`, sehingga akun yang
/// bersangkutan mendapat hak akses baru pada login berikutnya — tanpa perlu
/// membuka Firebase Console.
class KelolaAkunProvider extends ChangeNotifier {
  final LayananChronoStore _layanan;

  StreamSubscription<List<UserAccount>>? _langganan;
  List<UserAccount> _pengguna = const [];
  bool _memuat = true;
  bool _sibuk = false;
  String? _error;

  KelolaAkunProvider(this._layanan);

  List<UserAccount> get pengguna => _pengguna;
  bool get memuat => _memuat;

  /// True selama proses ubah peran berjalan (mencegah klik ganda).
  bool get sibuk => _sibuk;
  String? get error => _error;

  int get jumlahAdmin =>
      _pengguna.where((u) => u.role == UserRole.admin).length;

  int get jumlahPelanggan =>
      _pengguna.where((u) => u.role == UserRole.customer).length;

  /// Mulai mendengar collection `users`. Panggil sekali dari `initState`
  /// atau saat tab Kelola Pengguna pertama kali dibuka.
  void mulai() {
    _langganan?.cancel();
    _langganan = null;
    _memuat = true;
    _error = null;
    _langganan = _layanan.streamSemuaPengguna().listen(
      (daftar) {
        // Stream basi dari langganan lama diabaikan.
        if (_langganan == null) return;
        _pengguna = List<UserAccount>.unmodifiable(daftar);
        _memuat = false;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('Gagal memuat daftar pengguna: $e');
        _memuat = false;
        _error = 'Gagal memuat daftar pengguna dari Firestore.';
        notifyListeners();
      },
    );
    notifyListeners();
  }

  /// Ubah peran satu akun. Mengembalikan pesan error, atau null bila berhasil.
  Future<String?> ubahPeran(UserAccount akun, UserRole peran) async {
    if (_sibuk) return null;
    if (akun.role == peran) return null;
    _sibuk = true;
    _error = null;
    notifyListeners();
    try {
      await _layanan.perbaruiPeran(akun.id, peran);
      // Perbarui daftar lokal segera agar UI responsif walau snapshot
      // Firestore datang sedikit lebih lambat.
      _pengguna = _pengguna
          .map((u) => u.id == akun.id ? u.copyWith(role: peran) : u)
          .toList();
      return null;
    } catch (e) {
      debugPrint('Gagal mengubah peran ${akun.email}: $e');
      return 'Gagal mengubah peran. Periksa Rules Firestore dan koneksi.';
    } finally {
      _sibuk = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _langganan?.cancel();
    super.dispose();
  }
}
