# ChronoStore

Sistem Informasi Manajemen Toko Jam Tangan — aplikasi untuk mengelola stok, nomor seri, garansi, dan riwayat servis jam tangan. Proyek individu MK Mobile and Web Application Development, Kelas A1, Semester Ganjil 2026/2027.

## Identitas

- **Nama:** Maheswari Shafa Helga
- **NIM:** 23.01.55.0005
- **Kelas:** A1
- **Mata Kuliah:** Mobile and Web Application Development
- **Pengampu:** Jeffri Alfa Razaq & Dwi Budi Santoso

## Deskripsi Singkat

ChronoStore adalah sistem informasi yang membantu pemilik/admin toko jam tangan mengelola data produk, stok, nomor seri unik, riwayat servis, dan pengingat garansi. Aplikasi dibangun dengan Flutter dan berjalan di mobile (Android) maupun web (Chrome), dengan navigasi responsif (BottomNavigationBar untuk mobile, NavigationRail untuk web/tablet).

**Masalah yang diselesaikan:**
1. Pencatatan stok dan nomor seri yang manual dan rentan duplikasi
2. Informasi tipe mesin dan spesifikasi yang tidak terorganisir
3. Riwayat servis dan pengingat garansi yang tidak terkelola

**Pengguna utama:** Admin/pemilik toko jam tangan (CRUD produk, riwayat servis, pengingat). Pengguna sekunder: Pelanggan (katalog, pesan).

**Fitur penjualan:** keranjang belanja persisten khusus Pelanggan, checkout beberapa produk sekaligus, pilihan metode pembayaran (Transfer Bank / E-Wallet / COD), serta konfirmasi pesanan real-time oleh admin.

## Tautan

- **Desain Figma (Wireframe Minggu 4):** https://www.figma.com/design/dR2XS04F45XfPhO9x2LBrD/23.01.55.0005---SI-Manajemen-Jam-Tangan-Wireframe-Minggu-4?node-id=0-1&t=Wm5CuiVQ7ukApOV4-1
- **Repository GitHub:** https://github.com/senanas/UTS_MOBILE-AND-WEB-APPLICATION-DEVELOPMENT_23.01.55.0005
- **Tautan Youtube:** https://youtu.be/if99dzhRM3I?si=OG6yxaJx22rsuwbY

## Cara Menjalankan

```bash
# Pastikan Flutter SDK terpasang dan terdeteksi
flutter doctor

# Masuk ke folder project
cd jam_tangan

# Install dependencies
flutter pub get

# Jalankan di Chrome
flutter run -d chrome
```

### Akun Demo

Mulai Minggu 9 login memakai **Firebase Authentication**, sehingga akun demo lokal
(`admin@chronostore.id` / `pelanggan@chronostore.id`) sudah tidak berlaku. Buat akun
simulasi baru lewat halaman **Daftar**, lalu cek di Firebase Console
(Authentication → Users). Gunakan email dan password simulasi, jangan password asli Anda.

## Fitur Utama (MVP)

| No | Fitur | Prioritas | Status |
|----|-------|-----------|--------|
| 1 | Login & Register dengan validasi email/password | Must | ✅ |
| 2 | Dashboard ringkasan (total jam, stok, garansi aktif, stok habis) | Should | ✅ |
| 3 | CRUD jam tangan dengan validasi nomor seri unik | Must | ✅ |
| 4 | Detail jam tangan dengan info garansi | Should | ✅ |
| 5 | Riwayat servis per jam tangan (catat & tampilkan) | Must | ✅ |
| 6 | Pengingat garansi & servis (jatuh tempo <= 7 hari) | Should | ✅ |
| 7 | Katalog jam tangan untuk pelanggan dengan filter & pencarian | Must | ✅ |
| 8 | Transaksi/pesanan pelanggan | Should | ✅ |
| 9 | Integrasi Firebase (Auth + Firestore) | Won't (UAS) | ✅ Minggu 9 (Auth), Minggu 10 (Firestore) |
| 10 | Pembayaran online | Won't | — |
| 11 | Notifikasi WhatsApp | Won't | — |

