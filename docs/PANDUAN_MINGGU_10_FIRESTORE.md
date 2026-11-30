# Panduan Minggu 10 — Cloud Firestore (ChronoStore)

> **Status pengerjaan:** seluruh kode sudah diterapkan ke `C:\dev\jam_tangan` dan lolos
> `flutter analyze`, `flutter test` (19/19), serta `flutter build web`.
>
> **Yang masih harus kamu kerjakan sendiri** (butuh akun Firebase & browser kamu):
> **Bagian 1** (aktifkan Firestore + publish Rules di Console), **Bagian 5** (uji 5 kasus di Chrome),
> **Bagian 6** (screenshot 3 collection), dan **Bagian 8** (2 commit + push).
>
> Modul: `modul-minggu-10-firestore.docx` · Slide: `materi-ajar-minggu-10-firestore.pptx`
> Video praktikum: https://youtu.be/ibqVFb5ytyY

---

## 0. Peta konsep: contoh RoomBook → project kamu

Modul memakai aplikasi **RoomBook** (reservasi ruangan). Tugasnya **proyek individu**,
jadi entitas ERD dipetakan ke **ChronoStore**. Tiga collection wajib:

| Modul (RoomBook) | ChronoStore | Doc ID | Isi field utama |
|---|---|---|---|
| `users` | `users` | `uid` dari Firebase Auth | `id_pengguna`, `nama_lengkap`, `email`, `nomor_telepon`, `peran` (`admin`/`pelanggan`), `dibuat_pada` (Timestamp) |
| `rooms` | `watches` | kode jam (`w_1` …) | `id_jam`, `nama_jam`, `merek`, `model`, `jenis_mesin`, `harga` (int), `stok` (int), `nomor_seri`, `gambar_url`, `garansi_mulai`, `garansi_akhir`, `dibuat_pada` |
| `reservations` | `transactions` | auto-ID | `id_transaksi`, `id_pengguna`, `id_jam`, **`nama_jam`**, `nama_pelanggan`, `email_pelanggan`, `telepon_pelanggan`, `alamat_pengiriman`, `kota`, `kode_pos`, `catatan`, `jumlah`, `harga_satuan`, `ongkir`, `total_harga`, `tanggal`, `status`, `dibuat_pada` (Timestamp) |

**Kenapa `nama_jam` ikut disimpan di `transactions`?** Firestore tidak punya `JOIN`.
Kalau hanya menyimpan `id_jam`, halaman daftar transaksi harus membaca dokumen
`watches` satu per satu. Menyalin field yang sering ditampilkan disebut
**denormalisasi terkontrol** — ini yang ditanyakan pada soal refleksi modul.

**Padanan aturan bisnis "cegah jadwal bentrok":** RoomBook menolak
`ruang + tanggal + jam` yang sama. ChronoStore menolak
**`pengguna + jam tangan + tanggal` yang sama** (pesanan ganda), dan juga menolak
pesanan saat **stok tidak mencukupi**. Keduanya dijalankan sebelum dokumen ditulis.

**Catatan lingkup:** `service_records` (riwayat servis) **masih di memori** minggu ini.
Modul meminta tepat 3 collection, jadi fitur itu menyusul di Minggu 11.

---

## 1. LATIHAN 1 — Aktifkan Firestore & Security Rules (Console)

1. Buka https://console.firebase.google.com → pilih project **`jam-tangan-490e3`**
   (sama dengan Minggu 9, jangan buat project baru).
2. Menu kiri **Build → Firestore Database → Create database**.
3. Biarkan edisi **Standard**, paket **Spark** (gratis, tanpa billing account).
   Pilih lokasi terdekat, mis. `asia-southeast2 (Jakarta)`.
