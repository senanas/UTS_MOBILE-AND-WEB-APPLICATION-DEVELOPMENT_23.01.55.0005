import 'package:flutter_test/flutter_test.dart';
import 'package:jam_tangan/models/payment_method.dart';
import 'package:jam_tangan/models/watch.dart';
import 'package:jam_tangan/providers/cart_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Test keranjang belanja tanpa Firebase: memakai SharedPreferences palsu.
void main() {
  late Watch jam;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    jam = Watch(
      id: 'w_test',
      name: 'Seiko Test',
      brand: 'Seiko',
      model: 'Sport',
      movementType: WatchType.automatic,
      price: 1000000,
      stock: 5,
      serialNumber: 'S-001',
      createdAt: DateTime(2026, 11, 30),
    );
  });

  Watch jamDenganStok(int stock) => jam.copyWith(stock: stock);

  test('Tambah produk menggabungkan quantity dan menghitung subtotal', () async {
    final prov = CartProvider();
    await prov.muat();

    expect(await prov.tambah(jam), true);
    expect(await prov.tambah(jam, quantity: 2), true);

    expect(prov.items.length, 1);
    expect(prov.jumlahItem, 3);
    expect(prov.subtotal, 3000000);
    prov.dispose();
  });

  test('Quantity dibatasi sampai stok dan stok habis ditolak', () async {
    final prov = CartProvider();
    await prov.muat();

    expect(await prov.tambah(jamDenganStok(2)), true);
    expect(await prov.tambah(jamDenganStok(2), quantity: 3), true);
    expect(prov.jumlahItem, 2, reason: 'Tidak boleh melebihi stok');

    // Provider baru membaca SharedPreferences yang sama; kosongkan dulu agar
    // keranjang dari provider sebelumnya tidak ikut terbaca.
    SharedPreferences.setMockInitialValues({});
    final habis = CartProvider();
    await habis.muat();
    expect(await habis.tambah(jamDenganStok(0)), false);
    expect(habis.isEmpty, true);

    prov.dispose();
    habis.dispose();
  });

  test('Keranjang bertahan setelah provider dibuat ulang (SharedPreferences)',
      () async {
    final pertama = CartProvider();
    await pertama.muat();
    await pertama.tambah(jam, quantity: 2);
    pertama.dispose();

    final kedua = CartProvider();
    await kedua.muat();
    expect(kedua.jumlahItem, 2);
    expect(kedua.items.single.name, 'Seiko Test');

    await kedua.ubahJumlah(jam.id, 1);
    expect(kedua.jumlahItem, 1);

    await kedua.hapus(jam.id);
    expect(kedua.isEmpty, true);
    kedua.dispose();
  });

  test('Metode pembayaran dikenali dari label yang tersimpan', () {
    expect(
      MetodePembayaran.dariLabel(MetodePembayaran.eWallet.label),
      MetodePembayaran.eWallet,
    );
    expect(MetodePembayaran.dariLabel('label lama'), isNull);
    expect(MetodePembayaran.values.length, 3);
  });
}
