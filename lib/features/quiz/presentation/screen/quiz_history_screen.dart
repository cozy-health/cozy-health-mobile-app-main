import '../../../../core/widgets/wellness_panel.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/quiz_attempt.dart';
import '../../../../core/services/local_db_service.dart';
import '../../data/quiz_repository.dart';

class QuizHistoryScreen extends StatefulWidget {
  const QuizHistoryScreen({super.key});
  @override
  State<QuizHistoryScreen> createState() => _QuizHistoryScreenState();
}

class _QuizHistoryScreenState extends State<QuizHistoryScreen> {
  final _repository = QuizRepository();
  @override
  void initState() {
    super.initState();
    _repository.fetchAttempts();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Assessment History')),
    body: StreamBuilder<List<QuizAttempt>>(
      stream: _repository.watchAttempts(),
      initialData: LocalDbService().getAllQuizAttempts(),
      builder: (context, snapshot) {
        final attempts = [...?snapshot.data]
          ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
        return RefreshIndicator.adaptive(
          onRefresh: () async {
            await _repository.fetchAttempts();
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (attempts.isEmpty) ...[
                const Text('Your results will appear here.'),
                TextButton(
                  onPressed: () => context.push('/quiz-selection'),
                  child: const Text('Explore assessments'),
                ),
              ],
              if (attempts.isNotEmpty) ...[
                Text(
                  'Past attempts',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 8),
                WellnessPanel(
                  child: Column(
                    children: [
                      for (final (index, attempt) in attempts.indexed) ...[
                        if (index > 0) const Divider(height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            attempt.quizTitle,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          subtitle: Text(
                            '${DateFormat('d MMMM y').format(attempt.completedAt.toLocal())}${attempt.validationState != 'pending' ? '' : ' · ${attempt.validationState}'}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                attempt.severityLabel,
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                          onTap: () =>
                              context.push('/quiz-attempt/${attempt.id}'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}
