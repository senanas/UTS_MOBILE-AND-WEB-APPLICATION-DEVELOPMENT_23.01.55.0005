import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/transaction.dart';
import '../services/layanan_chronostore.dart';

/// State halaman **Kelola Pesanan** (khusus Admin).
///
/// Mendengar seluruh dokumen `transactions` secara real-time, menyediakan
/// statistik/status filter, serta menjalankan aksi konfirmasi pembayaran /
/// pembatalan pesanan. Semua tulisan diverifikasi Admin oleh Firestore Rules.
class KelolaPesananProvider extends ChangeNotifier {
  final LayananChronoStore _layanan;

  StreamSubscription<List<Transaction>>? _langganan;
  List<Transaction> _semua = const [];
  bool _memuat = true;
  bool _sibuk = false;
  String? _error;

  KelolaPesananProvider(this._layanan);

  List<Transaction> get semua => _semua;
  bool get memuat => _memuat;
  bool get sibuk => _sibuk;
  String? get error => _error;

  int get jumlahMenunggu =>
      _semua.where((t) => t.status == TransactionStatus.pending).length;

  int get jumlahSelesai =>
      _semua.where((t) => t.status == TransactionStatus.completed).length;

  int get jumlahDibatalkan =>
      _semua.where((t) => t.status == TransactionStatus.cancelled).length;

  int get totalPendapatan => _semua
      .where((t) => t.status == TransactionStatus.completed)
      .fold<int>(0, (sum, t) => sum + t.totalPrice);

  /// Mulai mendengar koleksi `transactions`. Aman dipanggil ulang.
  void mulai() {
    _langganan?.cancel();
    _langganan = null;
    _memuat = true;
    _error = null;
    _langganan = _layanan.streamSemuaTransaksi().listen(
      (daftar) {
        if (_langganan == null) return;
        _semua = List<Transaction>.unmodifiable(daftar);
        _memuat = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('Gagal memuat pesanan: $e');
        _memuat = false;
        _error = 'Gagal memuat pesanan dari Firestore. '
            'Periksa koneksi dan Rules.';
        notifyListeners();
      },
    );
    notifyListeners();
  }

  /// Ubah status sebuah pesanan. Mengembalikan pesan error atau null jika
  /// berhasil. Optimistis: daftar lokal diperbarui lebih dulu agar UI cepat.
  Future<String?> ubahStatus(
    String id,
    TransactionStatus status, {
    String catatanAdmin = '',
  }) async {
    if (_sibuk) return 'Sedang memproses pesanan lain.';
    final target = _semua.where((t) => t.id == id).firstOrNull;
    if (target == null) return 'Pesanan tidak ditemukan.';
    if (target.status == status) return null;
    if (status == TransactionStatus.cancelled &&
        catatanAdmin.trim().length < 5) {
      return 'Alasan pembatalan wajib minimal 5 karakter.';
    }

    _sibuk = true;
    notifyListeners();

    final lama = target.status;
    _gantiLokal(id, status);
    try {
      await _layanan.ubahStatusTransaksi(
        id,
        status,
        catatanAdmin: catatanAdmin,
      );
      return null;
    } catch (e) {
      debugPrint('Gagal mengubah status pesanan $id: $e');
      _gantiLokal(id, lama); // rollback
      return 'Gagal mengubah status pesanan. Periksa Rules Firestore.';
    } finally {
      _sibuk = false;
      notifyListeners();
    }
  }

  void _gantiLokal(String id, TransactionStatus status) {
    _semua = _semua.map((t) => t.id == id ? t.copyWith(status: status) : t)
        .toList();
    notifyListeners();
  }

  @override
  void dispose() {
    _langganan?.cancel();
    super.dispose();
  }
}
