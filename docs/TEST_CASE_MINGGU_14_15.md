# Tabel Test Case — Minggu 14 & 15 (ChronoStore)

Delapan skenario uji (melebihi minimal 5) yang mencakup **keempat kondisi wajib**:
input benar, input salah, data kosong, dan koneksi gagal. Setiap ekspektasi
ditulis terukur dan dibuktikan dengan `flutter test`.

| ID | Kondisi | Skenario uji | Ekspektasi terukur | Bukti otomatis |
|---|---|---|---|---|
| TC-01 | Input benar | Buat pesanan valid dengan stok mencukupi | 1 dokumen `transactions` bertambah, status `pending`, stok berkurang sesuai jumlah | `test/pengujian_skenario_test.dart` → `TC-01` |
| TC-02 | Input salah | Ulangi pesanan jam + akun + tanggal yang sama | `TransaksiBentrokException`, jumlah dokumen tetap 1 | `test/pengujian_skenario_test.dart` → `TC-02` |
| TC-03 | Input kosong | Kirim email, password, dan nama kosong | Ketiga validator mengembalikan `isValid == false` | `test/pengujian_skenario_test.dart` → `TC-03` |
| TC-04 | Data kosong | Cari kata kunci yang tidak cocok di katalog | `WatchProvider.watches` kosong, `error == null`, filter dibersihkan → data tampil lagi | `test/pengujian_skenario_test.dart` → `TC-04` |
| TC-05 | Koneksi gagal | `LayananMemori(gagalMuat: true)` saat katalog dibuka | `WatchProvider.error` terisi, daftar kosong; setelah `aturSimulasiGagal(gagalMuat: false)` + `refresh()` → error null & data tampil ("Coba Lagi") | `test/pengujian_skenario_test.dart` → `TC-05` |
| TC-06 | Koneksi gagal | `gagalTulis: true` saat Kirim pesanan | `StateError`, tidak ada dokumen baru; setelah pulih, pesanan berhasil dibuat | `test/pengujian_skenario_test.dart` → `TC-06` |
| TC-07 | Input salah | Admin membatalkan dengan alasan "stok" (< 5 karakter), lalu alasan valid | Provider menolak dengan pesan "5 karakter"; alasan valid tersimpan di `catatanAdmin` dan terbaca pelanggan | `test/pengujian_skenario_test.dart` → `TC-07` |
| TC-08 | Input benar | Hitung KPI dari 4 transaksi (2 selesai, 1 batal, 1 pending) | `tingkatPersetujuan == 66.67%`, `perluKeputusan == 1`, utilisasi terurut | `test/metrik_bisnis_test.dart` (7 test) |

## Ringkasan kuadran

| Kuadran | TC yang mencakup |
|---|---|
| Input benar | TC-01, TC-08 |
| Input salah | TC-02, TC-03, TC-07 |
| Data kosong | TC-04 |
| Koneksi gagal | TC-05, TC-06 |

## Cara menjalankan

```bash
flutter analyze
flutter test --no-pub
flutter build web --release
```

> Catatan: `HTTP_PROXY`/`HTTPS_PROXY` perlu dikosongkan bila `flutter_tester`
> gagal terhubung di lingkungan kampus.
