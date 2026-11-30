import 'watch.dart';

/// Satu baris produk di keranjang belanja.
///
/// Data jam tangan disalin (denormalisasi) supaya keranjang tetap bisa dibaca
/// dari penyimpanan lokal walau koleksi `watches` di Firestore sedang error.
/// Harga dan stok disimpan agar checker checkout bisa memvalidasi ulang.
class CartItem {
  final String watchId;
  final String name;
  final String brand;
  final String model;
  final String? imageUrl;
  final int price;
  final int stock;
  final int quantity;

  const CartItem({
    required this.watchId,
    required this.name,
    required this.brand,
    required this.model,
    this.imageUrl,
    required this.price,
    required this.stock,
    required this.quantity,
  });

  factory CartItem.fromWatch(Watch watch, {int quantity = 1}) {
    return CartItem(
      watchId: watch.id,
      name: watch.name,
      brand: watch.brand,
      model: watch.model,
      imageUrl: watch.imageUrl,
      price: watch.price,
      stock: watch.stock,
      quantity: quantity < 1 ? 1 : quantity,
    );
  }

  CartItem copyWith({
    String? watchId,
    String? name,
    String? brand,
    String? model,
    String? imageUrl,
    int? price,
    int? stock,
    int? quantity,
  }) {
    return CartItem(
      watchId: watchId ?? this.watchId,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      imageUrl: imageUrl ?? this.imageUrl,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      quantity: quantity ?? this.quantity,
    );
  }

  int get subtotal => price * quantity;

  Map<String, dynamic> toJson() => {
        'watchId': watchId,
        'name': name,
        'brand': brand,
        'model': model,
        'imageUrl': imageUrl,
        'price': price,
        'stock': stock,
        'quantity': quantity,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      watchId: json['watchId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      price: (json['price'] as num?)?.toInt() ?? 0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}