## Tech Stack

| Komponen | Teknologi |
|----------|-----------|
| Framework | Flutter 3.47.7 (channel stable) |
| Bahasa | Dart 3.13.5 |
| State management | Provider (ChangeNotifier) |
| Target platform | Web (Chrome) — mobile responsive |
| Desain UI | Figma |
| Version control | Git + GitHub |
| Backend | Firebase Spark — Authentication (Minggu 9), Cloud Firestore (Minggu 10) |

## Struktur Database Firestore (Minggu 10)

Tiga collection aktif sesuai pemetaan ERD modul Minggu 10 (RoomBook → ChronoStore):

| Collection | Doc ID | Field utama |
|---|---|---|
| `users` | `uid` Firebase Auth | `id_pengguna`, `nama_lengkap`, `email`, `nomor_telepon`, `peran`, `dibuat_pada` |
| `watches` | kode jam (`w_1` …) | `id_jam`, `nama_jam`, `merek`, `model`, `jenis_mesin`, `harga`, `stok`, `nomor_seri`, `garansi_mulai`, `garansi_akhir`, `dibuat_pada` |
| `transactions` | auto-ID | `id_transaksi`, `id_pengguna`, `id_jam`, `nama_jam`, `nama_pelanggan`, `jumlah`, `harga_satuan`, `total_harga`, `tanggal`, `status`, `dibuat_pada` |

`nama_jam` sengaja **di-denormalisasi** ke `transactions` karena Firestore tidak
mendukung JOIN — daftar transaksi cukup satu kali baca. `service_records` masih di
memori lokal dan menyusul di Minggu 11.

Security Rules (sudah dipakai, **jangan** biarkan Test Mode terbuka):

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

Detail lengkap: [docs/PANDUAN_MINGGU_10_FIRESTORE.md](docs/PANDUAN_MINGGU_10_FIRESTORE.md)
· Rancangan awal: [docs/PROPOSAL_UTS_CHRONOSTORE.md](docs/PROPOSAL_UTS_CHRONOSTORE.md)

## Struktur Project

```
jam_tangan/
├── lib/
│   ├── main.dart                    # Entry point + MultiProvider
│   ├── app/
│   │   ├── theme.dart               # Tema gelap (emas #C9A227, Material 3)
│   │   └── constants.dart           # Konstanta & named routes
│   ├── models/                      # Watch, UserAccount, ServiceRecord, Transaction
│   ├── repositories/                # Repository pattern (mock_data → Firestore)
│   ├── providers/                   # AuthProvider, WatchProvider, ServiceProvider, TransactionProvider
│   ├── screens/                     # 11 halaman
│   │   ├── login_screen.dart        # Form login + validasi
│   │   ├── register_screen.dart     # Form registrasi
│   │   ├── main_shell.dart          # Navigasi antar 3 halaman utama
│   │   ├── dashboard_screen.dart    # Ringkasan admin / katalog pelanggan
│   │   ├── watch_list_screen.dart   # Daftar/katalog + filter + search
│   │   ├── watch_form_screen.dart   # Form tambah/edit (8 field, 4 jenis input)
│   │   ├── watch_detail_screen.dart # Detail + riwayat servis
│   │   ├── reminder_screen.dart     # Pengingat garansi & servis
│   │   ├── service_history_screen.dart
│   │   ├── transaction_screen.dart
│   │   └── transaction_form_screen.dart
│   ├── widgets/                     # AppScaffold, EmptyState, WatchCard, StatusBadge
│   ├── services/                    # ValidationService (7 validator)
│   └── utils/                       # DateUtils, IdGenerator
├── docs/
│   ├── PROPOSAL_UTS_CHRONOSTORE.md  # Proposal UTS lengkap
│   ├── PANDUAN_UTS_CHRONOSTORE.md   # Panduan video presentasi
│   ├── NARASI_VIDEO_UTS.md          # Teks narasi kedua video
│   ├── DESIGN_GUIDE_FIGMA.md        # Token desain hasil sampling Figma
│   ├── WORKSHEET_MINGGU_5_SHAFA.md
│   ├── WORKSHEET_MINGGU_6_SHAFA.md
│   ├── WORKSHEET_MINGGU_7_SHAFA.md
│   ├── screenshot-login.png
│   ├── screenshot-dashboard.png
│   └── screenshot-data-jam.png
├── uts-video/                       # Video UTS (Remotion + edge-tts)
├── test/
│   └── widget_test.dart             # Test halaman login
└── pubspec.yaml
```

