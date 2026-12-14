import 'package:flutter/material.dart';

/// Dialog alasan pembatalan pesanan (Minggu 15 — "Tolak reservasi tanpa
/// alasan" termasuk anti-pola yang dilarang modul).
///
/// Mengembalikan alasan yang sudah di-trim bila admin menekan tombol
/// konfirmasi, atau `null` bila admin membatalkan dialog. Alasan divisasi
/// minimal 5 karakter supaya pelanggan mendapat informasi yang berguna.
Future<String?> mintaAlasanPembatalan(
  BuildContext context, {
  required String namaPelanggan,
}) async {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DialogAlasan(namaPelanggan: namaPelanggan),
  );
}

class _DialogAlasan extends StatefulWidget {
  final String namaPelanggan;

  const _DialogAlasan({required this.namaPelanggan});

  @override
  State<_DialogAlasan> createState() => _DialogAlasanState();
}

class _DialogAlasanState extends State<_DialogAlasan> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Alasan Pembatalan'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pesanan ${widget.namaPelanggan} akan dibatalkan. Alasan ini '
              'akan tampil di riwayat pesanan pelanggan.',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _controller,
              maxLines: 3,
              maxLength: 200,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Alasan (minimal 5 karakter)',
                hintText: 'Contoh: stok habis, pengiriman tidak tersedia',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final teks = (value ?? '').trim();
                if (teks.length < 5) {
                  return 'Alasan wajib minimal 5 karakter.';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() != true) return;
            Navigator.pop(context, _controller.text.trim());
          },
          child: const Text('Ya, Batalkan'),
        ),
      ],
    );
  }
}
