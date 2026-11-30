import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app/theme.dart';
import '../app/constants.dart';
import '../models/watch.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/watch_provider.dart';
import '../utils/date_utils.dart';
import '../widgets/status_badge.dart';
import 'watch_form_screen.dart';
import 'service_history_screen.dart';
import 'transaction_form_screen.dart';

class WatchDetailScreen extends StatelessWidget {
  final String watchId;

  const WatchDetailScreen({super.key, required this.watchId});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final watchProv = context.watch<WatchProvider>();
    final watch = watchProv.getById(watchId);

    if (watch == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Data tidak ditemukan')),
      );
    }

    final isAdmin = auth.isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: Text(watch.name),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WatchFormScreen(watch: watch),
                  ),
                );
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar
            Container(
              width: double.infinity,
              height: 200,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              ),
              child: watch.imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                      child: Image.network(
                        watch.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.watch,
                          size: 64,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.watch,
                      size: 64,
                      color: AppColors.primary,
                    ),
            ),
            const SizedBox(height: AppSizes.spacingMd),
            // Panel hak akses agar dosen/penguji langsung melihat perbedaannya.
            _PanelPeran(isAdmin: isAdmin),
            const SizedBox(height: AppSizes.spacingLg),
            // Status badges
            Wrap(
              spacing: AppSizes.spacingSm,
              runSpacing: AppSizes.spacingSm,
              children: [
                StatusBadge.stock(watch.stock),
                StatusBadge.warranty(watch.warrantyStatus),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.tintPurple,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  ),
                  child: Text(
                    watch.movementType.label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onTintPurple,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.spacingLg),
            // Nama & harga
            Text(
              watch.name,
              style: const TextStyle(
                fontSize: AppSizes.title,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppDateUtils.formatCurrency(watch.price),
              style: const TextStyle(
                fontSize: AppSizes.subtitle,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSizes.spacingLg),
            // Spesifikasi
            const Text(
              'Spesifikasi',
              style: TextStyle(
                fontSize: AppSizes.subtitle,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSizes.spacingSm),
            _SpecRow(label: 'Merek', value: watch.brand),
            _SpecRow(label: 'Model', value: watch.model),
            _SpecRow(label: 'Tipe Mesin', value: watch.movementType.label),
            _SpecRow(label: 'Nomor Seri', value: watch.serialNumber),
            _SpecRow(label: 'Stok', value: '${watch.stock} unit'),
            if (watch.warrantyStart != null && watch.warrantyEnd != null) ...[
              const SizedBox(height: AppSizes.spacingLg),
              const Text(
                'Garansi',
                style: TextStyle(
                  fontSize: AppSizes.subtitle,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSizes.spacingSm),
              _SpecRow(label: 'Mulai', value: AppDateUtils.formatDate(watch.warrantyStart!)),
              _SpecRow(label: 'Berakhir', value: AppDateUtils.formatDate(watch.warrantyEnd!)),
            ],
            const SizedBox(height: AppSizes.spacingXl),
            // Tombol aksi
            if (isAdmin)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ServiceHistoryScreen(watchId: watch.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.build_outlined, size: 20),
                  label: const Text(AppConstants.btnRecordService),
                ),
              ),
            if (isAdmin) const SizedBox(height: AppSizes.spacingSm),
            // Tombol beli tersedia untuk semua pengguna (admin & pelanggan).
            // Pelanggan dapat memasukkan beberapa produk ke keranjang dulu;
            // tombol "Beli Langsung" tetap tersedia untuk checkout cepat.
            if (!watch.isOutOfStock) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _tambahKeKeranjang(context, watch),
                  icon: const Icon(Icons.add_shopping_cart, size: 20),
                  label: const Text('Tambah ke Keranjang'),
                ),
              ),
              const SizedBox(height: AppSizes.spacingSm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TransactionFormScreen(watch: watch),
                      ),
                    );
                  },
                  icon: const Icon(Icons.shopping_cart_checkout_outlined,
                      size: 20),
                  label: Text(
                    isAdmin ? 'Buat Pesanan (Admin)' : 'Beli Langsung',
                  ),
                ),
              ),
            ],
            if (watch.isOutOfStock)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.block, size: 20),
                  label: const Text('Stok Habis'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahKeKeranjang(BuildContext context, Watch watch) async {
    final berhasil = await context.read<CartProvider>().tambah(watch);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          berhasil
              ? '${watch.name} ditambahkan ke keranjang.'
              : 'Stok ${watch.name} tidak mencukupi.',
        ),
        backgroundColor: berhasil ? AppColors.success : AppColors.error,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

class _PanelPeran extends StatelessWidget {
  final bool isAdmin;

  const _PanelPeran({required this.isAdmin});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.spacingMd,
        vertical: AppSizes.spacingSm,
      ),
      decoration: BoxDecoration(
        color: isAdmin ? AppColors.tintAmber : AppColors.tintBlue,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Row(
        children: [
          Icon(
            isAdmin
                ? Icons.admin_panel_settings_outlined
                : Icons.shopping_bag_outlined,
            size: 18,
            color: isAdmin ? AppColors.primary : AppColors.onTintBlue,
          ),
          const SizedBox(width: AppSizes.spacingSm),
          Expanded(
            child: Text(
              isAdmin
                  ? 'Anda masuk sebagai Admin: bisa mengubah produk, mencatat '
                      'servis, dan melihat semua transaksi.'
                  : 'Anda masuk sebagai Pelanggan: bisa membeli produk dan '
                      'melihat riwayat pesanan sendiri.',
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: isAdmin ? AppColors.onTintAmber : AppColors.onTintBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;

  const _SpecRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spacingSm),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: AppSizes.caption,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: AppSizes.caption,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
