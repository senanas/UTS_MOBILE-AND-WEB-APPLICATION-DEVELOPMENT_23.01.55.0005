import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_item.dart';
import '../models/watch.dart';

/// Keranjang belanja persisten (tersimpan di perangkat lewat SharedPreferences).
///
/// Dipakai bersama dan tersedia untuk Admin maupun Pelanggan. Keranjang sengaja
/// tidak disimpan di Firestore: ini data sementara per perangkat, bukan pesanan.
/// Pesanan baru dibuat saat tombol **Lanjut Checkout** ditekan.
class CartProvider extends ChangeNotifier {
  static const _key = 'chronostore_keranjang';

  List<CartItem> _items = const [];
  bool _loaded = false;

  CartProvider() {
    // Mulai memuat segera supaya badge keranjang muncul tanpa menunggu halaman
    // tertentu dibuka. Widget yang peduli bisa tetap `await muat()`.
    muat();
  }

  List<CartItem> get items => List.unmodifiable(_items);
  bool get loaded => _loaded;
  bool get isEmpty => _items.isEmpty;
  bool get isNotEmpty => _items.isNotEmpty;

  /// Jumlah unit jam tangan (bukan jumlah baris produk).
  int get jumlahItem => _items.fold(0, (sum, item) => sum + item.quantity);

  int get subtotal => _items.fold(0, (sum, item) => sum + item.subtotal);

  /// Muat keranjang dari SharedPreferences. Aman dipanggil berulang kali.
  Future<void> muat() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? const <String>[];
    final hasil = <CartItem>[];
    for (final item in raw) {
      try {
        final decoded = jsonDecode(item) as Map<String, dynamic>;
        final cart = CartItem.fromJson(decoded);
        if (cart.watchId.isNotEmpty) hasil.add(cart);
      } catch (_) {
        // Entri rusak dilewati supaya keranjang lain tetap terbaca.
      }
    }
    _items = List.unmodifiable(hasil);
    _loaded = true;
    notifyListeners();
  }

  Future<void> _simpan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      _items.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }

  /// Tambah jam ke keranjang. Mengembalikan false bila stok tidak mencukupi.
  Future<bool> tambah(Watch watch, {int quantity = 1}) async {
    await muat();
    if (watch.isOutOfStock || quantity < 1) return false;

    final index = _items.indexWhere((item) => item.watchId == watch.id);
    if (index == -1) {
      final baru = CartItem.fromWatch(
        watch,
        quantity: quantity > watch.stock ? watch.stock : quantity,
      );
      _items = List.unmodifiable([..._items, baru]);
    } else {
      final lama = _items[index];
      final jumlahBaru = lama.quantity + quantity;
      if (jumlahBaru > watch.stock && lama.quantity >= watch.stock) {
        return false;
      }
      final diperbarui = lama.copyWith(
        quantity: jumlahBaru > watch.stock ? watch.stock : jumlahBaru,
        price: watch.price,
        stock: watch.stock,
        name: watch.name,
        brand: watch.brand,
        model: watch.model,
        imageUrl: watch.imageUrl,
      );
      _items = List.unmodifiable([
        ..._items.sublist(0, index),
        diperbarui,
        ..._items.sublist(index + 1),
      ]);
    }
    notifyListeners();
    try {
      await _simpan();
    } catch (e) {
      debugPrint('Gagal menyimpan keranjang: $e');
    }
    return true;
  }

  /// Ubah jumlah satu baris. Jumlah <= 0 otomatis menghapus baris tersebut.
  Future<void> ubahJumlah(String watchId, int quantity) async {
    await muat();
    if (quantity <= 0) {
      await hapus(watchId);
      return;
    }
    final index = _items.indexWhere((item) => item.watchId == watchId);
    if (index == -1) return;

    final lama = _items[index];
    final dibatasi = quantity > lama.stock ? lama.stock : quantity;
    final diperbarui = lama.copyWith(quantity: dibatasi);
    _items = List.unmodifiable([
      ..._items.sublist(0, index),
      diperbarui,
      ..._items.sublist(index + 1),
    ]);
    notifyListeners();
    await _simpan();
  }

  Future<void> hapus(String watchId) async {
    await muat();
    _items = List.unmodifiable(
      _items.where((item) => item.watchId != watchId).toList(),
    );
    notifyListeners();
    await _simpan();
  }

  /// Kosongkan keranjang setelah checkout berhasil.
  Future<void> bersihkan() async {
    _items = const [];
    notifyListeners();
    await _simpan();
  }
}