## Screenshot

**Halaman Login**

![Screenshot Login](docs/screenshot-login.png)

**Dashboard Admin — tampilan web (NavigationRail aktif pada lebar >= 600px)**

![Screenshot Dashboard](docs/screenshot-dashboard.png)

**Data Jam Tangan — katalog dengan pencarian dan filter**

![Screenshot Data Jam](docs/screenshot-data-jam.png)

## Video UTS

Dua video dibuat sepenuhnya dengan kode — **Remotion** untuk visual,
**edge-tts** untuk narasi (gratis, tanpa API key).

| Video | Durasi | Isi |
|-------|--------|-----|
| `chronostore-uts.mp4` | 3:23 | Masalah, target pengguna, scope (MoSCoW) |
| `chronostore-uts-plan.mp4` | 2:46 | Tech stack, Firestore, alur data, roadmap 9–15 |

- Sumber & cara render: [`uts-video/README.md`](uts-video/README.md)
- Teks narasi lengkap: [`docs/NARASI_VIDEO_UTS.md`](docs/NARASI_VIDEO_UTS.md)

## Style Guide

Seluruh warna disampel langsung dari wireframe Figma Minggu 4 — bukan dikira-kira.
Detail proses dan nilai mentahnya ada di [`docs/DESIGN_GUIDE_FIGMA.md`](docs/DESIGN_GUIDE_FIGMA.md).

**Warna**

| Elemen | Warna | Kode |
|--------|-------|------|
| Latar layar | Hitam lembut | `#151515` |
| Permukaan kartu | Abu gelap | `#1B1B1B` |
| Kartu terangkat | Abu lebih terang | `#1F1F1F` |
| Garis kartu | Abu netral | `#4A4A4A` |
| Pembagi | Abu redup | `#2E2E2E` |
| Aksen emas | Emas | `#C9A227` |
| Teks utama | Putih | `#FFFFFF` |
| Teks sekunder | Abu terang | `#A0A0A0` |
| Teks petunjuk | Abu redup | `#6E6E6E` |
| Status berhasil | Hijau | `#4CAF50` |
| Status menunggu | Jingga | `#ED8B00` |
| Status galat | Merah | `#EF5350` |

> **Catatan:** nilai emas di file Figma adalah `#BF982C`, sedangkan kode memakai
> `#C9A227` — nilai acuan yang sudah ditetapkan di worksheet Minggu 4. Selisihnya
> kecil dan sengaja dipertahankan agar konsisten dengan dokumen tugas.

**Tipografi & ukuran**

| Elemen | Ukuran |
|--------|--------|
| Judul | 24px |
| Subjudul | 18px |
| Isi | 16px |
| Caption | 14px |
| Tinggi tombol | 48px |
| Spacing | kelipatan 8px (4, 8, 16, 24, 32) |

**Responsif:** lebar layar `>= 600px` memakai `NavigationRail`, di bawahnya
`BottomNavigationBar`.

## Worksheet Minggu 1-7

| Minggu | Fokus | File |
|--------|-------|------|
| 1 | Ide & problem statement | (docx, dikumpulkan terpisah) |
| 2 | Persona & user stories | (docx, dikumpulkan terpisah) |
| 3 | User flow & sitemap | (docx, dikumpulkan terpisah) |
| 4 | Wireframe Figma | (docx + Figma) |
| 5 | Setup Flutter + GitHub | docs/WORKSHEET_MINGGU_5_SHAFA.md |
| 6 | Widget, layout, navigasi | docs/WORKSHEET_MINGGU_6_SHAFA.md |
| 7 | Form, validasi, state | docs/WORKSHEET_MINGGU_7_SHAFA.md |
| 9 | Firebase Authentication (login, daftar, cek status) | docs/PANDUAN_MINGGU_9_FIREBASE_LOGIN.md |
| 10 | Cloud Firestore: 3 collection, tambah & tampil data | docs/PANDUAN_MINGGU_10_FIRESTORE.md |

