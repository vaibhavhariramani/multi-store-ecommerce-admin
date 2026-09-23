import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'campaign_form_dialog.dart';
import 'promotions_controller.dart';

/// Super-admin-only: lists scheduled/sent promotional campaigns and lets
/// the admin schedule a new one. Actual sending happens server-side, in
/// sendScheduledPromotionalCampaigns (functions/index.js) — this is just
/// the composer.
class PromotionsView extends GetView<PromotionsController> {
  const PromotionsView({Key? key}) : super(key: key);

  Color _statusColor(String status) {
    switch (status) {
      case 'sent':
        return Colors.green;
      case 'failed':
        return Colors.red;
      case 'scheduled':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Promotions'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: controller.reload),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.dialog(CampaignFormDialog(controller: controller)),
        icon: const Icon(Icons.campaign_outlined),
        label: const Text('New Campaign'),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        final campaigns = controller.campaigns;
        if (campaigns.isEmpty) {
          return const Center(child: Text('No campaigns yet.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: campaigns.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (context, i) {
            final c = campaigns[i];
            final String status = c['status']?.toString() ?? 'draft';
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: _statusColor(status).withOpacity(0.15),
                child: Icon(Icons.campaign_outlined, color: _statusColor(status)),
              ),
              title: Text(c['subject']?.toString() ?? ''),
              subtitle: Text(
                '${c['audienceScope'] ?? ''} • $status'
                '${c['recipientCount'] != null ? ' • ${c['recipientCount']} recipients' : ''}',
              ),
              trailing: status == 'scheduled'
                  ? TextButton(
                      onPressed: () => controller.cancelCampaign(c['id'] as String),
                      child: const Text('Cancel'),
                    )
                  : null,
            );
          },
        );
      }),
    );
  }
}
