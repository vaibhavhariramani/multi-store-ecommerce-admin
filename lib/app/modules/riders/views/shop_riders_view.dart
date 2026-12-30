import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../models/ShopRider.dart';
import '../../../../themes/app_theme.dart';
import '../controllers/shop_riders_controller.dart';

/// The Riders page a shop admin gets: their own riders, and inviting more.
class ShopRidersView extends GetView<ShopRidersController> {
  const ShopRidersView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Riders'),
          actions: [
            Obx(() => controller.error.value != null || controller.isLoading.value
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.md),
                    child: TextButton.icon(
                      onPressed: () => _showInvite(context),
                      icon: const Icon(Icons.person_add_alt),
                      label: const Text('Add rider'),
                    ),
                  )),
          ],
        ),
        body: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.error.value != null) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(controller.error.value!, textAlign: TextAlign.center),
                TextButton(
                    onPressed: controller.load, child: const Text('Try again')),
              ]),
            );
          }
          final List<ShopRider> riders = controller.riders.toList();
          final List<RiderInvite> invites = controller.invites.toList();
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              const Text(
                'Your riders see and deliver only your shop\'s orders. Add a '
                'Local Bazaar rider you know, or one of your own staff.',
              ),
              const SizedBox(height: AppSpacing.lg),
              if (riders.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                  child: Column(children: [
                    const Icon(Icons.delivery_dining_outlined, size: 48),
                    const SizedBox(height: AppSpacing.sm),
                    const Text('No riders yet',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: AppSpacing.md),
                    ElevatedButton(
                      onPressed: () => _showInvite(context),
                      child: const Text('Add your first rider'),
                    ),
                  ]),
                ),
              for (final ShopRider rider in riders)
                ShopRiderTile(
                    rider: rider, onRemove: () => _confirmRemove(context, rider)),
              if (invites.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                const Text('Invitations',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: AppSpacing.sm),
              ],
              for (final RiderInvite invite in invites)
                RiderInviteTile(
                  invite: invite,
                  onShare: () => _share(invite),
                  onCopy: () => _copy(context, invite),
                  onCancel: () => _cancel(context, invite),
                ),
            ],
          );
        }),
      );

  Future<void> _showInvite(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? created = await showDialog<bool>(
      context: context,
      builder: (_) => InviteRiderDialog(
        onInvite: (name, contact) =>
            controller.invite(name: name, contact: contact),
      ),
    );
    if (created == true) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Invitation ready. Now send it to the rider.')));
    }
  }

  Future<void> _share(RiderInvite invite) async {
    // Without a number, WhatsApp asks who to send it to.
    final String number = whatsAppNumber(invite.phone) ?? '';
    await launchUrl(
      Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(invite.message)}'),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _copy(BuildContext context, RiderInvite invite) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: invite.message));
    messenger.showSnackBar(
        const SnackBar(content: Text('Copied. Paste it in a message to the rider.')));
  }

  Future<void> _cancel(BuildContext context, RiderInvite invite) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (!await controller.cancelInvite(invite)) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not remove the invitation. Please try again.')));
    }
  }

  Future<void> _confirmRemove(BuildContext context, ShopRider rider) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${rider.name}?'),
        content: const Text(
            'They stop seeing your new orders. An order they already have stays '
            'with them until you give it to someone else.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (sure != true) return;
    final bool removed = await controller.remove(rider);
    messenger.showSnackBar(SnackBar(
        content: Text(removed
            ? '${rider.name} is no longer your rider.'
            : 'Could not remove ${rider.name}. Please try again.')));
  }
}

class ShopRiderTile extends StatelessWidget {
  final ShopRider rider;
  final VoidCallback onRemove;
  const ShopRiderTile({Key? key, required this.rider, required this.onRemove})
      : super(key: key);

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md)),
        child: ListTile(
          leading: CircleAvatar(child: Text(rider.name[0].toUpperCase())),
          title: Text(rider.name,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: rider.phone.isEmpty ? null : Text(rider.phone),
          trailing:
              OutlinedButton(onPressed: onRemove, child: const Text('Remove')),
        ),
      );
}

class RiderInviteTile extends StatelessWidget {
  final RiderInvite invite;
  final VoidCallback onShare;
  final VoidCallback onCopy;
  final VoidCallback onCancel;
  const RiderInviteTile({
    Key? key,
    required this.invite,
    required this.onShare,
    required this.onCopy,
    required this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool open = !invite.declined && !invite.isExpired();
    final String state = invite.declined
        ? 'Declined'
        : open
            ? 'Waiting for an answer'
            : 'Expired';
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(invite.title,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(invite.title == invite.contact
                ? state
                : '${invite.contact}\n$state'),
            if (open) ...[
              const SizedBox(height: AppSpacing.sm),
              SelectableText('Code: ${invite.code}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, letterSpacing: 1.5)),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
              if (open) ...[
                ElevatedButton(
                    onPressed: onShare, child: const Text('Send on WhatsApp')),
                OutlinedButton(
                    onPressed: onCopy, child: const Text('Copy message')),
              ],
              TextButton(
                  onPressed: onCancel,
                  child: Text(open ? 'Cancel invitation' : 'Clear')),
            ]),
          ],
        ),
      ),
    );
  }
}

class InviteRiderDialog extends StatefulWidget {
  /// Returns an error message, or null when the invitation was created.
  final Future<String?> Function(String name, String contact) onInvite;
  const InviteRiderDialog({Key? key, required this.onInvite}) : super(key: key);

  @override
  State<InviteRiderDialog> createState() => _InviteRiderDialogState();
}

class _InviteRiderDialogState extends State<InviteRiderDialog> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _contact = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_contact.text.trim().isEmpty) {
      setState(() => _error = 'Enter an email address or a phone number.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final String? error = await widget.onInvite(_name.text, _contact.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Add a rider'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                  'They join once they accept in the Local Bazaar Delivery app. '
                  'New riders sign up there first.'),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _contact,
                keyboardType: TextInputType.emailAddress,
                onSubmitted: (_) => _saving ? null : _submit(),
                decoration: InputDecoration(
                    labelText: 'Email or phone number',
                    errorText: _error,
                    errorMaxLines: 3),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context, false),
              child: const Text('Close')),
          ElevatedButton(
              onPressed: _saving ? null : _submit,
              child: Text(_saving ? 'Creating…' : 'Create invitation')),
        ],
      );
}
