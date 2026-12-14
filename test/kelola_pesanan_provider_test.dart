import 'package:flutter_test/flutter_test.dart';
import 'package:jam_tangan/models/transaction.dart';
import 'package:jam_tangan/providers/kelola_pesanan_provider.dart';
import 'package:jam_tangan/services/layanan_memori.dart';

/// Test alur "Kelola Pesanan": pesanan baru menunggu konfirmasi, admin
/// mengonfirmasi / membatalkan, statistik dan filter mengikuti status terbaru.
void main() {
  late LayananMemori layanan;
  late KelolaPesananProvider prov;

  setUp(() {
    layanan = LayananMemori();
    prov = KelolaPesananProvider(layanan);
  });

  tearDown(() {
    prov.dispose();
    layanan.dispose();
  });

  Future<String> buatPesanan({
    required String uid,
    required String watchId,
    required String namaJam,
  }) async {
    await layanan.tambahTransaksi(
      uid: uid,
      namaPelanggan: 'Pelanggan $uid',
      watchId: watchId,
      watchName: namaJam,
      quantity: 1,
      unitPrice: 100000,
      totalPrice: 100000,
      ongkir: 0,
    );
    final semua = await layanan.streamSemuaTransaksi().first;
    return semua.firstWhere((t) => t.userId == uid).id;
  }

  setUp(() async {
    await layanan.isiJamAwalJikaKosong();
  });

  test('Pesanan baru berstatus pending dan masuk statistik menunggu',
      () async {
    await buatPesanan(uid: 'u1', watchId: 'w_1', namaJam: 'Seiko 5 Sports');
    prov.mulai();
    await Future<void>.delayed(Duration.zero);

    expect(prov.semua.length, 1);
    expect(prov.semua.first.status, TransactionStatus.pending);
    expect(prov.jumlahMenunggu, 1);
    expect(prov.jumlahSelesai, 0);
    expect(prov.totalPendapatan, 0);
  });

  test('Admin mengonfirmasi pesanan → status selesai & pendapatan bertambah',
      () async {
    final id = await buatPesanan(
        uid: 'u2', watchId: 'w_2', namaJam: 'Casio G-Shock');
    prov.mulai();
    await Future<void>.delayed(Duration.zero);

    final error = await prov.ubahStatus(id, TransactionStatus.completed);
    expect(error, isNull);
    expect(prov.jumlahMenunggu, 0);
    expect(prov.jumlahSelesai, 1);
    expect(prov.totalPendapatan, 100000);

    // Tersimpan permanen di layanan (Firestore pada aplikasi nyata).
    final tersimpan = await layanan.streamSemuaTransaksi().first;
    expect(tersimpan.firstWhere((t) => t.id == id).status,
        TransactionStatus.completed);
  });

  test('Admin membatalkan pesanan → status dibatalkan', () async {
    final id = await buatPesanan(
        uid: 'u3', watchId: 'w_4', namaJam: 'Timex Expedition');
    prov.mulai();
    await Future<void>.delayed(Duration.zero);

    final error = await prov.ubahStatus(
      id,
      TransactionStatus.cancelled,
      catatanAdmin: 'stok habis, silakan pesan lagi',
    );
    expect(error, isNull);
    expect(prov.jumlahDibatalkan, 1);
    expect(prov.jumlahMenunggu, 0);
  });

  test('Ubah status ke nilai yang sama diabaikan', () async {
    final id = await buatPesanan(
        uid: 'u4', watchId: 'w_6', namaJam: 'Casio Edifice');
    prov.mulai();
    await Future<void>.delayed(Duration.zero);

    await prov.ubahStatus(id, TransactionStatus.completed);
    final error = await prov.ubahStatus(id, TransactionStatus.completed);
    expect(error, isNull);
    expect(prov.jumlahSelesai, 1);
  });
}