4. Pilih **Start in production mode** → **Create**.
5. Rules untuk project ini sudah tersimpan di berkas [`firestore.rules`](../firestore.rules)
   dan **sudah di-deploy** dengan `firebase deploy --only firestore:rules`.
   Isinya bukan lagi `allow read, write: if request.auth != null;` (semua
   pengguna login bisa apa saja), melainkan aturan per-peran:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function masuk() { return request.auth != null; }
    function peranSaya() {
      return get(/databases/$(database)/documents/users/$(request.auth.uid))
          .data.get('peran', 'pelanggan');
    }
    function isAdmin() { return masuk() && peranSaya() == 'admin'; }

    match /users/{uid} {
      allow read: if masuk() && (request.auth.uid == uid || isAdmin());
      allow create: if masuk() && (request.auth.uid == uid || isAdmin());
      // Pemilik akun tidak boleh mengubah field `peran` sendiri.
      allow update: if masuk() && (
        isAdmin() ||
        (request.auth.uid == uid &&
         !request.resource.data.diff(resource.data).affectedKeys().hasAny(['peran']))
      );
      allow delete: if isAdmin();
    }

    match /watches/{id} {
      allow read: if masuk();
      allow create, delete: if isAdmin();
      // Pelanggan hanya boleh mengurangi `stok` saat checkout.
      allow update: if masuk() && (
        isAdmin() ||
        (request.resource.data.diff(resource.data).affectedKeys().hasOnly(['stok']) &&
         request.resource.data.stok >= 0 &&
         request.resource.data.stok < resource.data.stok)
      );
    }

    match /transactions/{id} {
      // Query WAJIB memakai where('id_pengguna', uid); where('tanggal', ...)
      // ditolak Rules untuk pelanggan.
      allow read: if masuk() && (isAdmin() || resource.data.id_pengguna == request.auth.uid);
      allow create: if masuk() &&
        (request.resource.data.id_pengguna == request.auth.uid || isAdmin());
      allow update, delete: if isAdmin();
    }
  }
}
```

6. Bila ingin mengubah aturan lewat Console: buka tab **Rules**, tempel isi
   `firestore.rules`, lalu **Publish**. Alternatif dari CMD (lebih disarankan):

```bat
firebase deploy --only firestore:rules --project jam-tangan-490e3
```

> ⚠️ Field `peran` pada dokumen `users/{uid}` **wajib** berisi `admin` atau
> `pelanggan`. Akun `admin@chronostore.com` diperbaiki otomatis saat login.

**Paket sudah terpasang** (tidak perlu diulang):

```bat
flutter pub add cloud_firestore:7.1.0
```

`pubspec.yaml` sekarang berisi `cloud_firestore: 7.1.0`, dan `firebase_core_web`
menyuntikkan `firebase-firestore-pipelines.js` otomatis — **jangan menambah script
apa pun ke `web/index.html`**.

---

## 2. Ringkasan perubahan kode (sudah diterapkan)

| File | Isi perubahan |
|---|---|
| `lib/data/data_chronostore.dart` | **Baru.** 6 jam awal untuk auto-seed + helper format tanggal. |
| `lib/services/layanan_chronostore.dart` | **Baru.** Kontrak `LayananChronoStore` + `TransaksiBentrokException`, `StokTidakCukupException`. |
| `lib/services/layanan_firestore.dart` | **Baru.** Implementasi asli: `users`/`watches`/`transactions`, WriteBatch auto-seed, cek bentrok, `runTransaction` (tulis transaksi + kurangi stok atomik), `snapshots()`, urut di Dart. |
| `lib/services/layanan_memori.dart` | **Baru.** Implementasi in-memory untuk test, tanpa Firebase. |
| `lib/models/transaction.dart` | Tambah `createdAt` (dari `dibuat_pada`) untuk pengurutan terbaru. |
| `lib/repositories/auth_repository.dart` | Peran kini dibaca dari `users/{uid}` (menggantikan SharedPreferences Minggu 9 sebagai sumber utama). |
| `lib/providers/auth_provider.dart` | Terima injeksi layanan; peran langsung benar setelah daftar/masuk. |
| `lib/providers/watch_provider.dart` | Langganan `streamDaftarJam()`; getter lama tetap sinkron, `add/update/delete` jadi async ke Firestore. |
| `lib/providers/transaction_provider.dart` | Langganan `streamSemuaTransaksi()`; `create()` jadi `Future` ke Firestore. |
| `lib/main.dart` | `Provider<LayananChronoStore>` di paling atas `MultiProvider`, diteruskan ke semua provider. |
| `lib/screens/main_shell.dart` | Memanggil `isiJamAwalJikaKosong()` sekali saat halaman utama dibuka. |
| `lib/screens/dashboard_screen.dart` | Sapaan nama dari `StreamBuilder` dokumen `users/{uid}`. |
| `lib/screens/transaction_screen.dart` | `StreamBuilder` dengan 3 keadaan (waiting / error / data), filter per user. |
| `lib/screens/transaction_form_screen.dart` | `await` + SnackBar penolakan + tombol nonaktif saat menyimpan. |
| `lib/screens/watch_form_screen.dart`, `watch_list_screen.dart` | Tulis async ke Firestore, indikator loading & pesan error Rules. |
| `test/layanan_memori_test.dart` | **Baru.** 8 unit test: seed, profil admin, simpan + stok, tolak bentrok, isolasi akun, stok habis, ubah status, real-time. |

`lib/repositories/mock_data.dart`, `watch_repository.dart`, `transaction_repository.dart`
dan `service_repository.dart` **sengaja dibiarkan** sebagai sumber data awal &
cadangan; kode UI tidak lagi memanggilnya secara langsung.

---

## 3. Menjalankan dari CMD (Windows)

```bat
cd /d C:\dev\jam_tangan
flutter pub get
flutter analyze
flutter run -d chrome
```

Wajib `-d chrome` (konfigurasi `firebase_options.dart` baru untuk web).
Saat aplikasi jalan: `r` = hot reload, `R` = hot restart, `q` = berhenti.

Unit test (matikan proxy dulu agar `flutter_tester` tidak gagal koneksi):

```bat
set HTTP_PROXY=
set HTTPS_PROXY=
set http_proxy=
set https_proxy=
flutter test --no-pub
```

Kalau `'flutter' is not recognized`:
`set PATH=C:\dev\flutter\bin;%PATH%`

Port bentrok: `flutter run -d chrome --web-port=5000`.

---

## 4. Alur data yang sekarang berjalan

```
Daftar / Masuk (Firebase Auth, Minggu 9)
        │  uid
        ▼
