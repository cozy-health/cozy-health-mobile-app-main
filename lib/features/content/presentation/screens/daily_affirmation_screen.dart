import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/data/demo_mode.dart';
import '../../../../core/services/affirmation_controller.dart';
import '../../../../core/widgets/affirmation_panel.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import '../../../../core/widgets/pinned_page.dart';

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
        AppSnackbar.show(context, AppSnackbar.success('Affirmation copied'));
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
    appBar: AppBar(
      centerTitle: CozyDuoLayout.separatingFold(context) == null,
      title: Text(
        'Today’s affirmation',
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    body: PinnedPage(
      body: AffirmationPanel(controller: controller, showReflection: true),
      footer: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: () => _copy(context),
        child: const Text('Copy affirmation'),
      ),
    ),
  );
}
