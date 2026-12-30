import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../models/RiderAccount.dart';
import '../../../../models/UserType.dart';
import '../../../../services/auth_service.dart';
import '../../../../themes/app_theme.dart';
import '../controllers/riders_controller.dart';
import 'shop_riders_view.dart';

/// Platform admins approve riders for the whole marketplace; a shop admin
/// manages their own shop's riders.
class RidersPage extends StatelessWidget {
  const RidersPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => Obx(() =>
      AuthService.to.userType.value == UserType.SHOP_ADMIN
          ? const ShopRidersView()
          : const RidersView());
}

class RidersView extends GetView<RidersController> {
  const RidersView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Riders')),
        body: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.error.value != null) {
            return Center(child: Text(controller.error.value!));
          }
          if (controller.riders.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'No riders yet. They appear here after signing up in the delivery app.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: controller.riders.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) => Obx(() {
              final RiderAccount rider = controller.riders[index];
              return RiderTile(
                rider: rider,
                saving: controller.saving.contains(rider.id),
                onApprovedChanged: (approved) =>
                    _setApproved(context, rider, approved),
              );
            }),
          );
        }),
      );

  Future<void> _setApproved(
      BuildContext context, RiderAccount rider, bool approved) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool saved = await controller.setApproved(rider, approved);
    messenger.showSnackBar(SnackBar(
      content: Text(!saved
          ? 'Could not update ${rider.name}. Please try again.'
          : approved
              ? '${rider.name} can now deliver.'
              : '${rider.name} no longer gets new deliveries.'),
    ));
  }
}

class RiderTile extends StatelessWidget {
  final RiderAccount rider;
  final bool saving;
  final ValueChanged<bool> onApprovedChanged;

  const RiderTile({
    Key? key,
    required this.rider,
    required this.onApprovedChanged,
    this.saving = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final String details = [rider.phone, rider.email, rider.area]
        .where((v) => v.isNotEmpty)
        .join('\n');
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md)),
      child: ListTile(
        leading: CircleAvatar(child: Text(rider.name[0].toUpperCase())),
        title: Text(rider.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
            '${rider.approved ? 'Approved' : 'Waiting for approval'}'
            '${details.isEmpty ? '' : '\n$details'}'),
        trailing: saving
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2))
            : rider.approved
                ? OutlinedButton(
                    onPressed: () => onApprovedChanged(false),
                    child: const Text('Suspend'))
                : ElevatedButton(
                    onPressed: () => onApprovedChanged(true),
                    child: const Text('Approve')),
      ),
    );
  }
}
