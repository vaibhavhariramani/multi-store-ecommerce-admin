import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'promotions_controller.dart';

class CampaignFormDialog extends StatefulWidget {
  final PromotionsController controller;

  const CampaignFormDialog({Key? key, required this.controller}) : super(key: key);

  @override
  State<CampaignFormDialog> createState() => _CampaignFormDialogState();
}

class _CampaignFormDialogState extends State<CampaignFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _bodyController = TextEditingController();
  final _regionOrCountryController = TextEditingController();

  static const List<String> _audienceOptions = ['all_shop_admins', 'by_region', 'by_country'];
  String _audienceScope = _audienceOptions.first;
  DateTime _scheduledAt = DateTime.now().add(const Duration(hours: 1));
  bool _submitting = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _bodyController.dispose();
    _regionOrCountryController.dispose();
    super.dispose();
  }

  Future<void> _pickScheduledAt() async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final TimeOfDay? time =
        await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_scheduledAt));
    if (time == null) return;
    setState(() => _scheduledAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final String? error = await widget.controller.createCampaign(
      subject: _subjectController.text.trim(),
      htmlBody: _bodyController.text.trim(),
      audienceScope: _audienceScope,
      regionId: _audienceScope == 'by_region' ? _regionOrCountryController.text.trim() : null,
      country: _audienceScope == 'by_country' ? _regionOrCountryController.text.trim() : null,
      scheduledAt: _scheduledAt,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Promotional Campaign'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _subjectController,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bodyController,
                  minLines: 4,
                  maxLines: 8,
                  decoration: const InputDecoration(labelText: 'Body (HTML)'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Audience'),
                  value: _audienceScope,
                  items: _audienceOptions
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (v) => setState(() => _audienceScope = v ?? _audienceScope),
                ),
                if (_audienceScope != 'all_shop_admins') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _regionOrCountryController,
                    decoration: InputDecoration(
                      labelText: _audienceScope == 'by_region' ? 'Region id' : 'Country',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _pickScheduledAt,
                  child: Text('Send at ${_scheduledAt.toLocal()}'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Schedule'),
        ),
      ],
    );
  }
}
