/// Metode pembayaran yang dipilih pelanggan saat checkout.
///
/// Ini adalah pilihan Pembayaran (simulasi untuk tugas UTS), bukan integrasi
/// payment gateway sungguhan. Label disimpan apa adanya di Firestore supaya
/// datanya tetap terbaca walau urutan enum berubah di kemudian hari.
enum MetodePembayaran {
  transferBank('Transfer Bank'),
  eWallet('E-Wallet'),
  cod('COD (Bayar di Tempat)');

  const MetodePembayaran(this.label);

  final String label;

  String get deskripsi {
    switch (this) {
      case MetodePembayaran.transferBank:
        return 'Transfer ke rekening toko, konfirmasi oleh admin';
      case MetodePembayaran.eWallet:
        return 'Bayar lewat dompet digital (GoPay / OVO / DANA)';
      case MetodePembayaran.cod:
        return 'Bayar tunai saat pesanan diterima';
    }
  }

  static MetodePembayaran? dariLabel(String? label) {
    if (label == null) return null;
    for (final nilai in MetodePembayaran.values) {
      if (nilai.label == label) return nilai;
    }
    return null;
  }
}
