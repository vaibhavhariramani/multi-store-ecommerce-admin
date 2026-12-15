import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vdsadmin/app/modules/orders/controllers/orders_controller.dart';
import 'package:vdsadmin/models/BillLineItem.dart';
import 'package:vdsadmin/models/Orders.dart';

/// The document shape the customer app writes to `OnlineOrders`
/// (see OrderPlacer in the customer repo).
Map<String, dynamic> customerAppOrder({
  required String id,
  String name = 'Asha',
  String phone = '+91-9876543210',
  String address = '12 MG Road, Bengaluru',
  String status = 'placed',
  Object? total = 120,
  Object? dateOfOrder,
}) =>
    <String, dynamic>{
      'id': id,
      'cartId': id,
      'shopId': 's1',
      'name': name,
      'phone': phone,
      'address': address,
      'total': total,
      'status': status,
      'paymentMethod': 'COD',
      'paymentStatus': 'pending',
      'deliveryMethod': 'delivery',
      'deliveryCharges': '0',
      'DateOfDelivery': null,
      'riderId': null,
      'dateOfOrder': dateOfOrder,
      'pincode': '',
    };

void main() {
  group('Orders.fromJson', () {
    test('reads a customer-app order', () {
      final Orders o = Orders.fromJson(customerAppOrder(
        id: 'o1',
        dateOfOrder: Timestamp.fromMillisecondsSinceEpoch(5000),
      ));
      expect(o.orderId, 'o1');
      expect(o.customerName, 'Asha');
      expect(o.status, 'placed');
      expect(o.totalAmount, 120.0); // stored as an int, read as a double
      expect(o.deliveryCharges, '0');
      expect(o.dateOfOrder, DateTime.fromMillisecondsSinceEpoch(5000));
    });

    test('tolerates legacy orders with a non-Timestamp date', () {
      final Orders o = Orders.fromJson(customerAppOrder(id: 'o2', dateOfOrder: '1694000000000000'));
      expect(o.dateOfOrder, isNull);
    });
  });

  group('Orders table filtering', () {
    final List<Orders?> orders = <Orders?>[
      Orders.fromJson(customerAppOrder(id: 'a', name: 'Asha Rao', status: 'placed')),
      Orders.fromJson(
          customerAppOrder(id: 'b', name: 'Vikram', phone: '+91-9000000001', status: 'delivered')),
      Orders.fromJson(customerAppOrder(id: 'c', name: 'Meera', address: 'Koramangala', status: 'placed')),
    ];
    List<String> ids(List<Orders?> list) => list.map((Orders? o) => o!.orderId).toList();

    test('no filters shows everything', () {
      expect(ids(filterOrders(orders)), <String>['a', 'b', 'c']);
    });

    test('filters by status chip', () {
      expect(ids(filterOrders(orders, status: 'placed')), <String>['a', 'c']);
    });

    test('searches name, phone and address, case-insensitively', () {
      expect(ids(filterOrders(orders, query: 'asha')), <String>['a']);
      expect(ids(filterOrders(orders, query: '9000000001')), <String>['b']);
      expect(ids(filterOrders(orders, query: 'KORAMANGALA')), <String>['c']);
    });

    test('combines search and status', () {
      expect(filterOrders(orders, query: 'vikram', status: 'placed'), isEmpty);
    });
  });

  group('Orders table date sort', () {
    final Orders early = Orders.fromJson(
        customerAppOrder(id: 'early', dateOfOrder: Timestamp.fromMillisecondsSinceEpoch(1000)));
    final Orders late = Orders.fromJson(
        customerAppOrder(id: 'late', dateOfOrder: Timestamp.fromMillisecondsSinceEpoch(9000)));
    final Orders undated = Orders.fromJson(customerAppOrder(id: 'undated'));

    List<String> sorted(bool ascending) => (<Orders?>[undated, early, late]
          ..sort((Orders? a, Orders? b) => compareOrdersByDate(a, b, ascending: ascending)))
        .map((Orders? o) => o!.orderId)
        .toList();

    test('newest first by default, undated last', () {
      expect(sorted(false), <String>['late', 'early', 'undated']);
    });

    test('oldest first when ascending, undated still last', () {
      expect(sorted(true), <String>['early', 'late', 'undated']);
    });
  });

  group('POS bill line items', () {
    test('line total follows the live quantity', () {
      final BillLineItem item = BillLineItem(name: 'Rice 1kg', price: 72.5, quantity: 2);
      expect(item.lineTotal, 145);
      item.quantity.value = 3;
      expect(item.lineTotal, 217.5);
      expect(item.toJson()['lineTotal'], 217.5);
    });
  });
}
