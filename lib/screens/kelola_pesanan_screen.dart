import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../models/transaction.dart';
import '../providers/auth_provider.dart';
import '../providers/kelola_pesanan_provider.dart';
import '../services/layanan_chronostore.dart';
import '../utils/date_utils.dart';
import '../utils/dialog_alasan.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';

/// Halaman **Kelola Pesanan** — khusus Admin.
///
/// Menampilkan semua pesanan pelanggan secara real-time dari `transactions`,
/// lengkap dengan data checkout. Admin dapat **mengonfirmasi** pesanan yang
/// masih menunggu menjadi "Selesai", atau **membatalkan**-nya. Perubahan
/// langsung tersinkron ke pelanggan lewat stream Firestore.
class KelolaPesananScreen extends StatefulWidget {
  final int? navIndex;
  final ValueChanged<int>? onNavTap;

  const KelolaPesananScreen({
    super.key,
    this.navIndex,
    this.onNavTap,
  });

  @override
  State<KelolaPesananScreen> createState() => _KelolaPesananScreenState();
}

class _KelolaPesananScreenState extends State<KelolaPesananScreen> {
  final _cariController = TextEditingController();
  String _kataKunci = '';
  TransactionStatus? _filter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<KelolaPesananProvider>().mulai();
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

  Future<void> _ubahStatus(
    KelolaPesananProvider prov,
    Transaction tx,
    TransactionStatus status,
  ) async {
    String? catatanAdmin;

    if (status == TransactionStatus.cancelled) {
      // Pembatalan wajib disertai alasan minimal 5 karakter.
      catatanAdmin = await mintaAlasanPembatalan(
        context,
        namaPelanggan: tx.customerName,
      );
      if (catatanAdmin == null) return;
    } else {
      final label = switch (status) {
        TransactionStatus.completed => 'Konfirmasi pesanan ini?',
        TransactionStatus.pending => 'Kembalikan ke status menunggu?',
        TransactionStatus.cancelled => '',
      };
      final isi = switch (status) {
        TransactionStatus.completed =>
          'Pesanan ${tx.customerName} akan ditandai SELESAI dan pelanggan '
              'langsung melihat status terbaru.',
        TransactionStatus.pending =>
          'Status pesanan ${tx.customerName} dikembalikan menjadi '
              '"Menunggu Konfirmasi".',
        TransactionStatus.cancelled => '',
      };

      final setuju = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(label),
          content: Text(isi),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ya, Lanjutkan'),
            ),
          ],
        ),
      );
      if (setuju != true) return;
    }

    final error = await prov.ubahStatus(
      tx.id,
      status,
      catatanAdmin: catatanAdmin ?? '',
    );
    if (error != null) {
      _pesan(error);
    } else {
      _pesan(
        status == TransactionStatus.completed
            ? 'Pesanan ${tx.customerName} dikonfirmasi.'
            : status == TransactionStatus.cancelled
                ? 'Pesanan ${tx.customerName} dibatalkan.'
                : 'Status pesanan dikembalikan ke menunggu.',
        sukses: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Guard: pelanggan tidak boleh mengelola pesanan orang lain.
    if (!auth.isAdmin) {
      return AppScaffold(
        title: 'Kelola Pesanan',
        currentIndex: widget.navIndex ?? 0,
        onNavTap: widget.onNavTap ?? (_) {},
        items: navItemsUntuk(isAdmin: false),
        body: const EmptyState(
          icon: Icons.lock_outline,
          message: 'Halaman ini hanya untuk Admin.\n'
              'Anda dapat melihat pesanan Anda pada tab Riwayat.',
        ),
      );
    }

    final prov = context.watch<KelolaPesananProvider>();
    final kunci = _kataKunci.trim().toLowerCase();

    final tampil = prov.semua.where((tx) {
      if (_filter != null && tx.status != _filter) return false;
      if (kunci.isEmpty) return true;
      return tx.customerName.toLowerCase().contains(kunci) ||
          tx.customerEmail.toLowerCase().contains(kunci) ||
          tx.watchName.toLowerCase().contains(kunci) ||
          tx.metodePembayaran.toLowerCase().contains(kunci) ||
          tx.id.toLowerCase().contains(kunci);
    }).toList();

    return AppScaffold(
      title: 'Kelola Pesanan',
      currentIndex: widget.navIndex ?? 0,
      onNavTap: widget.onNavTap ?? (_) {},
      items: navItemsUntuk(isAdmin: true),
      actions: [
        IconButton(
          tooltip: 'Muat ulang',
          icon: const Icon(Icons.refresh),
          onPressed: () => prov.mulai(),
        ),
      ],
      body: Column(
        children: [
          _Header(
            menunggu: prov.jumlahMenunggu,
            selesai: prov.jumlahSelesai,
            dibatalkan: prov.jumlahDibatalkan,
            pendapatan: prov.totalPendapatan,
            query: _kataKunci,
            controller: _cariController,
            onQueryChanged: (v) => setState(() => _kataKunci = v),
            filter: _filter,
            onFilterChanged: (f) => setState(() => _filter = f),
          ),
          Expanded(
            child: prov.memuat && prov.semua.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : prov.error != null && prov.semua.isEmpty
                    ? EmptyState(
                        icon: Icons.cloud_off,
                        message: '${prov.error}\n'
                            'Periksa koneksi dan Firestore Rules.',
                      )
                    : tampil.isEmpty
                        ? const EmptyState(
                            icon: Icons.inbox_outlined,
                            message: 'Tidak ada pesanan yang cocok.\n'
                                'Pesanan baru akan muncul di sini secara '
                                'langsung saat pelanggan checkout.',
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
                              final tx = tampil[index];
                              return _KartuPesanan(
                                tx: tx,
                                sibuk: prov.sibuk,
                                onUbah: (status) =>
                                    _ubahStatus(prov, tx, status),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

/// Provider scoped ke halaman agar stream tidak berjalan sebelum admin
/// membuka menu Kelola Pesanan.
class KelolaPesananScope extends StatelessWidget {
  final Widget child;
  const KelolaPesananScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<KelolaPesananProvider>(
      create: (ctx) => KelolaPesananProvider(ctx.read<LayananChronoStore>()),
      child: child,
    );
  }
}

// ------------------------------------------------------------------- header --

class _Header extends StatelessWidget {
  final int menunggu;
  final int selesai;
  final int dibatalkan;
  final int pendapatan;
  final String query;
  final TextEditingController controller;
  final ValueChanged<String> onQueryChanged;
  final TransactionStatus? filter;
  final ValueChanged<TransactionStatus?> onFilterChanged;

  const _Header({
    required this.menunggu,
    required this.selesai,
    required this.dibatalkan,
    required this.pendapatan,
    required this.query,
    required this.controller,
    required this.onQueryChanged,
    required this.filter,
    required this.onFilterChanged,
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
                      child: const Icon(Icons.receipt_long_outlined,
                          color: AppColors.primary, size: 22),
                    ),
                    const SizedBox(width: AppSizes.spacingSm),
                    const Expanded(
                      child: Text(
                        'Pesanan masuk pelanggan',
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
                  'Konfirmasi pesanan yang menunggu agar pelanggan '
                  'mendapat status terbaru secara real-time.',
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
                      child: _Statistik(
                        label: 'Menunggu',
                        nilai: menunggu,
                        ikon: Icons.hourglass_top,
                        warna: AppColors.onTintAmber,
                        latar: AppColors.tintAmber,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _Statistik(
                        label: 'Selesai',
                        nilai: selesai,
                        ikon: Icons.check_circle_outline,
                        warna: AppColors.onTintGreen,
                        latar: AppColors.tintGreen,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _Statistik(
                        label: 'Batal',
                        nilai: dibatalkan,
                        ikon: Icons.cancel_outlined,
                        warna: AppColors.onTintRed,
                        latar: AppColors.tintRed,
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
              hintText: 'Cari nama, email, produk, atau ID pesanan',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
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
          const SizedBox(height: AppSizes.spacingSm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ChipFilter(
                  label: 'Semua',
                  aktif: filter == null,
                  onTap: () => onFilterChanged(null),
                ),
                _ChipFilter(
                  label: 'Menunggu',
                  aktif: filter == TransactionStatus.pending,
                  onTap: () => onFilterChanged(TransactionStatus.pending),
                ),
                _ChipFilter(
                  label: 'Selesai',
                  aktif: filter == TransactionStatus.completed,
                  onTap: () => onFilterChanged(TransactionStatus.completed),
                ),
                _ChipFilter(
                  label: 'Dibatalkan',
                  aktif: filter == TransactionStatus.cancelled,
                  onTap: () => onFilterChanged(TransactionStatus.cancelled),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Statistik extends StatelessWidget {
  final String label;
  final int nilai;
  final IconData ikon;
  final Color warna;
  final Color latar;

  const _Statistik({
    required this.label,
    required this.nilai,
    required this.ikon,
    required this.warna,
    required this.latar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Column(
        children: [
          Icon(ikon, size: 16, color: warna),
          const SizedBox(height: 2),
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
            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ChipFilter extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const _ChipFilter({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSizes.spacingSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: aktif ? AppColors.primary : AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: aktif ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
              color: aktif ? AppColors.buttonPrimaryText : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------- kartu --

class _KartuPesanan extends StatelessWidget {
  final Transaction tx;
  final bool sibuk;
  final ValueChanged<TransactionStatus> onUbah;

  const _KartuPesanan({
    required this.tx,
    required this.sibuk,
    required this.onUbah,
  });

  @override
  Widget build(BuildContext context) {
    final menunggu = tx.status == TransactionStatus.pending;
    final idPendek = tx.id.length > 10 ? tx.id.substring(tx.id.length - 10) : tx.id;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.tintAmber,
                  child: const Icon(Icons.person_outline,
                      size: 18, color: AppColors.primary),
                ),
                const SizedBox(width: AppSizes.spacingSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.customerName.isEmpty ? 'Pelanggan' : tx.customerName,
                        style: const TextStyle(
                          fontSize: AppSizes.body,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'ID: $idPendek • ${AppDateUtils.formatDate(tx.transactionDate)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge.transaksi(tx.status),
              ],
            ),
            const Divider(height: AppSizes.spacingLg),
            _Baris(
              ikon: Icons.watch_outlined,
              label: 'Produk',
              nilai: '${tx.watchName} (${tx.quantity} unit)',
            ),
            if (tx.customerPhone.isNotEmpty)
              _Baris(
                ikon: Icons.phone_outlined,
                label: 'Telepon',
                nilai: tx.customerPhone,
              ),
            if (tx.customerEmail.isNotEmpty)
              _Baris(
                ikon: Icons.email_outlined,
                label: 'Email',
                nilai: tx.customerEmail,
              ),
            if (tx.alamatLengkap.isNotEmpty)
              _Baris(
                ikon: Icons.location_on_outlined,
                label: 'Alamat',
                nilai: tx.alamatLengkap,
              ),
            if (tx.notes.isNotEmpty)
              _Baris(
                ikon: Icons.note_outlined,
                label: 'Catatan',
                nilai: tx.notes,
              ),
            if (tx.catatanAdmin.isNotEmpty)
              _Baris(
                ikon: Icons.feedback_outlined,
                label: 'Alasan Admin',
                nilai: tx.catatanAdmin,
              ),
            if (tx.punyaMetodePembayaran)
              _Baris(
                ikon: Icons.payment_outlined,
                label: 'Bayar',
                nilai: tx.metodePembayaran,
              ),
            if (tx.tersimpanLokal)
              Container(
                margin: const EdgeInsets.only(top: AppSizes.spacingSm),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.spacingSm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.tintBlue,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: const Text(
                  'Tersimpan di perangkat pelanggan — tidak masuk Firestore',
                  style: TextStyle(fontSize: 11, color: AppColors.onTintBlue),
                ),
              ),
            const SizedBox(height: AppSizes.spacingSm),
            Row(
              children: [
                const Text(
                  'Total pembayaran',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const Spacer(),
                Text(
                  AppDateUtils.formatCurrency(tx.totalPrice),
                  style: const TextStyle(
                    fontSize: AppSizes.subtitle,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.spacingSm),
            Wrap(
              spacing: AppSizes.spacingSm,
              runSpacing: AppSizes.spacingSm,
              children: [
                if (menunggu && !tx.tersimpanLokal) ...[
                  SizedBox(
                    height: 36,
                    child: ElevatedButton.icon(
                      onPressed: sibuk ? null : () => onUbah(
                          TransactionStatus.completed),
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Konfirmasi Pesanan',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  SizedBox(
                    height: 36,
                    child: OutlinedButton.icon(
                      onPressed: sibuk
                          ? null
                          : () => onUbah(TransactionStatus.cancelled),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Batalkan',
                          style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.onTintRed,
                        side: const BorderSide(color: AppColors.tintRed),
                        minimumSize: const Size(0, 36),
                      ),
                    ),
                  ),
                ],
                if (!menunggu && !tx.tersimpanLokal)
                  SizedBox(
                    height: 36,
                    child: OutlinedButton.icon(
                      onPressed: sibuk
                          ? null
                          : () => onUbah(TransactionStatus.pending),
                      icon: const Icon(Icons.undo, size: 16),
                      label: const Text('Kembalikan ke Menunggu',
                          style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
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

class _Baris extends StatelessWidget {
  final IconData ikon;
  final String label;
  final String nilai;

  const _Baris({
    required this.ikon,
    required this.label,
    required this.nilai,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 15, color: AppColors.textHint),
          const SizedBox(width: AppSizes.spacingSm),
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              nilai,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
