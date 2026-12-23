import 'package:cozy_health/core/widgets/wellness_panel.dart';
import '../../../../core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../domain/clinical_assessment.dart';

class QuizDetailScreen extends StatelessWidget {
  const QuizDetailScreen({super.key, required this.extra});
  final Map<String, dynamic> extra;
  @override
  Widget build(BuildContext context) {
    final assessment = ClinicalAssessment.fromExtra(extra);
    final title =
        assessment?.title ?? extra['title'] as String? ?? 'Assessment';
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop())),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(pageGutter),
          children: [
            WellnessPanel(
              tinted: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(
                      context,
                    ).textTheme.headlineMedium?.copyWith(fontSize: 26),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${assessment?.minutes ?? 3} minutes · ${assessment?.questions.length ?? 3} questions',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            WellnessPanel(
              child: Text(
                assessment != null
                    ? assessment.questionTimeframe
                    : 'Take a few minutes to reflect on how you are feeling.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'This is not a diagnosis. Talk to a professional for clinical evaluation.',
            ),
            const SizedBox(height: 32),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: assessment?.definitionVersion == null
                  ? null
                  : () async {
                      try {
                        if (context.mounted) {
                          context.push(AppRouter.quizTaking, extra: extra);
                        }
                      } catch (_) {
                        if (context.mounted) {
                          AppSnackbar.show(
                            context,
                            AppSnackbar.fromLegacy(
                              content: const Text(
                                'Could not start the assessment. Please try again.',
                              ),
                            ),
                          );
                        }
                      }
                    },
              child: const Text('Start Assessment'),
            ),
            TextButton(
              onPressed: () => context.push(AppRouter.quizHistory),
              child: const Text('See results'),
            ),
          ],
        ),
      ),
    );
  }
}
