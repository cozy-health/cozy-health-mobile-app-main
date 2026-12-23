import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/cozy_dialog.dart';
import 'package:flutter/material.dart';

class ProviderShareConfirmDialog extends StatelessWidget {
  const ProviderShareConfirmDialog({
    super.key,
    this.providerName = 'your linked provider',
  });
  final String providerName;
  static Future<bool?> show(
    BuildContext context, {
    String providerName = 'your linked provider',
  }) => showDialog<bool>(
    context: context,
    builder: (_) => ProviderShareConfirmDialog(providerName: providerName),
  );
  @override
  Widget build(BuildContext context) => CozyDialog(
    scrollable: true,
    title: const Text('Share this assessment result?'),
    content: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$providerName will see', style: _heading(context)),
          _line(context, true, 'Total score and what it means'),
          _line(context, true, 'Date and suggestions'),
          const SizedBox(height: 8),
          Text('They will not see', style: _heading(context)),
          _line(context, false, 'Your individual answers'),
          _line(context, false, 'Future results, until you share them'),
          const SizedBox(height: 8),
          Text(
            'This turns on assessment sharing with your provider. You can remove access later.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(true),
        child: const Text('Share this result'),
      ),
    ],
  );

  TextStyle? _heading(BuildContext context) =>
      Theme.of(context).textTheme.titleSmall;

  Widget _line(BuildContext context, bool shared, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Icon(
          shared ? Icons.check_rounded : Icons.close_rounded,
          size: 20,
          color: shared
              ? wellnessAccentInk(context)
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
