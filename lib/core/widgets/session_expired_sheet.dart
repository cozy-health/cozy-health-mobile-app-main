import 'package:flutter/material.dart';

import 'app_button.dart';
import 'wellness_sheet.dart';

/// Opens over the log in screen, so nothing private stays behind it.
Future<void> showSessionExpired(
  BuildContext context, {
  required String message,
}) => showWellnessSheet<void>(
  context: context,
  builder: (context) => WellnessSheet(
    title: '',
    showClose: false,
    children: [
      Text(
        'Session expired',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 8),
      Text(message, textAlign: TextAlign.center),
      const SizedBox(height: 16),
      AppButton(text: 'Log In', onPressed: () => Navigator.pop(context)),
    ],
  ),
);
