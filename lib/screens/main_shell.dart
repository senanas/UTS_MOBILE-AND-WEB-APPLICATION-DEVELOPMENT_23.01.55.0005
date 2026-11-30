import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/watch_provider.dart';
import '../services/layanan_chronostore.dart';
import 'dashboard_screen.dart';
import 'kelola_pengguna_screen.dart';
import 'kelola_pesanan_screen.dart';
import 'login_screen.dart';
import 'reminder_screen.dart';
import 'riwayat_transaksi_screen.dart';
import 'watch_list_screen.dart';

/// Shell utama setelah login.
///
/// Hak akses dibedakan di sini:
///   Admin    (0..5): Dashboard · Data Jam · Pengingat · Riwayat · Pesanan · Pengguna
///   Pelanggan(0..3): Dashboard · Katalog   · Pengingat · Riwayat
///
/// [kelola_pengguna_screen] menyediakan `navItemsUntuk` yang dipakai setiap
/// halaman agar menu yang tampil selalu sama dengan halaman yang dibangun.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    // Siapkan produk awal sekali saja saat halaman utama dibuka.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Tunggu produk awal siap dulu, lalu segarkan katalog.
      await _isiJamAwal();
      if (mounted) await context.read<WatchProvider>().refresh();
    });
  }

  Future<void> _isiJamAwal() async {
    if (_seeded || !mounted) return;
    _seeded = true;
    // Sebelumnya hanya admin yang menyiapkan produk awal. Akibatnya akun
    // pelanggan baru bisa melihat katalog kosong bila belum pernah ada admin
    // yang login di project ini. Sekarang semua peran memastikannya; bila
    // koleksi sudah berisi, tidak ada penulisan sama sekali (hanya 1 read),
    // dan bila Rules menolak tulis, error ditelan agar aplikasi tetap jalan.
    try {
      await context.read<LayananChronoStore>().pastikanProdukAwal();
    } catch (_) {
      // Firestore belum dibuat di Console / Rules belum dipublish.
      // Jangan membuat aplikasi gagal dibuka; pesan ada di panduan Minggu 10.
    }
  }

  void _onNavTap(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn) {
      return const LoginScreen();
    }

    final isAdmin = auth.isAdmin;
    final menu = navItemsUntuk(isAdmin: isAdmin);

    // Jaga-jaga: bila peran berubah (admin → pelanggan) saat berada di tab
    // yang tidak tersedia untuk peran baru, kembalikan ke Dashboard.
    final index = _currentIndex >= menu.length ? 0 : _currentIndex;

    switch (index) {
      case 0:
        return DashboardScreen(navIndex: index, onNavTap: _onNavTap);
      case 1:
        return WatchListScreen(navIndex: index, onNavTap: _onNavTap);
      case 2:
        return ReminderScreen(navIndex: index, onNavTap: _onNavTap);
      case 3:
        return RiwayatTransaksiScreen(navIndex: index, onNavTap: _onNavTap);
      case 4:
        // Halaman ini juga memverifikasi peran sendiri (guard).
        return KelolaPesananScope(
          child: KelolaPesananScreen(navIndex: index, onNavTap: _onNavTap),
        );
      case 5:
        return KelolaPenggunaScope(
          child: KelolaPenggunaScreen(navIndex: index, onNavTap: _onNavTap),
        );
      default:
        return DashboardScreen(navIndex: 0, onNavTap: _onNavTap);
    }
  }
}
