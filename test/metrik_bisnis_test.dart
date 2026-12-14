import 'package:flutter_test/flutter_test.dart';
import 'package:jam_tangan/models/transaction.dart';
import 'package:jam_tangan/models/watch.dart';
import 'package:jam_tangan/utils/metrik_bisnis.dart';

Watch jam(String id, String nama) => Watch(
      id: id,
      name: nama,
      brand: 'Seiko',
      model: 'Test',
      movementType: WatchType.automatic,
      price: 100000,
      stock: 10,
      serialNumber: 'SN-$id',
      createdAt: DateTime(2026, 12, 1),
    );

Transaction pesanan(
  String id,
  String uid,
  String watchId,
  TransactionStatus status, {
  int quantity = 1,
}) =>
    Transaction(
      id: id,
      watchId: watchId,
      watchName: watchId,
      quantity: quantity,
      unitPrice: 100000,
      totalPrice: 100000 * quantity,
      transactionDate: DateTime(2026, 12, 10),
      customerName: uid,
      userId: uid,
      status: status,
    );

void main() {
  group('hitungMetrikBisnis', () {
    test('koleksi kosong menghasilkan seluruh KPI nol', () {
      final m = hitungMetrikBisnis(transaksi: const [], jam: const []);
      expect(m.totalPesanan, 0);
      expect(m.perluKeputusan, 0);
      expect(m.tingkatPersetujuan, 0.0);
      expect(m.pelangganTerlayani, 0);
      expect(m.totalPendapatan, 0);
      expect(m.produkTerlaris, isNull);
    });

    test('hitung total pesanan dan antrean perlu keputusan', () {
      final m = hitungMetrikBisnis(
        transaksi: [
          pesanan('t1', 'u1', 'w1', TransactionStatus.pending),
          pesanan('t2', 'u2', 'w1', TransactionStatus.pending),
          pesanan('t3', 'u3', 'w2', TransactionStatus.completed),
        ],
        jam: [jam('w1', 'Jam A'), jam('w2', 'Jam B')],
      );
      expect(m.totalPesanan, 3);
      expect(m.perluKeputusan, 2);
      expect(m.selesai, 1);
    });

    test('tingkat persetujuan = selesai / (selesai + batal) x 100', () {
      final m = hitungMetrikBisnis(
        transaksi: [
          pesanan('t1', 'u1', 'w1', TransactionStatus.completed),
          pesanan('t2', 'u2', 'w1', TransactionStatus.completed),
          pesanan('t3', 'u3', 'w1', TransactionStatus.cancelled),
          pesanan('t4', 'u4', 'w1', TransactionStatus.pending),
        ],
        jam: [jam('w1', 'Jam A')],
      );
      expect(m.tingkatPersetujuan, closeTo(66.67, 0.01));
      expect(m.dibatalkan, 1);
    });

    test('pelanggan terlayani dihitung unik dari pesanan selesai', () {
      final m = hitungMetrikBisnis(
        transaksi: [
          pesanan('t1', 'u1', 'w1', TransactionStatus.completed),
          pesanan('t2', 'u1', 'w2', TransactionStatus.completed),
          pesanan('t3', 'u2', 'w1', TransactionStatus.completed),
          pesanan('t4', 'u3', 'w1', TransactionStatus.pending),
        ],
        jam: [jam('w1', 'Jam A'), jam('w2', 'Jam B')],
      );
      expect(m.pelangganTerlayani, 2);
    });

    test('pendapatan hanya menjumlah pesanan selesai', () {
      final m = hitungMetrikBisnis(
        transaksi: [
          pesanan('t1', 'u1', 'w1', TransactionStatus.completed, quantity: 2),
          pesanan('t2', 'u2', 'w1', TransactionStatus.pending, quantity: 5),
          pesanan('t3', 'u3', 'w1', TransactionStatus.cancelled, quantity: 3),
        ],
        jam: [jam('w1', 'Jam A')],
      );
      expect(m.totalPendapatan, 200000);
    });

    test('utilisasi per jam urut terbanyak dan memakai nama master', () {
      final m = hitungMetrikBisnis(
        transaksi: [
          pesanan('t1', 'u1', 'w1', TransactionStatus.completed, quantity: 1),
          pesanan('t2', 'u2', 'w2', TransactionStatus.pending, quantity: 3),
          pesanan('t3', 'u3', 'w1', TransactionStatus.completed, quantity: 2),
          pesanan('t4', 'u4', 'w2', TransactionStatus.cancelled, quantity: 9),
        ],
        jam: [jam('w1', 'Jam A'), jam('w2', 'Jam B')],
      );
      expect(m.utilisasiPerJam, hasLength(2));
      expect(m.utilisasiPerJam.first.idJam, 'w1');
      expect(m.utilisasiPerJam.first.namaJam, 'Jam A');
      expect(m.utilisasiPerJam.first.jumlahUnit, 3);
      expect(m.utilisasiPerJam.last.jumlahUnit, 3);
    });

    test('produk terlaris memakai id bila master sudah dihapus', () {
      final m = hitungMetrikBisnis(
        transaksi: [
          pesanan('t1', 'u1', 'w-hilang', TransactionStatus.completed),
        ],
        jam: const [],
      );
      expect(m.produkTerlaris?.namaJam, 'w-hilang');
    });
  });
}