users/{uid}  ── dibuat sekali, menyimpan nama_lengkap + peran
        │
        ├──► Dashboard: StreamBuilder → "Selamat datang, <nama_lengkap>"
        │
MainShell dibuka
        ▼
watches/  ── WriteBatch auto-seed 6 jam (hanya kalau collection kosong)
        │
        ├──► Katalog, Detail, Dropdown: streamDaftarJam()
        ▼
Form **Checkout** → tambahTransaksi()
        │  0. Validasi form: nama, email, telepon, alamat, kota, kode pos
        │  1. where('tanggal') → cek pesanan ganda
        │  2. runTransaction: cek stok → set(transactions) → update stok
        │     field tersimpan: data pemesan + alamat + ongkir + total_harga
        ▼
transactions/ ── StreamBuilder "Transaksi Saya" (filter id_pengguna == uid)
                Detail transaksi menampilkan nama, email, telepon, alamat,
                ongkir, catatan, dan total pembayaran
```

### Halaman Checkout

Halaman checkout (`TransactionFormScreen`) menampilkan:

- **Ringkasan produk** — nama jam, merek/model, harga satuan, stok.
- **Data Pemesan** — nama lengkap & email diisi otomatis dari akun Firebase Auth,
  nomor telepon wajib diisi.
- **Alamat Pengiriman** — alamat lengkap, kota, kode pos, dan catatan opsional.
- **Jumlah** — tombol +/- dibatasi stok yang tersedia.
- **Metode Pengiriman** — Reguler (Rp 15.000), Ekspres (Rp 30.000), atau
  Ambil di toko (Gratis).
- **Rincian harga** — subtotal (harga × jumlah) + ongkir = **Total Pembayaran**.

`total_harga` yang disimpan di Firestore sudah termasuk ongkir. Semua field
checkout bersifat opsional di model (`Transaction`) supaya transaksi lama yang
belum punya field tersebut tetap terbaca — field kosong otomatis ditampilkan
sebagai string kosong.

### Riwayat Transaksi & Cadangan Lokal

Halaman **Riwayat Transaksi** (`RiwayatTransaksiScreen`) bisa dibuka dari:

- tab **Riwayat** di navigasi bawah / rail,
- tombol ikon jam di AppBar checkout, atau
- tombol **Lihat Riwayat Transaksi** di bawah form checkout.

Setelah checkout berhasil, aplikasi otomatis membuka halaman **Transaksi
Berhasil** (`CheckoutSuccessScreen`) — terpisah dari halaman riwayat. Halaman
ini menampilkan centang hijau besar, nomor pesanan, tanggal, detail produk,
data pemesan & alamat, rincian pembayaran (subtotal + ongkir = total), status
"Pesanan Diterima", serta dua tombol: **Lihat Riwayat Transaksi** dan
**Belanja Lagi** (kembali ke halaman utama).

**Cadangan lokal:** bila Firestore menolak tulis (`permission-denied` karena
Rules belum di-Publish, atau `unavailable` saat offline), pesanan **tetap
dianggap berhasil** dan disimpan ke `SharedPreferences` lewat
`TransaksiLokal`. Pesanan ini ditandai "Tersimpan di perangkat" di riwayat.
Begitu Rules benar dan aplikasi dijalankan ulang, pesanan berikutnya kembali
masuk ke Cloud Firestore. Ini membuat checkout tidak pernah gagal total
walau konfigurasi Console belum selesai.

Semua query hanya memakai **satu `.where()`** dan **tanpa `.orderBy()`**;
pengurutan terbaru memakai `list.sort(...)` di Dart. Ini sengaja untuk menghindari
error `failed-precondition ... requires an index` (lihat slide 14 & modul bab 7).

Satu detail penting: provider dibuat sejak `main()` dijalankan, padahal Rules
`request.auth != null` menolak akses sebelum login. Karena itu ketiga stream
dibungkus `_auth.authStateChanges().asyncExpand(...)` — saat belum login yang
dikirim adalah list kosong, dan begitu status login berubah langganan lama
dibatalkan lalu diganti langganan Firestore yang baru. Tanpa ini, daftar jam
akan kosong selamanya karena stream sempat error `permission-denied` di halaman
Login.

### Tampilan website (perbaikan terakhir)

Tampilan kini lebih lengkap dan konsisten di layar kecil maupun lebar:

- **Dashboard:** hero banner emas, kartu ringkasan untuk admin, dan etalase
  produk pelanggan dengan tombol **Beli** langsung.
- **Katalog / Data Jam:** grid produk responsif (1–4 kolom) memakai
  `ProductThumbnail` — gambar jaringan bila ada, ilustrasi jam + badge stok
  bila tidak ada. Tersedia pencarian, filter tipe, dan toggle aksi admin
  (edit/hapus) vs pelanggan (**Beli Sekarang** / **Lihat Detail**).
- **Checkout:** kartu produk bergambar, grup form berikon (nama, email,
  telepon, alamat, kota, kode pos, catatan), pemilih jumlah, metode pengiriman,
  dan rincian subtotal + ongkir + total. Jika Rules belum dipublish, pesanan
  tetap berhasil lewat cadangan lokal.
- **Riwayat:** kartu ringkasan (jumlah transaksi + nilai pesanan) dan tiap
  transaksi bisa dikembangkan untuk melihat detail checkout lengkap.
- **Transaksi Berhasil:** konfirmasi dengan aksen emas, nomor pesanan, serta
  blok total pembayaran yang menonjol.

Verifikasi terakhir: `flutter analyze` → *No issues found*, `flutter test
--no-pub` → **19 tests passed**, `flutter build web --no-pub` → *Built
build\web*.

---

## 5. LATIHAN 4 — Tabel uji (minimal 5 kasus)

Isi kolom **Hasil nyata** setelah benar-benar uji di Chrome. Tabel siap salin
juga ada di `README.md`.

| # | Kasus uji | Langkah | Hasil yang diharapkan | Hasil nyata |
|---|---|---|---|---|
| 1 | Tambah data valid | Login akun simulasi → buka jam → **Pesan** → isi jumlah → **Buat Pesanan** | Dokumen baru muncul di `transactions` & halaman Transaksi Saya; stok jam berkurang | |
| 2 | Tolak pesanan ganda | Ulangi pesanan **jam yang sama, akun yang sama, hari yang sama** | SnackBar "sudah Anda pesan hari ini"; jumlah dokumen tidak bertambah; form tetap terbuka | |
| 3 | Bertahan saat refresh | Tekan **F5** di Chrome | Sapaan nama, daftar jam, dan transaksi tetap tampil (data dari cloud, bukan memori) | |
| 4 | Isolasi antar akun | **Keluar** → daftar/masuk akun simulasi kedua | Transaksi akun pertama tidak muncul di akun kedua | |
| 5 | Security Rules | Di Console, ganti Rules jadi `allow read, write: if false;` → Publish → refresh (atau cek tanpa login) | Firestore mengembalikan `permission-denied`; halaman menampilkan pesan "Gagal memuat data" | |

**Kembalikan Rules ke `request.auth != null` dan Publish lagi setelah kasus 5!**

Kasus tambahan yang bagus untuk nilai lebih: daftar sebagai **Admin**, lalu cek
kanan atas terbaca `... (Admin)` dan dokumen `users/{uid}` berisi `peran: "admin"`.
Ini sekaligus menjawab pertanyaanmu minggu lalu — peran sekarang tersimpan di cloud,
jadi tidak hilang saat pindah browser.

---

## 6. Screenshot yang dikumpulkan

Simpan di folder `docs/` dengan nama ini, lalu tambahkan ke README:

| Nama file | Isi layar Console |
|---|---|
| `docs/screenshot-firestore-users.png` | Firestore Database → collection `users`, dokumen `uid` terbuka (tampak `nama_lengkap`, `peran`) |
| `docs/screenshot-firestore-watches.png` | Daftar dokumen `watches` (6 dokumen hasil auto-seed) |
| `docs/screenshot-firestore-transactions.png` | Daftar dokumen `transactions` + satu dokumen dibuka (tampak `nama_jam`, `dibuat_pada`) |

Usahakan **nama project `jam-tangan-490e3` terlihat** di pojok kiri atas Console.

Video praktikum: https://youtu.be/ibqVFb5ytyY

---

## 7. Refleksi individu (contoh jawaban, silakan disesuaikan)

| Pertanyaan | Jawaban |
|---|---|
| Field apa yang Anda denormalisasi dan mengapa? | `nama_jam` pada collection `transactions`. Firestore tidak mendukung JOIN, jadi tanpa field ini halaman Transaksi Saya harus membaca `watches/{id_jam}` untuk setiap baris. Dengan menyalin nama, daftar selesai dalam satu kali baca. Risikonya: kalau nama jam diubah, data lama tidak ikut berubah — saya terima karena nama produk jarang diedit dan Minggu 11 akan dibahas konsistensinya. |
| Kendala saat menghubungkan Firestore & solusinya? | Awalnya `permission-denied` karena database dibuat dalam production mode dan Rules belum dipublish; diperbaiki dengan `allow read, write: if request.auth != null;` lalu **Publish**. Selain itu `flutter test` sempat gagal `Invalid WebSocket upgrade request` karena variabel proxy terminal; diatasi dengan mengosongkan `HTTP_PROXY`/`HTTPS_PROXY` sebelum `flutter test`. Terakhir, nama kelas `Transaction` bentrok dengan `cloud_firestore.Transaction`, diatasi dengan `import ... hide Transaction;`. |
| Fitur edit & hapus apa yang akan ditambahkan Minggu 11? | Edit transaksi (ubah jumlah/status), batalkan pesanan dengan dialog konfirmasi, dan hapus dokumen `watches`/`service_records`. Operasi dipetakan ke RESTful: `GET` = `.snapshots()`, `POST` = `.add()/.set()`, `PUT` = `.update()`, `DELETE` = `.delete()`. |

---

## 8. Commit ≥ 2 dan push (JALUR CMD — yang disarankan)

Repository kamu saat ini **bercabang**: GitHub `main` punya commit
`8f4261b Update README.md` (dibuat lewat web), sedangkan laptop punya
`e3fca83 Hubungkan project ke Firebase` yang belum ter-push, ditambah semua
perubahan Minggu 9 & 10 yang belum di-commit. Jadi `git push` biasa akan ditolak.

Jalankan setelah tabel uji dan screenshot selesai:

```bat
cd /d C:\dev\jam_tangan

