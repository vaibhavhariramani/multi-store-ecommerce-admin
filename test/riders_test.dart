import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vdsadmin/app/modules/riders/views/riders_view.dart';
import 'package:vdsadmin/app/modules/riders/views/shop_riders_view.dart';
import 'package:vdsadmin/models/RiderAccount.dart';
import 'package:vdsadmin/models/ShopRider.dart';

void main() {
  test('reads a delivery-app profile; approval defaults to off', () {
    final rider = RiderAccount.fromMap('r1', {
      'fullname': 'Ravi Kumar',
      'phone': '99999',
      'onboarding': {'areaLabel': 'Murlipura'},
    });
    expect(rider.name, 'Ravi Kumar');
    expect(rider.area, 'Murlipura');
    expect(rider.approved, isFalse);
    expect(RiderAccount.fromMap('r2', {'riderApproved': 'true'}).approved, isFalse);
    expect(RiderAccount.fromMap('r3', {}).name, 'Rider');
  });

  test('orders can go to own and approved riders, and keep the current one', () {
    const own = [RiderAccount(id: 'z', name: 'Zed'), RiderAccount(id: 'b', name: 'Bala')];
    const approved = [
      RiderAccount(id: 'a', name: 'amit', approved: true),
      RiderAccount(id: 'b', name: 'Bala', approved: true),
    ];
    final riders = mergeRiders(own, approved);
    expect(riders.map((r) => r.id), ['a', 'b', 'z']);
    expect(withAssigned(riders, id: 'a'), riders);
    expect(withAssigned(riders), riders);
    final kept = withAssigned(riders, id: 'gone', name: 'Old Rider', phone: '1');
    expect(kept.first.name, 'Old Rider');
    expect(kept, hasLength(4));
  });

  test('an invitation knows its contact, state and message', () {
    final invite = RiderInvite.fromMap('i', {
      'name': '', 'email': 'ravi@example.com', 'phone': '', 'code': 'ABCD2345',
      'shopName': 'Fresh Mart', 'status': 'pending',
      'expiresAt': Timestamp.fromDate(DateTime(2027)),
    });
    expect(invite.title, 'ravi@example.com');
    expect(invite.isExpired(DateTime(2026)), isFalse);
    expect(invite.isExpired(DateTime(2027)), isTrue);
    expect(invite.message, allOf(contains('Fresh Mart'), contains('ABCD2345')));
    expect(riderContact(' ravi@example.com '), (email: 'ravi@example.com', phone: ''));
    expect(riderContact('98290 41234'), (email: '', phone: '98290 41234'));
    expect(whatsAppNumber('98290 41234'), '919829041234');
    expect(whatsAppNumber('098290 41234'), '919829041234');
    expect(whatsAppNumber('+353 85 123 4567'), '353851234567');
    expect(whatsAppNumber('12345'), isNull);
  });

  testWidgets('adding a rider needs a contact and shows what went wrong', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: InviteRiderDialog(onInvite: (name, contact) async {
          calls.add('$name|$contact');
          return 'Enter a valid phone number.';
        }),
      ),
    ));
    await tester.tap(find.text('Create invitation'));
    await tester.pump();
    expect(calls, isEmpty);
    expect(find.text('Enter an email address or a phone number.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '12');
    await tester.tap(find.text('Create invitation'));
    await tester.pumpAndSettle();
    expect(calls, ['|12']);
    expect(find.text('Enter a valid phone number.'), findsOneWidget);
  });

  testWidgets('a waiting rider can be approved from the list', (tester) async {
    bool? change;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RiderTile(
          rider: const RiderAccount(id: 'r', name: 'Ravi'),
          onApprovedChanged: (v) => change = v,
        ),
      ),
    ));
    expect(find.textContaining('Waiting for approval'), findsOneWidget);
    await tester.tap(find.text('Approve'));
    expect(change, isTrue);
  });
}
