import 'package:flutter_test/flutter_test.dart';
import 'package:jam_tangan/models/transaction.dart';
import 'package:jam_tangan/providers/kelola_pesanan_provider.dart';
import 'package:jam_tangan/providers/watch_provider.dart';
import 'package:jam_tangan/services/layanan_chronostore.dart';
import 'package:jam_tangan/services/layanan_memori.dart';
import 'package:jam_tangan/services/validation_service.dart';

/// Test case Minggu 14 — empat kondisi uji wajib:
/// input benar, input salah, data kosong, dan koneksi gagal.
/// Semua memakai [LayananMemori] dengan simulasi gagal deterministik.
void main() {
  late LayananMemori layanan;

  setUp(() => layanan = LayananMemori());
  tearDown(() => layanan.dispose());

  Future<void> seedSatuJam() => layanan.isiJamAwalJikaKosong();

  Future<String> buatPesanan() async {
    await seedSatuJam();
    final jam = (await layanan.streamDaftarJam().first).first;
    await layanan.tambahTransaksi(
      uid: 'u-1',
      namaPelanggan: 'Pelanggan Satu',
      watchId: jam.id,
      watchName: jam.name,
      quantity: 1,
      unitPrice: jam.price,
      totalPrice: jam.price,
      ongkir: 0,
    );
    return (await layanan.streamSemuaTransaksi().first).first.id;
  }

  test('TC-01 input benar: pesanan valid diterima dan stok berkurang', () async {
    await seedSatuJam();
    final jam = (await layanan.streamDaftarJam().first).first;

    await layanan.tambahTransaksi(
      uid: 'u-baru',
      namaPelanggan: 'Pembeli',
      watchId: jam.id,
      watchName: jam.name,
      quantity: 2,
      unitPrice: jam.price,
      totalPrice: jam.price * 2,
      ongkir: 0,
    );

    final transaksi = await layanan.streamSemuaTransaksi().first;
    final sisa = await layanan.streamDaftarJam().first;
    expect(transaksi, hasLength(1));
    expect(transaksi.first.status, TransactionStatus.pending);
    expect(sisa.first.stock, jam.stock - 2);
  });

  test('TC-02 input salah: pesanan ganda ditolak', () async {
    await seedSatuJam();
    final jam = (await layanan.streamDaftarJam().first).first;

    Future<void> pesan() => layanan.tambahTransaksi(
          uid: 'u-sama',
          namaPelanggan: 'Pembeli',
          watchId: jam.id,
          watchName: jam.name,
          quantity: 1,
          unitPrice: jam.price,
          totalPrice: jam.price,
          ongkir: 0,
        );

    await pesan();
    expect(pesan, throwsA(isA<TransaksiBentrokException>()));
    expect(await layanan.streamSemuaTransaksi().first, hasLength(1));
  });

  test('TC-03 input kosong: field wajib ditolak validators', () {
    expect(ValidationService.validateEmail('').isValid, isFalse);
    expect(ValidationService.validatePassword('').isValid, isFalse);
    expect(ValidationService.validateName('   ').isValid, isFalse);
  });

  test('TC-04 data kosong: katalog tanpa hasil cocok tetap aman', () async {
    await seedSatuJam();
    final prov = WatchProvider(layanan: layanan);
    await Future<void>.delayed(Duration.zero);
    prov.setSearchQuery('tidak-ada-produk-dengan-kata-kunci-ini');

    expect(prov.error, isNull);
    expect(prov.watches, isEmpty);

    prov.setSearchQuery('');
    expect(prov.watches, isNotEmpty);
    prov.dispose();
  });

  test('TC-05 koneksi gagal: error tampil lalu Coba Lagi memulihkan katalog',
      () async {
    layanan.dispose();
    layanan = LayananMemori(gagalMuat: true);

    final prov = WatchProvider(layanan: layanan);
    await Future<void>.delayed(Duration.zero);

    expect(prov.isLoading, isFalse);
    expect(prov.error, isNotNull,
        reason: 'Stream offline harus mengisi error state');
    expect(prov.watches, isEmpty);

    // Simulasi koneksi pulih + penekanan tombol "Coba Lagi".
    layanan.aturSimulasiGagal(gagalMuat: false);
    await layanan.isiJamAwalJikaKosong();
    await prov.refresh();
    await Future<void>.delayed(Duration.zero);

    expect(prov.error, isNull);
    expect(prov.watches, isNotEmpty);
    prov.dispose();
  });

  test('TC-06 koneksi gagal saat kirim: loading berhenti & data tidak berubah',
      () async {
    await seedSatuJam();
    final jam = (await layanan.streamDaftarJam().first).first;

    layanan.aturSimulasiGagal(gagalTulis: true);
    expect(
      () => layanan.tambahTransaksi(
        uid: 'u-offline',
        namaPelanggan: 'Pembeli',
        watchId: jam.id,
        watchName: jam.name,
        quantity: 1,
        unitPrice: jam.price,
        totalPrice: jam.price,
        ongkir: 0,
      ),
      throwsA(isA<StateError>()),
    );
    expect(await layanan.streamSemuaTransaksi().first, isEmpty);

    layanan.aturSimulasiGagal(gagalTulis: false);
    await layanan.tambahTransaksi(
      uid: 'u-offline',
      namaPelanggan: 'Pembeli',
      watchId: jam.id,
      watchName: jam.name,
      quantity: 1,
      unitPrice: jam.price,
      totalPrice: jam.price,
      ongkir: 0,
    );
    expect(await layanan.streamSemuaTransaksi().first, hasLength(1));
  });

  test('TC-07 alasan batal wajib >=5 karakter dan ikut tersimpan', () async {
    final id = await buatPesanan();
    final prov = KelolaPesananProvider(layanan);
    prov.mulai();
    await Future<void>.delayed(Duration.zero);

    expect(
      await prov.ubahStatus(id, TransactionStatus.cancelled,
          catatanAdmin: 'stok'),
      contains('5 karakter'),
    );
    expect(
      await prov.ubahStatus(id, TransactionStatus.cancelled,
          catatanAdmin:   'stok habis, silakan pesan lagi'),
      isNull,
    );

    final tersimpan = (await layanan.streamSemuaTransaksi().first).first;
    expect(tersimpan.status, TransactionStatus.cancelled);
    expect(tersimpan.catatanAdmin, 'stok habis, silakan pesan lagi');
    prov.dispose();
  });
}
