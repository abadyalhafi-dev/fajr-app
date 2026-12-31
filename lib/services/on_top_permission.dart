import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/strings.dart';

/// "Appear on top" lets the alarm screen open while the phone is in use.
/// Without it Android shows only a notification then.
Future<bool> canAppearOnTop() => Permission.systemAlertWindow.isGranted;

/// Explains the permission and opens the phone's page for it.
Future<void> askToAppearOnTop(BuildContext context) async {
  if (!await _explain(context, 'on_top_title', 'on_top_body')) return;
  final result = await Permission.systemAlertWindow.request();
  if (result.isGranted || !context.mounted) return;
  // Since Android 15 this is locked for apps that did not come from a store,
  // until it is unlocked on the app's information page.
  if (await _explain(context, 'on_top_blocked_title', 'on_top_blocked_body')) {
    await openAppSettings();
  }
}

Future<bool> _explain(BuildContext context, String title, String body) async {
  if (!context.mounted) return false;
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(tr(title)),
      content: SingleChildScrollView(child: Text(tr(body))),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false), child: Text(tr('later'))),
        FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(tr('open_settings'))),
      ],
    ),
  );
  return yes ?? false;
}
