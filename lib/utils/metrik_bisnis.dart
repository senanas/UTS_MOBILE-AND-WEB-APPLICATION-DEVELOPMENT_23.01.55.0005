import '../models/transaction.dart';
import '../models/watch.dart';

/// Satu baris utilisasi produk: jumlah unit yang dipesan per jam tangan.
class UtilisasiJam {
  final String idJam;
  final String namaJam;
  final int jumlahUnit;

  const UtilisasiJam({
    required this.idJam,
    required this.namaJam,
    required this.jumlahUnit,
  });
}

/// Hasil KPI bisnis murni — tidak bergantung pada Flutter widget / Firestore,
/// sehingga bisa di-unit-test seperti contoh `lib/utils/metrik_bisnis.dart`
/// pada modul Minggu 15.
class MetrikBisnis {
  /// Jumlah seluruh pesanan (semua status).
  final int totalPesanan;

  /// Pesanan yang masih menunggu keputusan admin (pintasan antrean).
  final int perluKeputusan;

  final int selesai;
  final int dibatalkan;

  /// Selesai / (Selesai + Dibatalkan) × 100. Nol bila belum ada keputusan.
  final double tingkatPersetujuan;

  /// Jumlah akun pelanggan unik yang pesanannya sudah selesai.
  final int pelangganTerlayani;

  /// Total nilai pesanan yang sudah selesai.
  final int totalPendapatan;

  /// Urutan produk terlaris (terbanyak lebih dulu).
  final List<UtilisasiJam> utilisasiPerJam;

  const MetrikBisnis({
    required this.totalPesanan,
    required this.perluKeputusan,
    required this.selesai,
    required this.dibatalkan,
    required this.tingkatPersetujuan,
    required this.pelangganTerlayani,
    required this.totalPendapatan,
    required this.utilisasiPerJam,
  });

  /// Produk dengan utilisasi tertinggi, atau `null` bila belum ada pesanan.
  UtilisasiJam? get produkTerlaris =>
      utilisasiPerJam.isEmpty ? null : utilisasiPerJam.first;
}

/// Hitung seluruh KPI dari daftar transaksi dan master produk.
MetrikBisnis hitungMetrikBisnis({
  required List<Transaction> transaksi,
  required List<Watch> jam,
}) {
  final perlu = transaksi
      .where((t) => t.status == TransactionStatus.pending)
      .length;
  final selesaiList =
      transaksi.where((t) => t.status == TransactionStatus.completed).toList();
  final dibatalkan =
      transaksi.where((t) => t.status == TransactionStatus.cancelled).length;

  final keputusan = selesaiList.length + dibatalkan;
  final tingkatPersetujuan = keputusan == 0
      ? 0.0
      : (selesaiList.length / keputusan) * 100.0;

  final pelangganTerlayani =
      selesaiList.map((t) => t.userId).toSet().length;
  final totalPendapatan = selesaiList.fold<int>(
    0,
    (jumlah, t) => jumlah + t.totalPrice,
  );

  final namaJam = <String, String>{
    for (final w in jam) w.id: w.name,
  };
  final pemakaian = <String, int>{};
  for (final t in transaksi) {
    if (t.status == TransactionStatus.cancelled) continue;
    pemakaian[t.watchId] = (pemakaian[t.watchId] ?? 0) + t.quantity;
  }
  final utilisasi = pemakaian.entries
      .map(
        (e) => UtilisasiJam(
          idJam: e.key,
          namaJam: namaJamUntuk(e.key, namaJam),
          jumlahUnit: e.value,
        ),
      )
      .toList()
    ..sort((a, b) {
      final banding = b.jumlahUnit.compareTo(a.jumlahUnit);
      return banding != 0 ? banding : a.namaJam.compareTo(b.namaJam);
    });

  return MetrikBisnis(
    totalPesanan: transaksi.length,
    perluKeputusan: perlu,
    selesai: selesaiList.length,
    dibatalkan: dibatalkan,
    tingkatPersetujuan: tingkatPersetujuan,
    pelangganTerlayani: pelangganTerlayani,
    totalPendapatan: totalPendapatan,
    utilisasiPerJam: utilisasi,
  );
}

/// Nama produk untuk ditampilkan; memakai id bila master sudah dihapus.
String namaJamUntuk(String id, Map<String, String> nama) =>
    nama[id] ?? id;
