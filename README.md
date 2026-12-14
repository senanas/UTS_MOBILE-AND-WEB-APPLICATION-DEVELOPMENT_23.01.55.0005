# ChronoStore

> **🔗 Demo publik (Firebase Hosting): https://jam-tangan-490e3.web.app**
>
> Buka tautan di Chrome/HP, daftar akun Pelanggan, lalu minta dosen/penguji
> membuka akun Admin (cara aktivasi ada di [Panduan Penggunaan](#panduan-penggunaan--aktivasi-admin)).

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

# Verifikasi sebelum rilis
flutter analyze
flutter test --no-pub            # kosongkan HTTP_PROXY/HTTPS_PROXY bila perlu

# Build produksi web & deploy Hosting + Rules
flutter build web --release
firebase deploy --only hosting,firestore:rules --project jam-tangan-490e3
```

Tautan produksi: **https://jam-tangan-490e3.web.app** (site default project
`jam-tangan-490e3`, SPA rewrite sudah diatur di `firebase.json`).

### Akun Demo

Mulai Minggu 9 login memakai **Firebase Authentication**, sehingga akun demo lokal
(`admin@chronostore.id` / `pelanggan@chronostore.id`) sudah tidak berlaku. Buat akun
simulasi baru lewat halaman **Daftar**, lalu cek di Firebase Console
(Authentication → Users). Gunakan email dan password simulasi, jangan password asli Anda.

## Peran & Alur Bisnis

| Peran | Cara didapat | Fitur utama |
|---|---|---|
| **Pelanggan** | Default saat daftar (pendaftaran publik tidak bisa memilih Admin) | Lihat katalog + cari/filter, keranjang, checkout (Transfer/E-Wallet/COD), lihat status pesanan & alasan pembatalan, riwayat servis dan pengingat garansi |
| **Admin** | Email bootstrap `admin@chronostore.com`, atau ubah field `peran` menjadi `admin` di Firestore Console | Dashboard + KPI Penjualan, CRUD jam tangan, Kelola Pesanan (konfirmasi/batal **wajib alasan ≥ 5 karakter**), riwayat seluruh transaksi, pengingat |

Alur end-to-end: **Pelanggan buat pesanan (status Menunggu) → Admin membuka Kelola Pesanan dan mengonfirmasi/membatalkan → Pelanggan melihat status terbaru secara real-time**.

## Panduan Penggunaan & Aktivasi Admin

1. Buka https://jam-tangan-490e3.web.app → **Daftar** dengan email simulasi → otomatis menjadi **Pelanggan**.
2. Pelanggan: buka **Katalog**, cari/filter jam, tekan **Pesan**, isi data checkout, pilih metode bayar, tekan **Buat Pesanan**.
3. Admin: di Firebase Console → **Firestore Database → `users` → dokumen `uid` target → edit field `peran` menjadi `admin`** → refresh browser.
   Alternatif bootstrap: daftar dengan `admin@chronostore.com` (email ini selalu dipaksa Admin oleh `KebijakanPeran`).
4. Admin: buka menu **Kelola Pesanan** → tekan **Konfirmasi Pesanan** atau **Batalkan**. Pembatalan mewajibkan alasan minimal 5 karakter; alasan tampil di riwayat pelanggan.
5. Kembali ke akun Pelanggan → **Riwayat** → status dan "Alasan Admin" langsung terlihat.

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

Security Rules yang **sudah dipakai** (RBAC 3 lapis: UI → service → `firestore.rules`).
**Jangan** biarkan Test Mode terbuka:

```javascript
function masuk() { return request.auth != null; }

function peranSaya() {
  return get(/databases/$(database)/documents/users/$(request.auth.uid))
      .data.get('peran', 'pelanggan');
}
function isAdmin() { return masuk() && peranSaya() == 'admin'; }
function peranTidakBerubah() {
  return !request.resource.data.diff(resource.data).affectedKeys()
      .hasAny(['peran']);
}

match /users/{uid} {
  allow read: if masuk() && (request.auth.uid == uid || isAdmin());
  // ANTI-ESCALATION: pendaftar TIDAK boleh menulis peran 'admin' sendiri.
  allow create: if masuk() && (
    (request.auth.uid == uid &&
      request.resource.data.get('peran', 'pelanggan') != 'admin') ||
    (request.auth.uid == uid && request.auth.token.email == 'admin@chronostore.com') ||
    isAdmin()
  );
  allow update: if masuk() && (
    isAdmin() ||
    (request.auth.uid == uid && peranTidakBerubah()) ||
    // self-heal akun bootstrap lama
    (request.auth.uid == uid && request.auth.token.email == 'admin@chronostore.com' &&
      request.resource.data.peran == 'admin')
  );
  allow delete: if isAdmin();
}
match /watches/{id} {
  allow read: if masuk();
  allow create, delete: if isAdmin();
  // Pelanggan hanya boleh mengurangi field `stok` saat checkout.
  allow update: if isAdmin() || (... hasOnly(['stok']) && stok baru < stok lama);
}
match /transactions/{id} {
  allow read: if masuk() && (isAdmin() || resource.data.id_pengguna == request.auth.uid);
  allow create: if masuk() && request.resource.data.id_pengguna == request.auth.uid;
  allow update, delete: if isAdmin();   // termasuk catatan_admin pembatalan
}
```

Sumber lengkap: [`firestore.rules`](firestore.rules) ·
[docs/PANDUAN_MINGGU_10_FIRESTORE.md](docs/PANDUAN_MINGGU_10_FIRESTORE.md) ·
[Rancangan awal](docs/PROPOSAL_UTS_CHRONOSTORE.md)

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
│   ├── services/                    # ValidationService, KebijakanPeran, LayananFirestore/Memori
│   └── utils/                       # DateUtils, IdGenerator, MetrikBisnis, DialogAlasan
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
│   ├── screenshot-data-jam.png
│   ├── TEST_CASE_MINGGU_14_15.md    # Tabel 8 test case empat kondisi
│   └── BUG_LOG_MINGGU_14_15.md      # Bug Log P0/P1/P2 + status perbaikan
├── uts-video/                       # Video UTS (Remotion + edge-tts)
├── test/                            # 51 test: unit, provider, skenario 4 kondisi, KPI
│   ├── pengujian_skenario_test.dart # TC-01..TC-07 (benar/salah/kosong/offline)
│   ├── metrik_bisnis_test.dart      # 7 test KPI murni
│   ├── regresi_alasan_test.dart     # Regresi alasan pembatalan
│   └── ...                          # widget_test, layanan_memori, provider, dll.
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
| 1 | Tambah data valid | Login akun simulasi → buka jam → **Pesan** → **Buat Pesanan** | Dokumen tampil di `transactions` & Transaksi Saya; stok berkurang | ✅ Lulus (TC-01) |
| 2 | Tolak pesanan ganda | Ulangi pesanan jam + akun + tanggal yang sama | SnackBar "sudah Anda pesan hari ini"; dokumen tidak bertambah | ✅ Lulus (TC-02) |
| 3 | Bertahan saat refresh | Tekan **F5** di Chrome | Sapaan nama, daftar jam, & transaksi tetap tampil | ✅ Lulus (dev build) |
| 4 | Isolasi antar akun | Keluar, lalu masuk akun simulasi kedua | Transaksi akun pertama tidak muncul di akun kedua | ✅ Lulus (layanan_memori_test) |
| 5 | Security Rules | Ubah Rules jadi `if false;` → Publish → refresh | Firestore mengembalikan `permission-denied` | ✅ Pesan galat sudah diuji (`firestore_error_test`) |

> Setelah kasus 5, kembalikan Rules dari file [`firestore.rules`](firestore.rules) dan **Publish** lagi.

Tabel lengkap 8 test case empat kondisi: [docs/TEST_CASE_MINGGU_14_15.md](docs/TEST_CASE_MINGGU_14_15.md)
· Daftar bug P0/P1/P2: [docs/BUG_LOG_MINGGU_14_15.md](docs/BUG_LOG_MINGGU_14_15.md)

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

Hasil pengerjaan terakhir: `flutter analyze` **0 issues**, `flutter test`
**51/51 lulus**, `flutter build web --release` berhasil, Rules RBAC published,
dan tautan produksi aktif di https://jam-tangan-490e3.web.app.
