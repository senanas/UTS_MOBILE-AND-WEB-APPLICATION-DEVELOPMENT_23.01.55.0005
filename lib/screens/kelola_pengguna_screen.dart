import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/constants.dart';
import '../app/theme.dart';
import '../models/user_account.dart';
import '../providers/auth_provider.dart';
import '../providers/kelola_akun_provider.dart';
import '../services/layanan_chronostore.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/empty_state.dart';

/// Daftar tab navigasi berbeda per peran.
///
/// Admin : Dashboard · Data Jam · Pengingat · Riwayat · Pesanan · Pengguna
/// Pelanggan: Dashboard · Katalog · Pengingat · Riwayat
///
/// Indeks yang dipakai sama pada bottom navigation (mobile) dan NavigationRail
/// (web), sehingga satu angka selalu berarti halaman yang sama di kedua layout.
List<NavItem> navItemsUntuk({required bool isAdmin}) {
  return [
    const NavItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard,
      label: AppConstants.navDashboard,
    ),
    NavItem(
      icon: Icons.watch_outlined,
      activeIcon: Icons.watch,
      label: isAdmin ? AppConstants.navWatchList : AppConstants.navKatalog,
    ),
    const NavItem(
      icon: Icons.notifications_outlined,
      activeIcon: Icons.notifications,
      label: AppConstants.navReminder,
    ),
    const NavItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
      label: AppConstants.navRiwayat,
    ),
    if (isAdmin) ...[
      const NavItem(
        icon: Icons.shopping_bag_outlined,
        activeIcon: Icons.shopping_bag,
        label: AppConstants.navPesanan,
      ),
      const NavItem(
        icon: Icons.group_outlined,
        activeIcon: Icons.group,
        label: AppConstants.navPengguna,
      ),
    ],
  ];
}

/// Halaman **Kelola Pengguna** — hanya untuk Admin.
///
/// Menampilkan seluruh akun pada collection `users` beserta perannya, lalu
/// Admin dapat mempromosikan pelanggan menjadi Admin atau mengembalikannya
/// menjadi Pelanggan. Peran disimpan di Firestore, jadi tidak perlu membuka
/// Firebase Console lagi.
class KelolaPenggunaScreen extends StatefulWidget {
  final int? navIndex;
  final ValueChanged<int>? onNavTap;

  const KelolaPenggunaScreen({
    super.key,
    this.navIndex,
    this.onNavTap,
  });

  @override
  State<KelolaPenggunaScreen> createState() => _KelolaPenggunaScreenState();
}

class _KelolaPenggunaScreenState extends State<KelolaPenggunaScreen> {
  final _cariController = TextEditingController();
  String _kataKunci = '';