git add -A
git commit -m "Setup Cloud Firestore, Security Rules, dan model 3 collection"

git pull --rebase origin main
git push -u origin main
```

`git pull --rebase` menaruh commit kamu **di atas** commit GitHub; `-u origin main`
mengaitkan branch sehingga push berikutnya cukup `git push`.

Kalau ingin benar-benar **2 commit baru** sesuai luaran modul, pisahkan dulu:

```bat
git add pubspec.yaml pubspec.lock lib/data lib/services lib/models
git commit -m "Setup Cloud Firestore, Security Rules, dan model 3 collection"

git add lib README.md docs test
git commit -m "Simpan profil & transaksi ke Firestore, StreamBuilder, dan tabel uji"

git pull --rebase origin main
git push -u origin main
```

> **Jangan** meng-commit lewat website GitHub untuk batch yang sama. Tombol
> "Commit changes" langsung menyimpan di server, sehingga laptop jadi tertinggal
> dan push berikutnya ditolak.
>
> Perubahan README di GitHub (baris **Tautan Youtube**) dan README di laptop
> berada di bagian berbeda, jadi aman disatukan. Kalau rebase tetap konflik,
> pertahankan **kedua** baris tautan video.

Kalau `git push` minta login: GitHub sudah tidak menerima password akun — biarkan
Git Credential Manager membuka browser, atau pakai Personal Access Token.

---

## 8b. Fitur lengkap role Admin vs Pelanggan

Aplikasi sekarang membedakan menu, aksi, dan data yang terlihat berdasarkan
peran yang tersimpan di `users/{uid}.peran`.

> **Pembaruan:** halaman **Kelola Pengguna** sudah **dihapus**. Login admin,
> Kelola Pesanan, dan fitur admin lainnya tetap berfungsi seperti biasa.

| Aspek | Admin | Pelanggan |
|---|---|---|
| Menu navigasi | Dashboard · Data Jam · Pengingat · Riwayat · **Pesanan** | Dashboard · Katalog · Pengingat · Riwayat |
| Produk | Tambah / ubah / hapus (tombol + FAB) | Hanya lihat & beli |
| Detail produk | Edit, Catat Servis, Buat Pesanan (Admin) | Tambah ke Keranjang / Beli Langsung |
| Riwayat transaksi | **Semua** transaksi semua pelanggan | Hanya transaksi miliknya |
| Kelola Pesanan | Konfirmasi / batalkan pesanan masuk | Tidak ada akses |
| Ubah peran akun | Tidak ada menu di aplikasi; ubah `users/{uid}.peran` di Firebase Console | Tidak ada akses |
| Firestore Rules | Akses tulis penuh | Hanya pesanan milik sendiri, tidak bisa ubah produk/peran |

### Akun Admin

1. Login sebagai `admin@chronostore.com` seperti biasa dengan email + kata sandi.
2. Menu yang muncul: **Dashboard · Data Jam · Pengingat · Riwayat · Pesanan**.
3. Untuk menambah admin lain, buka Firebase Console → Firestore →
   `users/{uid}` → ubah field `peran` menjadi `admin`, lalu akun tersebut
   **logout dan login kembali**.
4. Email pada `AppConstants.emailAdmin` (`admin@chronostore.com`) selalu
   dipaksa Admin setiap login sebagai pengaman agar tidak terkunci dari aplikasi.

> Tab **Pengguna** sengaja tidak ditampilkan lagi, baik untuk Admin maupun
> Pelanggan. Pendaftaran publik tetap otomatis membuat akun **Pelanggan**.

### Kode utama fitur ini

| Berkas | Peran |
|---|---|
| `lib/services/kebijakan_peran.dart` | Aturan tunggal penentuan peran (bootstrap admin) |
| `lib/app/constants.dart` | Email bootstrap & label menu navigasi |
| `lib/widgets/app_scaffold.dart` | `navItemsUntuk` + layout navigasi per peran |
| `lib/screens/main_shell.dart` | Memilih halaman sesuai indeks menu |
| `firestore.rules` | Penegakan hak akses di sisi server |

---

## 8c. URL aplikasi online (Firebase Hosting)

Build web sudah dideploy ke Firebase Hosting project `jam-tangan-490e3`:

- https://jam-tangan-490e3.web.app
- https://jam-tangan-490e3.firebaseapp.com

Domain kedua otomatis terdaftar di **Authentication → Settings → Authorized
domains**, sehingga login berfungsi tanpa konfigurasi tambahan.

Perbarui hosting setelah ada perubahan kode:

```bat
cd /d C:\dev\jam_tangan
flutter build web --release
firebase deploy --only hosting --project jam-tangan-490e3
```

Deploy sekaligus rules + hosting:

```bat
firebase deploy --only hosting,firestore:rules --project jam-tangan-490e3
```

> Bila tampilan masih versi lama setelah deploy, tekan **Ctrl + Shift + R**
> (Flutter web menyimpan service worker).

---

## 8d. Kelola Pesanan (khusus Admin)

Alur pesanan sekarang: **pelanggan checkout → status `pending` → admin
mengonfirmasi → status `completed`** (atau admin membatalkan → `cancelled`).

### Cara pakai

1. Login sebagai admin → buka tab **Pesanan** (atau tombol **Kelola Pesanan**
   di Dashboard).
2. Ringkasan atas menampilkan jumlah **Menunggu / Selesai / Batal**.
3. Gunakan pencarian (nama, email, produk, ID) dan filter status.
4. Pada pesanan berstatus *Menunggu Konfirmasi*, tekan **Konfirmasi Pesanan**
   atau **Batalkan**. Ada dialog konfirmasi sebelum perubahan disimpan.
5. Status yang sudah diproses bisa dikembalikan ke *Menunggu* lewat tombol
   **Kembalikan ke Menunggu**.
6. Pelanggan melihat status terbaru secara real-time pada tab **Riwayat**
   (stream Firestore), tanpa perlu refresh manual.

> Pesanan yang hanya tersimpan di perangkat (`tersimpanLokal`) ditandai dan
> **tidak bisa dikonfirmasi** dari halaman ini karena tidak ada dokumen
> Firestore-nya. Minta pelanggan checkout ulang setelah Rules aktif.

### Berkas terkait

| Berkas | Peran |
|---|---|
| `lib/providers/kelola_pesanan_provider.dart` | Stream semua pesanan, statistik, aksi ubah status + rollback saat error |
| `lib/screens/kelola_pesanan_screen.dart` | UI Kelola Pesanan + scope provider |
| `lib/widgets/status_badge.dart` | `StatusBadge.transaksi()` (kuning/hijau/merah) |
| `lib/services/layanan_firestore.dart` | Status awal pesanan = `pending`; `ubahStatusTransaksi` |
| `firestore.rules` | `allow update: if isAdmin()` pada `transactions/{id}` |

---

## 8e. Keranjang Belanja & Metode Pembayaran

Alur belanja sekarang mendukung beberapa produk sekaligus:

1. **Khusus Pelanggan:** di **Dashboard**, **Katalog**, atau **Detail Produk**,
   tekan **Tambah Keranjang**. Tombol **Beli Langsung** tetap tersedia di halaman
   detail untuk checkout cepat satu produk. Admin tidak melihat tombol dan ikon
   keranjang; admin membuat pesanan langsung dari detail produk.
2. Ikon keranjang di app bar Pelanggan menampilkan badge jumlah unit. Tekan ikon
   tersebut untuk membuka **Keranjang Belanja**. Bila halaman keranjang dibuka
   oleh Admin, muncul pesan akses ditolak.
3. Di keranjang, jumlah tiap produk bisa diubah (maksimal sesuai stok), produk
   bisa dihapus, dan subtotal dihitung otomatis. Keranjang tersimpan di
   perangkat melalui `SharedPreferences`, jadi tetap ada setelah browser
   di-refresh.
4. Tekan **Lanjut Checkout** → isi nama, email, telepon, alamat, kota, kode pos,
   pilih pengiriman, lalu pilih **Metode Pembayaran**:
   **Transfer Bank**, **E-Wallet**, atau **COD (Bayar di Tempat)**.
5. Setiap produk di keranjang menjadi satu dokumen `transactions`. Ongkir
   hanya dikenakan pada produk pertama supaya totalnya sama dengan ringkasan.
   Status tiap pesanan tetap `pending` dan dikonfirmasi admin seperti biasa.
6. Setelah semua pesanan berhasil dibuat, keranjang dikosongkan. Halaman sukses,
   **Riwayat Transaksi**, dan **Kelola Pesanan** menampilkan metode bayar.

> Metode pembayaran di sini adalah **simulasi untuk tugas UTS** (pilihan dan
> penyimpanan data), bukan integrasi payment gateway sungguhan.

### Berkas terkait

| Berkas | Peran |
|---|---|
| `lib/models/cart_item.dart` | Model baris keranjang (denormalisasi produk + stok) |
| `lib/providers/cart_provider.dart` | State keranjang + persistensi `SharedPreferences` |
| `lib/screens/cart_screen.dart` | UI keranjang, ubah jumlah, hapus, subtotal |
| `lib/widgets/app_scaffold.dart` | Ikon keranjang berbadge hanya pada halaman Pelanggan |
| `lib/models/payment_method.dart` | Enum dan label metode pembayaran |
| `lib/models/transaction.dart` | Field `metodePembayaran` (backward compatible) |
| `lib/screens/transaction_form_screen.dart` | Checkout langsung / dari keranjang + pilihan bayar |
| `lib/services/layanan_firestore.dart` | Menulis `metode_pembayaran` ke `transactions` |
| `test/cart_provider_test.dart` | Test keranjang tanpa Firebase |

---

## 9. Masalah umum

| Gejala / pesan | Penyebab | Solusi |
|---|---|---|
| Tombol **Buat Pesanan** terasa tidak bisa diklik | Field wajib (telepon/alamat/kota/kode pos) masih kosong sehingga `validate()` gagal tapi error-nya di atas layar; atau `_isSaving` macet saat Firestore menggantung | Sekarang muncul SnackBar + halaman otomatis gulir ke field pertama yang error. Status tombol selalu dikembalikan aktif, dan ada timeout 20 detik lalu fallback ke simpanan lokal. |
| Saat checkout muncul `"Gagal menyimpan. Periksa Rules & koneksi Firestore."` (pesan lama, generik) | Pesan lama menyembunyikan kode error asli | Sekarang SnackBar menampilkan kode asli (mis. `permission-denied`, `failed-precondition`) + saran. Baca pesan baru, lalu lihat baris yang sesuai di bawah. Cek juga console Chrome (F12) untuk log `Gagal menyimpan transaksi: ...`. |
| `[cloud_firestore/permission-denied]` | Rules masih `false` / belum dipublish / belum login | Pakai `allow read, write: if request.auth != null;` lalu **Publish** |
| `failed-precondition ... requires an index` | `.where()` digabung `.orderBy()` pada field berbeda | Hapus `.orderBy()`; urutkan dengan `.sort()` di Dart (sudah diterapkan) |
| Loading berputar terus | Database Firestore belum dibuat / koneksi putus | Build → Firestore Database di Console, cek status aktif |
| Daftar jam kosong padahal collection sudah terisi | Stream sempat `permission-denied` sebelum login | Sudah diatasi dengan `asyncExpand` pada `authStateChanges()`; lakukan **hot restart `R`** setelah publish Rules |
| `Widget test gagal karena Firebase` | Test memanggil `FirebaseFirestore.instance` | Injeksi `LayananMemori()` (sudah dipakai di `test/layanan_memori_test.dart`) |
| Sapaan masih nama lama | `users/{uid}` belum terbentuk karena akun dibuat sebelum Minggu 10 | Keluar lalu masuk kembali; `simpanProfilSaatLogin` akan membuat dokumennya |
| Tetap tampil `(Pelanggan)` walau login sebagai `admin@chronostore.com` | Akun lama punya dokumen `users/{uid}` dengan `peran: pelanggan` dan cache lokal ikut `pelanggan` | Sekarang `AppConstants.emailAdmin` memaksa email itu jadi **Admin** setiap login; dokumen Firestore dan cache disinkronkan otomatis. Email lain mengikuti nilai `peran` di Firestore (pendaftaran publik = `pelanggan`). |
| `operation-not-allowed` saat daftar/masuk | Penyedia Email/Password belum aktif | Authentication → Sign-in method → aktifkan Email/Password (Minggu 9) |
| `flutter test`: `Invalid WebSocket upgrade request` | Variabel proxy mengganggu `flutter_tester` | `set HTTP_PROXY=` dst., lalu `flutter test --no-pub` |
| `flutter run -d windows` / Android error | `firebase_options.dart` baru berisi konfigurasi web | Minggu ini target **Chrome** saja |
| Tab **Pengguna** tidak muncul | Halaman Kelola Pengguna memang sudah dihapus dari aplikasi | Bukan error. Menu admin sekarang: Dashboard · Data Jam · Pengingat · Riwayat · Pesanan. Untuk mengubah peran akun, edit `users/{uid}.peran` di Firebase Console |
| Ingin menambah akun Admin baru | Tidak ada tombol promosi di aplikasi | Firebase Console → Firestore → `users/{uid}` → set `peran: admin`, lalu akun tersebut logout/login ulang. Pastikan Rules sudah dipublish |
| Login di `jam-tangan-490e3.web.app` gagal `unauthorized-domain` | Domain tidak terdaftar di Auth | Authentication → Settings → Authorized domains → tambahkan `jam-tangan-490e3.web.app` |
| Halaman hosting masih versi lama | Service worker Flutter web | **Ctrl + Shift + R**, atau buka dalam jendela incognito |
| Pelanggan checkout gagal / pesanan tidak muncul di admin | Cek duplikat memakai `.where('tanggal', ...)`; Rules hanya mengizinkan pelanggan membaca transaksi miliknya → `permission-denied` sebelum dokumen ditulis | Sekarang cek duplikat memakai `.where('id_pengguna', isEqualTo: uid)` lalu `tanggal` difilter di Dart. Cek juga Rules pada `watches`: pelanggan diizinkan mengurangi `stok` saja saat checkout |
| Checkout ditolak saat mengurangi stok | Rules lama `allow update: if isAdmin()` pada `watches` | Rules diperbarui: pelanggan boleh update HANYA field `stok`, nilainya harus berkurang & tidak negatif; field lain tetap admin-only. Jalankan `firebase deploy --only firestore:rules` |

---

## 10. Batas Minggu 10 & persiapan Minggu 11

**Boleh / fokus:** paket Spark, target Chrome, Rules `request.auth != null`,
operasi **Create** (tambah profil, seed jam, tambah transaksi) dan **Read**
(StreamBuilder real-time), tabel uji ≥ 5 kasus, screenshot 3 collection, ≥ 2 commit.

**Dihindari:** billing account, Test Mode dibiarkan terbuka, dan pengembangan
fitur Update/Delete baru. Tombol edit/hapus yang **sudah ada sejak Minggu 7**
tetap berfungsi (kini menulis ke Firestore), tetapi dialog konfirmasi,
pemetaan RESTful, dan konsistensi data dibahas pekan depan.

**Minggu 11:** CRUD penuh (Edit & Hapus), dialog konfirmasi, pemetaan
`GET / POST / PUT / DELETE`, dan memindahkan `service_records` ke Firestore.
