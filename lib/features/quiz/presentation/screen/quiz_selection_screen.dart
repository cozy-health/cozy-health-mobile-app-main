import 'package:cozy_health/core/widgets/wellness_panel.dart';
import '../../../../core/widgets/motion_widgets.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/models/quiz_attempt.dart';
import '../../data/quiz_repository.dart';
import '../../domain/clinical_assessment.dart';
import '../../../../core/widgets/empty_state.dart';

class QuizSelectionScreen extends StatefulWidget {
  const QuizSelectionScreen({
    super.key,
    this.availableQuizIds,
    this.repository,
  });
  final Set<String>? availableQuizIds;
  final QuizRepository? repository;
  @override
  State<QuizSelectionScreen> createState() => _QuizSelectionScreenState();
}

class _QuizSelectionScreenState extends State<QuizSelectionScreen> {
  late final QuizRepository _repository;
  late Future<List<ClinicalAssessment>> _catalog;
  String _category = 'All';
  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? QuizRepository();
    _catalog = widget.availableQuizIds?.isEmpty == true
        ? Future.value([])
        : _repository.catalog();
    _repository.fetchAttempts();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Assessments'),
      leading: BackButton(
        onPressed: () =>
            context.canPop() ? context.pop() : context.go(AppRouter.home),
      ),
    ),
    body: FutureBuilder<List<ClinicalAssessment>>(
      future: _catalog,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return EmptyState(
            title: 'Assessments could not be loaded',
            subtitle:
                'Check your connection and try again. Your saved results are still available from Results history.',
            primaryCtaLabel: 'Try again',
            onPrimaryCta: () => setState(() {
              _category = 'All';
              _catalog = _repository.catalog();
            }),
          );
        }
        if (!snapshot.hasData) {
          return const ScreenSkeleton();
        }
        final all = snapshot.data!
            .where(
              (a) =>
                  widget.availableQuizIds == null ||
                  widget.availableQuizIds!.contains(a.id),
            )
            .toList();
        if (all.isEmpty) {
          return EmptyState(
            title: 'No assessments are available yet',
            subtitle:
                'Your care team has not published any approved assessments for this account. You can check again or view your saved results.',
            primaryCtaLabel: 'Try again',
            onPrimaryCta: () => setState(() {
              _category = 'All';
              _catalog = _repository.catalog();
            }),
          );
        }
        final types = {
          'All',
          ...all.map((a) => a.definition['type'] as String? ?? 'clinical'),
        };
        final assessments = all
            .where(
              (a) => _category == 'All' || a.definition['type'] == _category,
            )
            .toList();
        return FadeIn(
          child: StreamBuilder<List<QuizAttempt>>(
            stream: _repository.watchAttempts(),
            builder: (context, attempts) {
              final completed = (attempts.data ?? [])
                  .map((a) => a.assessmentId)
                  .toSet();
              return RefreshIndicator.adaptive(
                onRefresh: () async {
                  setState(() {
                    _category = 'All';
                    _catalog = _repository.catalog();
                  });
                  await _catalog;
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (all.isEmpty) ...[
                      const Text(
                        'No approved assessments are available. Connect to refresh the catalog.',
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          _category = 'All';
                          _catalog = _repository.catalog();
                        }),
                        child: const Text('Try again'),
                      ),
                    ],
                    if (types.length > 2)
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final type in types)
                            ChoiceChip(
                              label: Text(type),
                              selected: _category == type,
                              onSelected: (_) =>
                                  setState(() => _category = type),
                            ),
                        ],
                      ),
                    for (final a in assessments) ...[
                      const SizedBox(height: 12),
                      WellnessPanel(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            a.title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.questionTimeframe),
                              Text(
                                '${a.minutes} minutes · ${a.questions.length} questions${completed.contains(a.id) ? ' · Completed' : ''}',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push(
                            AppRouter.quizDetail,
                            extra: {
                              'id': a.id,
                              'type': a.definition['type'],
                              'definition': a.definition,
                            },
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    WellnessPanel(
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primary.withValues(alpha: .12),
                              child: Icon(
                                Icons.history,
                                size: 18,
                                color: wellnessAccentInk(context),
                              ),
                            ),
                            title: const Text('Results history'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push(AppRouter.quizHistory),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primary.withValues(alpha: .12),
                              child: Icon(
                                Icons.inbox_outlined,
                                size: 18,
                                color: wellnessAccentInk(context),
                              ),
                            ),
                            title: const Text('Shared with me'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/quiz-shared'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    ),
  );
}
