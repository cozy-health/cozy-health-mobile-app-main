import 'package:flutter/material.dart';

import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/blocking_layout.dart';
import '../../../../core/widgets/cozy_dialog.dart';
import '../../../../core/widgets/state_art.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../data/native_billing_service.dart';
import '../widgets/settings_reference_scaffold.dart';

class RestorePurchasesScreen extends StatefulWidget {
  const RestorePurchasesScreen({super.key});

  @override
  State<RestorePurchasesScreen> createState() => _RestorePurchasesScreenState();
}

class _RestorePurchasesScreenState extends State<RestorePurchasesScreen> {
  final _billing = NativeBillingService.instance;

  Future<void> _restore() async {
    await _billing.restore();
    if (!mounted ||
        _billing.message?.startsWith('Purchases could not be restored') !=
            true) {
      return;
    }
    final again = await showDialog<bool>(
      context: context,
      builder: (dialog) => CozyDialog(
        title: const Text('Purchases not restored'),
        content: Text(_billing.message!),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Restore purchases'),
          ),
        ],
      ),
    );
    if (again == true && mounted) await _restore();
  }

  @override
  Widget build(BuildContext context) => SettingsReferenceScaffold(
    appBar: AppBar(title: const Text('Restore purchases')),
    body: ListenableBuilder(
      listenable: _billing,
      builder: (context, _) => BlockingLayout(
        art: const StateArt(icon: Icons.sync_rounded),
        title: 'Already paid?',
        message: 'Use the same store account you paid with.',
        actions: [
          WellnessPanel(
            child: Column(
              children: [
                for (final (icon, title, detail) in const [
                  (
                    Icons.credit_card_outlined,
                    'We check with your store',
                    'No new charge',
                  ),
                  (
                    Icons.shield_outlined,
                    'Access returns',
                    'Only after the purchase is confirmed',
                  ),
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(icon, color: wellnessAccentInk(context)),
                    title: Text(title),
                    subtitle: Text(detail),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_billing.message case final message?) ...[
            Semantics(
              liveRegion: true,
              child: Text(message, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 12),
          ],
          AppButton(
            key: const ValueKey('restore-store-purchases'),
            text: 'Restore purchases',
            isLoading: _billing.busy || _billing.loading,
            onPressed: _billing.busy || _billing.loading ? null : _restore,
          ),
        ],
      ),
    ),
  );
}
