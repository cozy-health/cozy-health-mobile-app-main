import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/blocking_layout.dart';
import '../../../../core/widgets/state_art.dart';
import '../../data/native_billing_service.dart';

/// Opens [PurchaseProblemScreen] when a purchase started below it fails.
class PurchaseProblemListener extends StatefulWidget {
  const PurchaseProblemListener({super.key, required this.child});
  final Widget child;

  @override
  State<PurchaseProblemListener> createState() =>
      _PurchaseProblemListenerState();
}

class _PurchaseProblemListenerState extends State<PurchaseProblemListener> {
  final _billing = NativeBillingService.instance;

  @override
  void initState() {
    super.initState();
    _billing.addListener(_changed);
  }

  @override
  void dispose() {
    _billing.removeListener(_changed);
    super.dispose();
  }

  Future<void> _changed() async {
    if (!mounted || _billing.problem == null) return;
    // Only the screen on top answers, so one failure opens one page.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final problem = _billing.takeProblem();
    if (problem == null) return;
    final retry = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        builder: (_) => PurchaseProblemScreen(kind: problem.kind),
      ),
    );
    if (retry == true && mounted) {
      unawaited(_billing.purchase(problem.product));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Pops true when the person wants to try the purchase again.
class PurchaseProblemScreen extends StatelessWidget {
  const PurchaseProblemScreen({super.key, required this.kind});
  final PurchaseProblem kind;

  @override
  Widget build(BuildContext context) {
    final started = kind == PurchaseProblem.notCompleted;
    return Scaffold(
      appBar: AppBar(title: const Text('Subscription')),
      body: BlockingLayout(
        art: const StateArt(icon: Icons.error_outline_rounded),
        title: started ? 'Payment not completed' : 'Payment did not start',
        message: started
            ? 'Purchase cancelled or unsuccessful. No paid access was granted.'
            : 'Purchase did not start. No paid access was granted.',
        actions: [
          AppButton(
            text: 'Try again',
            onPressed: () => Navigator.pop(context, true),
          ),
          const SizedBox(height: 8),
          AppButton(
            text: 'Not now',
            role: AppButtonRole.tertiary,
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
  }
}
