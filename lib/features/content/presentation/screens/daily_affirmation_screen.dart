import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/data/demo_mode.dart';
import '../../../../core/services/affirmation_controller.dart';
import '../../../../core/widgets/affirmation_panel.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/theme/cozy_colors.dart';

class DailyAffirmationScreen extends StatelessWidget {
  const DailyAffirmationScreen({super.key, this.controller});
  final AffirmationController? controller;

  Future<void> _copy(BuildContext context) async {
    final state = DemoMode.instance.enabled && controller == null
        ? const AffirmationState()
        : (controller ?? AffirmationController.instance).state;
    try {
      await Clipboard.setData(ClipboardData(text: state.text));
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Affirmation copied'),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackbar.show(
          context,
          AppSnackbar.error(
            "We couldn't copy this affirmation. Please try again.",
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your affirmation')),
    body: SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(context.cozyColors.wellness.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AffirmationPanel(controller: controller, showReflection: true),
              SizedBox(height: context.cozyColors.wellness.section),
              AppButton(
                text: 'Copy affirmation',
                onPressed: () => _copy(context),
              ),
              SizedBox(height: context.cozyColors.wellness.section),
            ],
          ),
        ),
      ),
    ),
  );
}