  @override
  void initState() {
    super.initState();
    // Mulai berlangganan collection `users` saat halaman pertama kali dibuka.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<KelolaAkunProvider>().mulai();
    });
  }

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  void _pesan(String teks, {bool sukses = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: sukses ? AppColors.success : AppColors.error,
      ),
    );
  }

  Future<void> _ubahPeran(KelolaAkunProvider prov, UserAccount akun) async {
    final jadiAdmin = akun.role != UserRole.admin;
    final dikonfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(jadiAdmin ? 'Jadikan Admin?' : 'Jadikan Pelanggan?'),
        content: Text(
          jadiAdmin
              ? '${akun.name} (${akun.email}) akan mendapat akses mengelola '
                  'produk, melihat semua transaksi, dan mengatur pengguna lain.'
              : '${akun.name} (${akun.email}) akan kehilangan akses admin dan '
                  'hanya bisa membeli produk.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(jadiAdmin ? 'Jadikan Admin' : 'Jadikan Pelanggan'),
          ),
        ],
      ),
    );
    if (dikonfirmasi != true) return;

    final error = await prov.ubahPeran(
      akun,
      jadiAdmin ? UserRole.admin : UserRole.customer,
    );
    if (error != null) {
      _pesan(error);
    } else {
      _pesan(
        jadiAdmin
            ? '${akun.name} sekarang Admin.'
            : '${akun.name} sekarang Pelanggan.',
        sukses: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Guard: halaman ini tidak boleh diakses pelanggan walau rute dipanggil
    // langsung (mis. lewat navigasi manual).
    if (!auth.isAdmin) {
      return AppScaffold(
        title: 'Kelola Pengguna',
        currentIndex: widget.navIndex ?? 0,
        onNavTap: widget.onNavTap ?? (_) {},
        body: const EmptyState(
          icon: Icons.lock_outline,
          message: 'Halaman ini hanya untuk Admin.\n'
              'Masuk dengan akun admin untuk mengelola peran pengguna.',
        ),
      );
    }

    final prov = context.watch<KelolaAkunProvider>();
    final semua = prov.pengguna;
    final kunci = _kataKunci.trim().toLowerCase();
    final tampil = kunci.isEmpty
        ? semua
        : semua
            .where((u) =>
                u.name.toLowerCase().contains(kunci) ||
                u.email.toLowerCase().contains(kunci))
            .toList();

    return AppScaffold(
      title: 'Kelola Pengguna',
      currentIndex: widget.navIndex ?? 0,
      onNavTap: widget.onNavTap ?? (_) {},
      actions: [
        IconButton(
          tooltip: 'Muat ulang',
          onPressed: () {
            // Stream Firestore sudah real-time; tombol ini memaksa rebuild
            // agar terasa responsif bagi pengguna.
            setState(() {});
          },
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: Column(
        children: [
          _Header(
            jumlahAdmin: prov.jumlahAdmin,
            jumlahPelanggan: prov.jumlahPelanggan,
            controller: _cariController,
            onQueryChanged: (v) => setState(() => _kataKunci = v),
          ),
          Expanded(
            child: prov.memuat && semua.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : prov.error != null && semua.isEmpty
                    ? EmptyState(
                        icon: Icons.cloud_off,
                        message: '${prov.error}\n'
                            'Periksa Rules (request.auth != null) dan koneksi.',
                      )
                    : tampil.isEmpty
                        ? const EmptyState(
                            icon: Icons.group_off_outlined,
                            message: 'Tidak ada pengguna yang cocok.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              AppSizes.screenPadding,
                              0,
                              AppSizes.screenPadding,
                              AppSizes.spacingXl,
                            ),
                            itemCount: tampil.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: AppSizes.spacingSm),
                            itemBuilder: (context, index) {
                              final akun = tampil[index];
                              return _KartuPengguna(
                                akun: akun,
                                adalahSaya:
                                    akun.id == auth.currentUser?.id,
                                sibuk: prov.sibuk,
                                onUbah: () => _ubahPeran(prov, akun),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------- header --

class _Header extends StatelessWidget {
  final int jumlahAdmin;
  final int jumlahPelanggan;
  final TextEditingController controller;
  final ValueChanged<String> onQueryChanged;

  const _Header({
    required this.jumlahAdmin,
    required this.jumlahPelanggan,
    required this.controller,
    required this.onQueryChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSizes.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSizes.cardPadding),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryLight, AppColors.surface],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.tintAmber,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.manage_accounts_outlined,
                          color: AppColors.primary, size: 22),
                    ),
                    const SizedBox(width: AppSizes.spacingSm),
                    const Expanded(
                      child: Text(
                        'Hak akses akun ChronoStore',
                        style: TextStyle(
                          fontSize: AppSizes.body,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.spacingSm),
                const Text(
                  'Admin mengelola produk & semua transaksi. Pelanggan '
                  'membeli produk dan melihat riwayat pesanannya sendiri.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSizes.spacingMd),
                Row(
                  children: [
                    Expanded(
                      child: _KotakStatistik(
                        label: 'Admin',
                        nilai: jumlahAdmin,
                        ikon: Icons.admin_panel_settings_outlined,
                        warna: AppColors.primary,
                        latar: AppColors.tintAmber,
                      ),
                    ),
                    const SizedBox(width: AppSizes.spacingSm),
                    Expanded(
                      child: _KotakStatistik(
                        label: 'Pelanggan',
                        nilai: jumlahPelanggan,
                        ikon: Icons.person_outline,
                        warna: AppColors.onTintBlue,
                        latar: AppColors.tintBlue,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.spacingSm),
          TextField(
            controller: controller,
            onChanged: onQueryChanged,
            decoration: InputDecoration(
              hintText: 'Cari nama atau email pengguna',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        controller.clear();
                        onQueryChanged('');
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KotakStatistik extends StatelessWidget {
  final String label;
  final int nilai;
  final IconData ikon;
  final Color warna;
  final Color latar;

  const _KotakStatistik({
    required this.label,
    required this.nilai,
    required this.ikon,
    required this.warna,
    required this.latar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.spacingSm,
        vertical: AppSizes.spacingSm,
      ),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Row(
        children: [
          Icon(ikon, size: 18, color: warna),
          const SizedBox(width: AppSizes.spacingSm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$nilai',
                style: TextStyle(
                  fontSize: AppSizes.subtitle,
                  fontWeight: FontWeight.w700,
                  color: warna,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------- kartu --

class _KartuPengguna extends StatelessWidget {
  final UserAccount akun;
  final bool adalahSaya;
  final bool sibuk;
  final VoidCallback onUbah;

  const _KartuPengguna({
    required this.akun,
    required this.adalahSaya,
    required this.sibuk,
    required this.onUbah,
  });

  @override
  Widget build(BuildContext context) {
    final admin = akun.role == UserRole.admin;
    final inisial = akun.name.trim().isEmpty
        ? '?'
        : akun.name.trim().characters.first.toUpperCase();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor:
                      admin ? AppColors.tintAmber : AppColors.tintBlue,
                  child: Text(
                    inisial,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: admin ? AppColors.primary : AppColors.onTintBlue,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.spacingSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              akun.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: AppSizes.body,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (adalahSaya) ...[
                            const SizedBox(width: 6),
                            const Text(
                              '(Anda)',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textHint,
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        akun.email.isEmpty ? '-' : akun.email,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.spacingSm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: admin ? AppColors.tintAmber : AppColors.tintBlue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    admin ? 'Admin' : 'Pelanggan',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: admin ? AppColors.primary : AppColors.onTintBlue,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.spacingSm),
            Row(
              children: [
                Icon(
                  admin ? Icons.check_circle_outline : Icons.shopping_bag_outlined,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    admin
                        ? 'Dapat menambah, mengubah, menghapus produk'
                        : 'Dapat membeli produk & melihat riwayatnya',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                SizedBox(
                  height: 34,
                  child: OutlinedButton(
                    onPressed: sibuk ? null : onUbah,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.spacingMd,
                      ),
                      foregroundColor:
                          admin ? AppColors.onTintBlue : AppColors.primary,
                      side: BorderSide(
                        color: admin ? AppColors.tintBlue : AppColors.primary,
                      ),
                    ),
                    child: Text(
                      admin ? 'Jadikan Pelanggan' : 'Jadikan Admin',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Dipakai [AuthGate]/[MainShell] untuk menyediakan [KelolaAkunProvider]
/// dengan layanan yang sama seperti provider lain.
class KelolaPenggunaScope extends StatelessWidget {
  final Widget child;
  const KelolaPenggunaScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<KelolaAkunProvider>(
      create: (ctx) => KelolaAkunProvider(ctx.read<LayananChronoStore>()),
      child: child,
    );
  }
}
