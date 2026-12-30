import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:cozy_health/core/models/quiz_attempt.dart';
import 'package:cozy_health/core/routing/app_router.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/features/quiz/domain/clinical_assessment.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_taking_screen.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_selection_screen.dart';
import 'package:cozy_health/features/quiz/presentation/widgets/clinical_disclaimer_sheet.dart';
import 'package:cozy_health/features/quiz/presentation/widgets/quiz_support_sheet.dart';
import '../../support/local_fonts.dart';
import '../../support/repository_fixture.dart';
import 'assessment_fixture.dart';
import 'package:cozy_health/core/storage/encrypted_hive.dart';
import 'package:cozy_health/features/quiz/data/quiz_repository.dart';

class _FlowRepository extends QuizRepository {
  @override
  Future<QuizAttempt> saveAttempt(QuizAttempt attempt) async => attempt;
  @override
  Future<List<ClinicalAssessment>> catalog() async => ClinicalAssessment.all
      .map((a) => ClinicalAssessment.fromDefinition(assessmentFixture(a)))
      .toList();
  @override
  Future<List<QuizAttempt>> fetchAttempts() async => [];
}

class _PublishedFlowRepository extends _FlowRepository {
  bool published = false;
  @override
  Future<List<ClinicalAssessment>> catalog() async => published
      ? [
          ClinicalAssessment.fromDefinition({
            ...assessmentFixture(ClinicalAssessment.gad7),
            'slug': 'admin-published-fixture',
            'title': 'Admin published fixture',
            'type': 'wellness',
          }),
        ]
      : [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = RepositoryFixture<QuizAttempt>(
    LocalDbService.quizAttemptBoxName,
    QuizAttemptAdapter(),
  );
  setUpAll(() async {
    await fixture.open();
    await EncryptedHive.openBox<String>(LocalDbService.syncQueueBoxName);
    LocalDbService.instance.syncPaused = true;
  });
  setUp(() async {
    await fixture.reset();
    await LocalDbService.instance.syncQueueBox.clear();
    await installLocalTestFonts();
    final settings = await LocalDbService.instance.settingsBox();
    await settings.put(ClinicalDisclaimerSheet.acknowledgementKey, true);
    fixture.body = {
      'data': {
        'data': ClinicalAssessment.all.map(assessmentFixture).toList(),
        'last_page': 1,
      },
    };
  });
  tearDown(resetLocalTestFonts);
  tearDownAll(fixture.close);
  testWidgets(
    'refresh discovers newly published admin assessments without reinstall',
    (tester) async {
      final repository = _PublishedFlowRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: QuizSelectionScreen(repository: repository),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No assessments are available yet'), findsOneWidget);
      repository.published = true;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Admin published fixture'), findsOneWidget);
      repository.published = false;
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text('Admin published fixture'), findsNothing);
      expect(find.text('No assessments are available yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final assessment in ClinicalAssessment.all) {
    testWidgets(
      '${assessment.id} submits every answer with real ID and score',
      (tester) async {
        Map<String, dynamic>? submitted;
        final router = GoRouter(
          initialLocation: '/taking',
          routes: [
            GoRoute(
              path: '/taking',
              builder: (_, _) => QuizTakingScreen(
                repository: _FlowRepository(),
                extra: {
                  'id': assessment.id,
                  'type': 'clinical',
                  'definition': assessmentFixture(assessment),
                },
              ),
            ),
            GoRoute(
              path: AppRouter.quizResults,
              builder: (_, state) {
                submitted = Map<String, dynamic>.from(state.extra as Map);
                return const Scaffold(body: Text('Submitted'));
              },
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(routerConfig: router, theme: AppTheme.light),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await tester.tap(find.text('I understand'));
          await Future<void>.delayed(const Duration(milliseconds: 30));
        });
        await tester.pumpAndSettle();
        for (
          var question = 0;
          question < assessment.questions.length;
          question++
        ) {
          expect(
            find.text('${question + 1} of ${assessment.questions.length}'),
            findsOneWidget,
          );
          await tester.ensureVisible(find.text('Several days'));
          await tester.tap(find.text('Several days'));
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            await tester.tap(
              find.text(
                question == assessment.questions.length - 1
                    ? 'Submit'
                    : 'Continue',
              ),
            );
            await Future<void>.delayed(const Duration(milliseconds: 100));
          });
          await tester.pumpAndSettle();
        }
        expect(submitted!['id'], assessment.id);
        expect(submitted!['score'], assessment.questions.length);
        expect(
          submitted!['answers'],
          List.generate(assessment.questions.length, (i) => i * 10 + 101),
        );
      },
    );
  }
  testWidgets('changing a previous answer replaces its score contribution', (
    tester,
  ) async {
    Map<String, dynamic>? submitted;
    final router = GoRouter(
      initialLocation: '/taking',
      routes: [
        GoRoute(
          path: '/taking',
          builder: (_, _) => QuizTakingScreen(
            repository: _FlowRepository(),
            extra: {
              'id': 'gad-7',
              'type': 'clinical',
              'definition': assessmentFixture(ClinicalAssessment.gad7),
            },
          ),
        ),
        GoRoute(
          path: AppRouter.quizResults,
          builder: (_, state) {
            submitted = Map<String, dynamic>.from(state.extra as Map);
            return const Scaffold(body: Text('Submitted'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.light),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('I understand'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Nearly every day'));
    await tester.pump();
    await tester.tap(find.text('Nearly every day'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    for (var question = 0; question < 7; question++) {
      await tester.ensureVisible(find.text('Not at all'));
      await tester.pump();
      await tester.tap(find.text('Not at all'));
      await tester.pump();
      await tester.runAsync(() async {
        await tester.tap(find.text(question == 6 ? 'Submit' : 'Continue'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
    }
    expect(submitted!['score'], 0);
    expect(submitted!['answers'], List.generate(7, (i) => i * 10 + 100));
  });
  testWidgets(
    'first assessment requires disclaimer and cancellation does not acknowledge',
    (tester) async {
      final settings = await LocalDbService.instance.settingsBox();
      await tester.runAsync(
        () => settings.delete(ClinicalDisclaimerSheet.acknowledgementKey),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => ClinicalDisclaimerSheet.show(context),
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(() => tester.tap(find.text('Start')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Not a substitute for professional care. This is not a diagnosis.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(settings.get(ClinicalDisclaimerSheet.acknowledgementKey), isNull);
      await tester.runAsync(() => tester.tap(find.text('Start')));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('I understand'));
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pumpAndSettle();
      expect(settings.get(ClinicalDisclaimerSheet.acknowledgementKey), isNull);
      await tester.runAsync(() => tester.tap(find.text('Start')));
      await tester.pumpAndSettle();
      expect(find.text('Before we start'), findsOneWidget);
    },
  );
  testWidgets(
    'chooser includes both clinical cards and hides legacy assessments',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: QuizSelectionScreen(repository: _FlowRepository()),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      expect(find.text(ClinicalAssessment.phq9.title), findsOneWidget);
      expect(find.text(ClinicalAssessment.gad7.title), findsOneWidget);
      expect(find.text('Sleep Hygiene Check'), findsNothing);
      expect(find.text('Relationship Boundaries'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('support sheet is optional and leaves the results visible', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                const Text('Results'),
                TextButton(
                  onPressed: () => QuizSupportSheet.show(context),
                  child: const Text('Support'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Support'));
    await tester.pumpAndSettle();
    expect(find.text("I'm okay right now"), findsOneWidget);
    await tester.tap(find.text("I'm okay right now"));
    await tester.pumpAndSettle();
    expect(find.text('Results'), findsOneWidget);
    expect(find.text('Support is here for you'), findsNothing);
  });
}
