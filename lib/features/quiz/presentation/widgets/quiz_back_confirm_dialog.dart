import '../../../../core/widgets/cozy_dialog.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/theme/app_text_styles.dart';

class QuizBackConfirmDialog extends StatelessWidget {
  const QuizBackConfirmDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => const QuizBackConfirmDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CozyDialog(
      scrollable: true,
      title: Text('Leave the assessment?', style: AppTextStyles.heading2),
      content: Text(
        'Your progress will be lost.',
        style: AppTextStyles.body1.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(false),
          child: Text(
            'Continue',
            style: AppTextStyles.body1.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        // The colour goes on the button, so the dialog fills it red.
        TextButton(
          onPressed: () => context.pop(true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text('Leave', style: AppTextStyles.body1),
        ),
      ],
    );
  }
}
