import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../models/cart_item.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../utils/date_utils.dart';
import '../widgets/empty_state.dart';
import 'transaction_form_screen.dart';

/// Halaman keranjang belanja.
///
/// Diakses lewat ikon keranjang pada AppScaffold. Keranjang menampilkan
/// semua produk yang belum di-checkout, jumlah unit, subtotal, dan tombol
/// lanjut ke form checkout (di mana metode pembayaran dipilih).
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || context.read<AuthProvider>().isAdmin) return;
      context.read<CartProvider>().muat();
    });
  }

  Future<void> _ubahJumlah(CartItem item, int delta) async {
    final prov = context.read<CartProvider>();
    final baru = item.quantity + delta;
    if (baru > item.stock) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Stok ${item.name} hanya ${item.stock} unit.'),
            backgroundColor: AppColors.warning,
          ),
        );
      }
      return;
    }
    await prov.ubahJumlah(item.watchId, baru);
  }

  Future<void> _hapus(CartItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    await context.read<CartProvider>().hapus(item.watchId);
    messenger.showSnackBar(
      SnackBar(
        content: Text('${item.name} dihapus dari keranjang.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Guard: keranjang khusus Pelanggan. Admin tidak bisa membuka halaman ini
    // walau rute dipanggil langsung dari kode lama / bookmark browser.
    final auth = context.watch<AuthProvider>();
    if (auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Keranjang Belanja')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.screenPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline,
                    size: 48, color: AppColors.textHint),
                const SizedBox(height: AppSizes.spacingMd),
                const Text(
                  'Keranjang hanya untuk Pelanggan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppSizes.body,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSizes.spacingSm),
                const Text(
                  'Sebagai Admin, buat pesanan langsung dari detail jam tangan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSizes.spacingLg),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Kembali'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final cart = context.watch<CartProvider>();
    final items = cart.items;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang Belanja'),
        centerTitle: true,
        actions: [
          if (cart.isNotEmpty)
            IconButton(
              tooltip: 'Kosongkan keranjang',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await cart.bersihkan();
                messenger.showSnackBar(
                  const SnackBar(content: Text('Keranjang dikosongkan.')),
                );
              },
            ),
        ],
      ),
      body: !cart.loaded && cart.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : cart.isEmpty
              ? EmptyState(
                  icon: Icons.shopping_cart_outlined,
                  message: 'Keranjang masih kosong.\n'
                      'Pilih jam tangan lalu tekan "Tambah Keranjang".',
                  actionLabel: 'Kembali Belanja',
                  onAction: () => Navigator.pop(context),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSizes.screenPadding,
                          AppSizes.spacingMd,
                          AppSizes.screenPadding,
                          AppSizes.spacingMd,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSizes.spacingSm),
                        itemBuilder: (context, index) =>
                            _CartTile(
                              item: items[index],
                              onMinus: () => _ubahJumlah(items[index], -1),
                              onPlus: () => _ubahJumlah(items[index], 1),
                              onHapus: () => _hapus(items[index]),
                            ),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSizes.screenPadding),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border(top: BorderSide(color: AppColors.border)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Subtotal',
                                  style: TextStyle(
                                    fontSize: AppSizes.caption,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                '${cart.jumlahItem} unit',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              AppDateUtils.formatCurrency(cart.subtotal),
                              style: const TextStyle(
                                fontSize: AppSizes.title,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Ongkir dan metode pembayaran dipilih pada halaman checkout.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textHint,
                            ),
                          ),
                          const SizedBox(height: AppSizes.spacingMd),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      TransactionFormScreen.dariKeranjang(
                                    cart.items,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.payment_outlined),
                            label: const Text('Lanjut Checkout'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _CartTile extends StatelessWidget {
  final CartItem item;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onHapus;

  const _CartTile({
    required this.item,
    required this.onMinus,
    required this.onPlus,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.spacingSm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 72,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.tintAmber,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              ),
              clipBehavior: Clip.antiAlias,
              child: item.imageUrl != null
                  ? Image.network(
                      item.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.watch,
                        color: AppColors.primary,
                        size: 34,
                      ),
                    )
                  : const Icon(
                      Icons.watch,
                      color: AppColors.primary,
                      size: 34,
                    ),
            ),
            const SizedBox(width: AppSizes.spacingSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: AppSizes.caption,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(Icons.close, size: 18),
                        color: AppColors.textHint,
                        onPressed: onHapus,
                        constraints: const BoxConstraints.tightFor(
                          width: 32,
                          height: 32,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                  Text(
                    '${item.brand} • ${item.model}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppDateUtils.formatCurrency(item.price),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSizes.spacingSm),
                  Row(
                    children: [
                      _QtyButton(icon: Icons.remove, onTap: onMinus),
                      SizedBox(
                        width: 36,
                        child: Text(
                          '${item.quantity}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _QtyButton(icon: Icons.add, onTap: onPlus),
                      const Spacer(),
                      Text(
                        AppDateUtils.formatCurrency(item.subtotal),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _QtyButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        ),
        child: Icon(icon, size: 16, color: AppColors.primary),
      ),
    );
  }
}
