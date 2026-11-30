import 'package:flutter_test/flutter_test.dart';
import 'package:jam_tangan/models/user_account.dart';
import 'package:jam_tangan/providers/watch_provider.dart';
import 'package:jam_tangan/services/layanan_memori.dart';

/// Regression: akun pelanggan yang baru mendaftar harus langsung melihat
/// produk, baik saat koleksi sudah terisi maupun saat koleksi masih kosong.
void main() {
  late LayananMemori layanan;

  setUp(() => layanan = LayananMemori());
  tearDown(() => layanan.dispose());

  test('Pelanggan baru langsung menerima daftar produk dari stream', () async {
    await layanan.isiJamAwalJikaKosong();
    await layanan.simpanProfilSaatLogin(
      uid: 'uid-baru',
      email: 'baru@gmail.com',
      namaLengkap: 'Pelanggan Baru',
      peran: UserRole.customer,
    );

    final prov = WatchProvider(layanan: layanan);
    expect(prov.isLoading, isTrue);
    await Future<void>.delayed(Duration.zero);

    expect(prov.error, isNull);
    expect(prov.watches.length, 6,
        reason: 'Pelanggan baru harus melihat 6 produk awal');

    prov.dispose();
  });

  test('pastikanProdukAwal mengisi katalog walau koleksi masih kosong',
      () async {
    // Kondisi nyata: project baru, belum ada admin yang pernah login.
    expect((await layanan.streamDaftarJam().first), isEmpty);

    final berhasil = await layanan.pastikanProdukAwal();
    expect(berhasil, isTrue);

    // Akun pelanggan baru lalu mendaftar dan membuka katalog.
    await layanan.simpanProfilSaatLogin(
      uid: 'uid-customer',
      email: 'customer@gmail.com',
      namaLengkap: 'Customer',
      peran: UserRole.customer,
    );

    final prov = WatchProvider(layanan: layanan);
    await Future<void>.delayed(Duration.zero);

    expect(prov.watches.length, 6,
        reason: 'Katalog pelanggan tidak boleh kosong');
    prov.dispose();
  });

  test('refresh() membuat ulang langganan setelah error', () async {
    await layanan.isiJamAwalJikaKosong();
    final prov = WatchProvider(layanan: layanan);
    await Future<void>.delayed(Duration.zero);
    expect(prov.watches.length, 6);

    // Simulasi data bertambah setelah halaman dibuka.
    await layanan.tambahJam(
      (await layanan.streamDaftarJam().first).first.copyWith(
            id: '',
            name: 'Produk Baru',
            serialNumber: 'SN-BARU',
          ),
    );

    await prov.refresh();
    await Future<void>.delayed(Duration.zero);

    expect(prov.watches.length, 7,
        reason: 'Muat ulang harus menarik data terbaru dari koleksi');
    prov.dispose();
  });
}