## Praktikum Minggu 10 — Cloud Firestore

**Video praktikum:** https://youtu.be/ibqVFb5ytyY

Data aplikasi kini tersimpan permanen di Cloud Firestore (paket Spark, target Chrome).
Login memakai Firebase Authentication (Minggu 9); profil `users/{uid}` menyimpan
`nama_lengkap` dan `peran`, koleksi `watches` terisi otomatis sekali lewat
WriteBatch, dan `transactions` ditulis dari Form Pesanan dengan penolakan pesanan
ganda + pengecekan stok. Halaman Beranda dan Transaksi memakai `StreamBuilder`
`.snapshots()` sehingga data real-time dan **tetap ada setelah F5**.

Layer data dipisah di `lib/services/layanan_firestore.dart` dengan kontrak
`LayananChronoStore`; widget test menyuntik `LayananMemori()` sehingga tidak
membutuhkan koneksi Firebase. Daftar lengkap perubahan ada di
[docs/PANDUAN_MINGGU_10_FIRESTORE.md](docs/PANDUAN_MINGGU_10_FIRESTORE.md).

### Tabel Uji Cloud Firestore

| # | Kasus uji | Langkah | Hasil yang diharapkan | Hasil nyata |
|---|-----------|---------|-----------------------|-------------|
| 1 | Tambah data valid | Login akun simulasi → buka jam → **Pesan** → **Buat Pesanan** | Dokumen tampil di `transactions` & Transaksi Saya; stok berkurang | _(isi setelah uji)_ |
| 2 | Tolak pesanan ganda | Ulangi pesanan jam + akun + tanggal yang sama | SnackBar "sudah Anda pesan hari ini"; dokumen tidak bertambah | _(isi setelah uji)_ |
| 3 | Bertahan saat refresh | Tekan **F5** di Chrome | Sapaan nama, daftar jam, & transaksi tetap tampil | _(isi setelah uji)_ |
| 4 | Isolasi antar akun | Keluar, lalu masuk akun simulasi kedua | Transaksi akun pertama tidak muncul di akun kedua | _(isi setelah uji)_ |
| 5 | Security Rules | Ubah Rules jadi `if false;` → Publish → refresh | Firestore mengembalikan `permission-denied` | _(isi setelah uji)_ |

> Setelah kasus 5, kembalikan Rules ke `request.auth != null` dan **Publish** lagi.

### Bukti Console

| Bukti | File |
|-------|------|
| Collection `users` + dokumen `peran` | `docs/screenshot-firestore-users.png` |
| Collection `watches` (6 dokumen auto-seed) | `docs/screenshot-firestore-watches.png` |
| Collection `transactions` + `nama_jam` | `docs/screenshot-firestore-transactions.png` |

### Refleksi

- **Denormalisasi:** `nama_jam` disalin ke `transactions` karena Firestore tidak punya
  JOIN; daftar transaksi cukup satu kali baca. Konsekuensinya, perubahan nama produk
  tidak otomatis memperbarui transaksi lama.
- **Kendala:** `permission-denied` diatasi dengan mempublish Rules
  `request.auth != null`; konflik nama kelas `Transaction` diatasi dengan
  `import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;`;
  `flutter test` perlu variabel proxy dikosongkan agar `flutter_tester` terhubung.
- **Minggu 11:** Edit/Hapus transaksi dengan dialog konfirmasi, pemetaan
  `GET/POST/PUT/DELETE`, dan memindahkan `service_records` ke Firestore.

### Perintah verifikasi

```bash
flutter analyze
flutter test --no-pub       # kosongkan HTTP_PROXY/HTTPS_PROXY bila perlu
flutter build web
```

Hasil pengerjaan: `flutter analyze` bersih, `flutter test` **12/12 lulus**,
`flutter build web` berhasil.
