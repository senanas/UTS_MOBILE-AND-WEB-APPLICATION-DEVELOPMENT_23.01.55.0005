# Bug Log — Minggu 14 & 15 (ChronoStore)

Hasil audit sebelum UAS. Prioritas mengikuti modul: **P0 = kritis**, **P1 = tinggi**, **P2 = sedang**.
Semua bug di bawah sudah diperbaiki dan dikunci dengan test/regresi.

| ID | Prioritas | Berkas | Masalah & langkah reproduksi | Perbaikan | Status |
|---|---|---|---|---|---|
| BUG-01 | **P0 · Kritis** | `firestore.rules` | Pendaftar bisa menulis `users/{uid}` dengan `peran: 'admin'` langsung lewat Console/REST. Repro: daftar akun biasa → REST API `set` dokumen sendiri dengan `peran: admin` → aplikasi menampilkan menu Admin. | `allow create` kini mewajibkan `peran != 'admin'` untuk pendaftar biasa; hanya email bootstrap (`admin@chronostore.com`) atau admin yang boleh membuat akun admin. `update` sudah memblokir perubahan `peran` oleh non-admin. | ✅ Fixed |
| BUG-02 | **P1 · Tinggi** | `kelola_pesanan_screen.dart`, `transaction_screen.dart`, `models/transaction.dart` | Admin membatalkan pesanan hanya dengan dialog ya/tanpa alasan. Pelanggan melihat status "Dibatalkan" tetapi tidak tahu sebabnya, lalu mengulang pesanan. | Dialog `mintaAlasanPembatalan()` mewajibkan alasan ≥ 5 karakter; field `catatan_admin` ditulis ke Firestore dan ditampilkan di riwayat/pesanan pelanggan. Provider menolak alasan < 5 karakter (TC-07). | ✅ Fixed |
| BUG-03 | **P1 · Tinggi** | `README.md` | Cuplikan Security Rules di README masih `allow read, write: if request.auth != null` (ketinggalan dari implementasi RBAC), URL publik tidak ada di bagian atas, dan tidak ada perintah deploy. Penguji bisa salah menilai keamanan & gagal mencoba aplikasi. | README diperbarui: URL `*.web.app` di atas, cuplikan rules RBAC yang benar, tabel peran, urutan build/deploy, panduan aktivasi admin. | ✅ Fixed |
| BUG-04 | **P1 · Tinggi** | `layanan_memori.dart`, `test/pengujian_skenario_test.dart` | Tombol "Coba Lagi" sudah ada tetapi tidak ada uji deterministik untuk error state; uji lama bernama "refresh setelah error" hanya menambah data, bukan memicu galat. | `LayananMemori` kini punya `gagalMuat`/`gagalTulis` + `aturSimulasiGagal()`. TC-05 dan TC-06 mengunci error state, tombol pemulihan, dan kegagalan tulis. | ✅ Fixed |
| BUG-05 | **P2 · Sedang** | `dashboard_screen.dart`, `utils/metrik_bisnis.dart` | Dashboard hanya menampilkan stok/garansi; tidak ada KPI alur bisnis (antrean persetujuan, tingkat persetujuan, pelanggan terlayani, utilisasi produk). | Fungsi murni `hitungMetrikBisnis()` + 4 kartu KPI Penjualan di Dashboard dari data `transactions` nyata; 7 unit test. | ✅ Fixed |
| BUG-06 | **P2 · Sedang** | `test/` | Jumlah test 35, di bawah target 51 pada materi Minggu 15. | Ditambahkan 16 test (7 skenario 4-kondisi + 7 KPI + 2 regresi alasan) → 51 test lulus. | ✅ Fixed |

## Regresi hijau

- `flutter analyze` → 0 issues
- `flutter test` → 51/51 lulus
- `flutter build web --release` → sukses
- `firestore.rules` → RBAC + anti self-promotion

Bukti test case: [TEST_CASE_MINGGU_14_15.md](TEST_CASE_MINGGU_14_15.md)
