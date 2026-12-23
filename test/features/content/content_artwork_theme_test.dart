import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/theme/app_colors.dart';
import 'package:cozy_health/core/theme/cozy_colors.dart';
import 'package:cozy_health/core/widgets/illustration_plate.dart';
import 'package:cozy_health/features/content/data/published_articles_repository.dart';
import 'package:cozy_health/features/content/presentation/widgets/recommended_article_grid.dart';
import 'package:cozy_health/features/quiz/presentation/screen/quiz_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/local_fonts.dart';
import '../../support/surface_capture.dart';

const articleSlugs = [
  'a-small-start-with-journaling',
  'putting-a-mood-check-in-into-context',
  'asking-for-the-kind-of-support-you-want',
];
const assessmentSlugs = [
  'wellbeing-check',
  'cozy-coping-and-resilience',
  'cozy-emotional-well-being',
  'cozy-low-mood',
  'cozy-social-and-relationship-well-being',
  'cozy-stress-and-anxiety',
];

Map<String, dynamic> assessment(String slug) => {
  'slug': slug,
  'title': 'Published $slug',
  'questions': <Map<String, dynamic>>[],
  'definition_version': 'published-version',
};

void main() {
  setUp(installLocalTestFonts);
  tearDown(resetLocalTestFonts);

  test(
    'published articles have distinct stable artwork after cache round trip',
    () {
      final articles = [
        for (final slug in articleSlugs)
          PublishedArticle.fromJson({
            'id': slug,
            'slug': slug,
            'title': 'Edited title',
          }),
      ];
      expect(articles.map((a) => a.artwork).toSet(), hasLength(3));
      for (final article in articles) {
        expect(
          PublishedArticle.fromJson(article.toJson()).artwork,
          article.artwork,
        );
        expect(article.detail['artwork'], article.artwork);
      }
    },
  );

  testWidgets('assessment intros show no artwork in light or dark', (
    tester,
  ) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      for (final slug in assessmentSlugs) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: QuizDetailScreen(extra: {'definition': assessment(slug)}),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsNothing, reason: slug);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets(
    'article cards retain contrast and taps across themes at large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final articles = [
        for (final slug in articleSlugs)
          PublishedArticle.fromJson({
            'id': slug,
            'slug': slug,
            'title': 'A thoughtful published article with a longer title',
          }),
      ];
      for (final base in [AppTheme.light, AppTheme.dark]) {
        for (final accent in [
          AppColors.primary,
          AppColors.success,
          AppColors.warmOrange,
          AppColors.warning,
        ]) {
          for (final highContrast in [false, true]) {
            var theme = AppTheme.withAccent(base, accent);
            if (highContrast) theme = AppTheme.highContrast(theme);
            String? opened;
            late BuildContext cardContext;
            await tester.pumpWidget(
              MaterialApp(
                theme: theme,
                builder: (_, child) =>
                    RepaintBoundary(key: surfaceCaptureKey, child: child!),
                home: MediaQuery(
                  data: MediaQueryData(
                    textScaler: const TextScaler.linear(2),
                    highContrast: highContrast,
                  ),
                  child: Scaffold(
                    body: SingleChildScrollView(
                      child: Builder(
                        builder: (context) {
                          cardContext = context;
                          return ArticleRecommendationGrid(
                            articles: articles,
                            onOpen: (article) => opened = article.id,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byType(IllustrationPlate), findsNWidgets(3));
            expect(tester.takeException(), isNull);
            await captureSurface(
              tester,
              'e06-articles-${base.brightness.name}-${accent.toARGB32()}-$highContrast',
            );
            final background = cardContext.cozyColors.wellness.accentPanel(
              theme.colorScheme,
            );
            final foreground = theme.colorScheme.onSurface;
            final light = foreground.computeLuminance(),
                dark = background.computeLuminance();
            final ratio = light > dark
                ? (light + .05) / (dark + .05)
                : (dark + .05) / (light + .05);
            expect(ratio, greaterThanOrEqualTo(4.5));
            await tester.tap(
              find.byKey(ValueKey('article-${articleSlugs.first}')),
            );
            await tester.pump();
            expect(opened, articleSlugs.first);
          }
        }
      }
    },
  );
}
