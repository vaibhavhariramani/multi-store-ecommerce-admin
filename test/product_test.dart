import 'package:flutter_test/flutter_test.dart';
import 'package:vdsadmin/models/Product.dart';

void main() {
  group('Product.fromJson', () {
    test('reads the shared Firestore product schema', () {
      final Product p = Product.fromJson({
        'barcode': 'atta',
        'name': 'Whole Wheat Atta 5 kg',
        'price': 265,
        'mrp': 299,
        'quantity': 40,
        'shopId': 'shop-1',
        'category': 'Staples',
        'image': 'https://example.com/atta.jpg',
        'currencyType': 'INR',
        'isPublished': true,
      });
      expect(p.id, 'atta');
      expect(p.name, 'Whole Wheat Atta 5 kg');
      expect(p.price, 265);
      expect(p.mrp, 299);
      expect(p.count, 40);
      expect(p.shop_id, 'shop-1');
      expect(p.img_token, 'https://example.com/atta.jpg');
      expect(p.is_published, isTrue);
    });

    test('a product without an offer has no discount (not a price of 0)', () {
      final Product p = Product.fromJson({'barcode': 'chai', 'price': 135});
      expect(p.discount, isNull);
      expect(p.discount ?? p.price, 135);
    });

    test('keeps the offer price when there is one', () {
      final Product p = Product.fromJson({'barcode': 'ghee', 'price': 360, 'discount': 335});
      expect(p.discount, 335);
    });

    test('falls back to the legacy shop_id field', () {
      final Product p = Product.fromJson({'barcode': 'x', 'shop_id': 'legacy-shop'});
      expect(p.shop_id, 'legacy-shop');
    });
  });
}
