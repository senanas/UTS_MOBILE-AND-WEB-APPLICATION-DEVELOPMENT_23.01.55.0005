import 'package:flutter_test/flutter_test.dart';
import 'package:jam_tangan/models/user_account.dart';
import 'package:jam_tangan/providers/kelola_akun_provider.dart';
import 'package:jam_tangan/services/layanan_memori.dart';

/// Test fitur "Kelola Pengguna" (khusus Admin):
/// daftar akun real-time, hitung peran, dan promosi/demosi peran.
void main() {
  late LayananMemori layanan;
  late KelolaAkunProvider prov;

  setUp(() {
    layanan = LayananMemori();
    prov = KelolaAkunProvider(layanan);
  });

  tearDown(() {
    prov.dispose();
    layanan.dispose();
  });

  Future<void> isiDuaAkun() async {
    await layanan.simpanProfilSaatLogin(
      uid: 'uid-admin',
      email: 'admin@chronostore.test',
      namaLengkap: 'Admin Utama',
      peran: UserRole.admin,
    );
    await layanan.simpanProfilSaatLogin(
      uid: 'uid-budi',
      email: 'budi@chronostore.test',
      namaLengkap: 'Budi',
      peran: UserRole.customer,
    );
  }

  test('streamSemuaPengguna mengirim semua akun, admin lebih dulu', () async {
    await isiDuaAkun();

    final daftar = await layanan.streamSemuaPengguna().first;
    expect(daftar.length, 2);
    expect(daftar.first.role, UserRole.admin);
    expect(daftar.last.name, 'Budi');
  });

  test('Provider menghitung jumlah admin & pelanggan', () async {
    await isiDuaAkun();
    prov.mulai();
    // Beri kesempatan stream mengirim nilai awal.
    await Future<void>.delayed(Duration.zero);

    expect(prov.pengguna.length, 2);
    expect(prov.jumlahAdmin, 1);
    expect(prov.jumlahPelanggan, 1);
  });

  test('Promosi pelanggan menjadi admin lalu dikembalikan', () async {
    await isiDuaAkun();
    prov.mulai();
    await Future<void>.delayed(Duration.zero);

    final budi = prov.pengguna.firstWhere((u) => u.id == 'uid-budi');
    expect(budi.role, UserRole.customer);

    final error = await prov.ubahPeran(budi, UserRole.admin);
    expect(error, isNull);
    expect(await layanan.bacaPeran('uid-budi'), UserRole.admin);
    expect(prov.jumlahAdmin, 2);

    // Ambil ulang objeknya: instance `budi` di atas masih peran lama,
    // sedangkan provider sudah memperbarui daftarnya.
    final budiAdmin = prov.pengguna.firstWhere((u) => u.id == 'uid-budi');
    final error2 = await prov.ubahPeran(budiAdmin, UserRole.customer);
    expect(error2, isNull);
    expect(await layanan.bacaPeran('uid-budi'), UserRole.customer);
    // Daftar provider segera diperbarui (tanpa menunggu snapshot berikutnya).
    expect(prov.pengguna.firstWhere((u) => u.id == 'uid-budi').role,
        UserRole.customer);
    expect(prov.pengguna.where((u) => u.role == UserRole.admin).length, 1);
  });

  test('Mengubah ke peran yang sama tidak melakukan apa pun', () async {
    await isiDuaAkun();
    prov.mulai();
    await Future<void>.delayed(Duration.zero);

    final admin = prov.pengguna.firstWhere((u) => u.role == UserRole.admin);
    final error = await prov.ubahPeran(admin, UserRole.admin);
    expect(error, isNull);
    expect(prov.jumlahAdmin, 1);
  });
}
