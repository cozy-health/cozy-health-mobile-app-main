import '../../../../core/theme/app_spacing.dart';
import '../widgets/settings_reference_scaffold.dart';
import 'package:flutter/material.dart';
import '../widgets/launch_billing_panel.dart';

class RestorePurchasesScreen extends StatelessWidget {
  const RestorePurchasesScreen({super.key});
  @override
  Widget build(BuildContext context) => SettingsReferenceScaffold(
    appBar: AppBar(title: const Text('Restore purchases')),
    body: const SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(pageGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Use the same store account you originally paid with to restore access.',
            ),
            SizedBox(height: 16),
            LaunchBillingPanel(
              showPurchaseOptions: false,
              showStudentVerification: false,
            ),
          ],
        ),
      ),
    ),
  );
}
