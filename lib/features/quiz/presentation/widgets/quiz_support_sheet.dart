import 'package:flutter/material.dart';
import '../../../../core/utils/motion.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../crisis/presentation/widgets/next_of_kin_panel.dart';

class QuizSupportSheet extends StatelessWidget {
  const QuizSupportSheet({super.key});
  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: shouldReduceMotion(context)
        ? AnimationStyle.noAnimation
        : null,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    builder: (_) => const QuizSupportSheet(),
  );
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Support is here for you',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Your answers suggest things may feel difficult right now. You can explore support resources or speak with a professional whenever you feel ready.',
          ),
          const SizedBox(height: 20),
          const AddTrustedContact(),
          const SizedBox(height: 12),
          AppButton(
            text: 'Reach someone you trust',
            onPressed: () => NextOfKinPanel.reachSomeone(context),
          ),
          const SizedBox(height: 12),
          AppButton(
            text: 'Try a grounding exercise',
            isOutlined: true,
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.of(context).pop();
              router.push(AppRouter.grounding);
            },
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("I'm okay right now"),
          ),
        ],
      ),
    ),
  );
}
