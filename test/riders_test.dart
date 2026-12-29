import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vdsadmin/app/modules/riders/views/riders_view.dart';
import 'package:vdsadmin/models/RiderAccount.dart';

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

  test('orders can go to approved riders, and keep the current one', () {
    const riders = [
      RiderAccount(id: 'z', name: 'Zed', approved: true),
      RiderAccount(id: 'w', name: 'Waiting'),
      RiderAccount(id: 'a', name: 'amit', approved: true),
    ];
    expect(assignableRiders(riders).map((r) => r.id), ['a', 'z']);
    expect(assignableRiders(riders, assignedRiderId: 'w').map((r) => r.id), ['a', 'w', 'z']);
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
