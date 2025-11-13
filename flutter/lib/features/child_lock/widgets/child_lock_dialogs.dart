import 'package:flutter/material.dart';

Future<String?> showPinEntryDialog(
  BuildContext context, {
  String title = 'Enter PIN',
  String? subtitle,
}) {
  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();

  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (subtitle != null) ...[
                Text(subtitle),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: controller,
                autofocus: true,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: '4-digit PIN',
                  hintText: '1234',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                maxLength: 4,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.length != 4) {
                    return 'Enter a 4-digit PIN';
                  }
                  if (int.tryParse(trimmed) == null) {
                    return 'PIN must be numbers only';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(controller.text.trim());
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      );
    },
  );
}

Future<String?> showCreatePinDialog(BuildContext context) {
  final pinController = TextEditingController();
  final confirmController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Set Up Child Mode PIN'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: pinController,
                autofocus: true,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Choose 4-digit PIN',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                maxLength: 4,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.length != 4) {
                    return 'Enter a 4-digit PIN';
                  }
                  if (int.tryParse(trimmed) == null) {
                    return 'PIN must be numbers only';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm PIN',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                maxLength: 4,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.length != 4) {
                    return 'Confirm the PIN';
                  }
                  if (trimmed != pinController.text.trim()) {
                    return 'PINs do not match';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(pinController.text.trim());
              }
            },
            child: const Text('Save PIN'),
          ),
        ],
      );
    },
  );
}

