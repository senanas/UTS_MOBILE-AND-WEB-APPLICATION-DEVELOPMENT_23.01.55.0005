import 'package:flutter_test/flutter_test.dart';
import 'package:jam_tangan/models/transaction.dart';
import 'package:jam_tangan/providers/kelola_pesanan_provider.dart';
import 'package:jam_tangan/services/layanan_memori.dart';

/// Regresi tambahan untuk BUG-02: alasan pembatalan tidak boleh kosong dan
/// harus ikut tersimpan/terbaca saat model melewati Firestore (toMap/fromMap).
void main() {
  test('alasan kosong ditolak provider dan status tetap menunggu', () async {
    final layanan = LayananMemori();
    addTearDown(layanan.dispose);
    await layanan.isiJamAwalJikaKosong();
    final jam = (await layanan.streamDaftarJam().first).first;
    await layanan.tambahTransaksi(
      uid: 'u-1',
      namaPelanggan: 'Pembeli',
      watchId: jam.id,
      watchName: jam.name,
      quantity: 1,
      unitPrice: jam.price,
      totalPrice: jam.price,
      ongkir: 0,
    );
    final id = (await layanan.streamSemuaTransaksi().first).first.id;

    final prov = KelolaPesananProvider(layanan);
    prov.mulai();
    await Future<void>.delayed(Duration.zero);

    final error = await prov.ubahStatus(
      id,
      TransactionStatus.cancelled,
      catatanAdmin: '   ',
    );
    expect(error, contains('5 karakter'));
    expect(
      (await layanan.streamSemuaTransaksi().first).first.status,
      TransactionStatus.pending,
    );
    prov.dispose();
  });

  test('catatanAdmin bertahan setelah toMap/fromMap', () {
    final asli = Transaction(
      id: 't-1',
      watchId: 'w-1',
      watchName: 'Jam A',
      quantity: 1,
      unitPrice: 100000,
      totalPrice: 100000,
      transactionDate: DateTime(2026, 12, 10),
      customerName: 'Pembeli',
      userId: 'u-1',
      status: TransactionStatus.cancelled,
      catatanAdmin: 'stok habis, silakan pesan lagi',
    );

    final hasil = Transaction.fromMap(asli.toMap());
    expect(hasil.catatanAdmin, 'stok habis, silakan pesan lagi');
    expect(hasil.status, TransactionStatus.cancelled);
  });
}
