import '../../../../core/routing/app_router.dart';
import '../widgets/quiz_retake_confirm_dialog.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/quiz_attempt.dart';
import '../../../../core/services/local_db_service.dart';
import '../../data/quiz_repository.dart';
import '../widgets/quiz_result_content.dart';
import '../widgets/quiz_share_actions.dart';
import '../widgets/quiz_support_sheet.dart';
import '../widgets/quiz_session_guard.dart';

class QuizResultScreen extends StatefulWidget {
  const QuizResultScreen({super.key, required this.extra});
  final Map<String, dynamic> extra;
  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen>
    with QuizSessionGuard<QuizResultScreen> {
  bool _supportShown = false;
  void _support(QuizAttempt? attempt) {
    if (attempt?.isCrisisFlagged != true ||
        _supportShown ||
        !isQuizSessionActive) {
      return;
    }
    _supportShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && isQuizSessionActive) QuizSupportSheet.show(context);
    });
  }

  @override
  void initState() {
    super.initState();
    final attempt = widget.extra['attempt'] as QuizAttempt?;
    _support(attempt);
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.extra['attempt'] as QuizAttempt?;
    if (saved == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Results')),
        body: const Center(
          child: Text('Finish an assessment to view your saved result.'),
        ),
      );
    }
    return StreamBuilder<List<QuizAttempt>>(
      stream: QuizRepository().watchAttempts(),
      initialData: LocalDbService().getAllQuizAttempts(),
      builder: (context, snapshot) {
        final found = snapshot.data?.where((a) => a.id == saved.id).firstOrNull;
        if (!isQuizSessionActive || found == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Results')),
            body: const Center(
              child: Text('This result is no longer available.'),
            ),
          );
        }
        final attempt = found;
        _support(attempt);
        return Scaffold(
          appBar: AppBar(title: const Text('Results')),
          body: CozyContentWidth(
            maxWidth: 720,
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(pageGutter),
                children: [
                  QuizResultContent(attempt: attempt, showAnswers: false),
                  const SizedBox(height: 24),
                  QuizShareActions(
                    key: ValueKey(attempt.validationState),
                    attempt: attempt,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => context.go('/quiz-selection'),
                    child: const Text('Done'),
                  ),
                  TextButton(
                    onPressed: () async {
                      final choice = await QuizRetakeConfirmDialog.show(
                        context,
                      );
                      if (!context.mounted) return;
                      if (choice == 'view') {
                        await context.push(AppRouter.quizHistory);
                        return;
                      }
                      if (choice != 'retake') return;
                      final catalog = await QuizRepository().catalog();
                      final assessment = catalog
                          .where((a) => a.id == attempt.quizSlug)
                          .firstOrNull;
                      if (context.mounted && assessment != null) {
                        context.pushReplacement(
                          '/quiz-taking',
                          extra: {
                            'id': assessment.id,
                            'definition': assessment.definition,
                          },
                        );
                      }
                    },
                    child: const Text('Retake assessment'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
