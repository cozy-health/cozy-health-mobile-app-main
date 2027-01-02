import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/quiz_attempt.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import '../../../../core/widgets/pinned_page.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../data/quiz_repository.dart';
import '../../domain/clinical_assessment.dart';

class QuizDetailScreen extends StatefulWidget {
  const QuizDetailScreen({super.key, required this.extra, this.repository});
  final Map<String, dynamic> extra;
  final QuizRepository? repository;

  @override
  State<QuizDetailScreen> createState() => _QuizDetailScreenState();
}

class _QuizDetailScreenState extends State<QuizDetailScreen> {
  Stream<List<QuizAttempt>>? _attempts;

  @override
  void initState() {
    super.initState();
    try {
      final repository = widget.repository ?? QuizRepository();
      _attempts = repository.watchAttempts();
      repository.fetchAttempts().then((_) {}, onError: (Object _) {});
    } catch (_) {
      // No local history to read; the screen shows the first-time view.
    }
  }

  void _start(BuildContext context) {
    try {
      context.push(AppRouter.quizTaking, extra: widget.extra);
    } catch (_) {
      AppSnackbar.show(
        context,
        AppSnackbar.error('Could not start the assessment. Please try again.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final assessment = ClinicalAssessment.fromExtra(widget.extra);
    final title =
        assessment?.title ?? widget.extra['title'] as String? ?? 'Assessment';
    return StreamBuilder<List<QuizAttempt>>(
      stream: _attempts,
      builder: (context, snapshot) {
        final history = [
          for (final attempt in snapshot.data ?? const <QuizAttempt>[])
            if (assessment != null &&
                (attempt.quizSlug == assessment.id ||
                    attempt.quizId == assessment.id))
              attempt,
        ]..sort((a, b) => b.completedAt.compareTo(a.completedAt));
        final returning = history.isNotEmpty;
        return Scaffold(
          appBar: AppBar(
            leading: BackButton(onPressed: () => context.pop()),
            centerTitle: CozyDuoLayout.separatingFold(context) == null,
            title: returning
                ? Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : null,
          ),
          body: PinnedPage(
            body: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: returning
                  ? _history(context, assessment!, history)
                  : _intro(context, title, assessment),
            ),
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'This is not a diagnosis. Talk to a professional for clinical evaluation.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: assessment?.definitionVersion == null
                      ? null
                      : () => _start(context),
                  child: Text(returning ? 'Take it again' : 'Start assessment'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _intro(
    BuildContext context,
    String title,
    ClinicalAssessment? assessment,
  ) {
    final theme = Theme.of(context), w = context.cozyColors.wellness;
    final timeframe = assessment?.questionTimeframe ?? '';
    final twoWeeks = RegExp(
      r'(2|two) weeks',
      caseSensitive: false,
    ).hasMatch(timeframe);
    final about = assessment == null
        ? 'Take a few minutes to reflect on how you are feeling.'
        : twoWeeks
        ? 'A short look at how the past two weeks have felt. You see your result straight away.'
        : timeframe;
    final line = BorderSide(color: theme.colorScheme.outlineVariant);
    final facts = [
      if (assessment != null) ...[
        ('${assessment.questions.length}', 'questions'),
        ('${assessment.minutes}', 'minutes'),
        if (twoWeeks) ('2', 'weeks back'),
      ],
    ];
    return [
      Center(
        child: CircleAvatar(
          radius: 40,
          backgroundColor: w.accentPanel(theme.colorScheme),
          child: Icon(
            Icons.assignment_outlined,
            size: 36,
            color: wellnessAccentInk(context),
          ),
        ),
      ),
      const SizedBox(height: 24),
      // The side space keeps a hyphenated name such as "Check-In" together.
      Padding(
        padding: EdgeInsets.symmetric(
          horizontal: CozyDuoLayout.separatingFold(context) == null ? 24 : 0,
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(fontSize: 28),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        about,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          height: 1.55,
        ),
      ),
      if (facts.isNotEmpty) ...[
        const SizedBox(height: 32),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: line, bottom: line),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  for (final (index, fact) in facts.indexed)
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: index == 0 ? null : Border(left: line),
                        ),
                        child: Column(
                          children: [
                            Text(fact.$1, style: theme.textTheme.titleLarge),
                            Text(
                              fact.$2,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    ];
  }

  List<Widget> _history(
    BuildContext context,
    ClinicalAssessment assessment,
    List<QuizAttempt> history,
  ) {
    final theme = Theme.of(context);
    final latest = history.first;
    final maximum =
        (latest.metadata['maximum_score'] as num?)?.toInt() ??
        assessment.maximumScore;
    String word(QuizAttempt attempt) => attempt.interpretation.isEmpty
        ? attempt.severityLabel
        : attempt.interpretation;
    var change = '';
    if (history.length > 1) {
      final delta = latest.score - history[1].score;
      final points = delta.abs() == 1 ? 'point' : 'points';
      change = delta == 0
          ? ' Same as before.'
          : ' ${delta.abs()} $points ${delta < 0 ? 'lower' : 'higher'} than before.';
    }
    final soft = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return [
      Center(
        child: Semantics(
          label: '${word(latest)}, ${latest.score} of $maximum',
          excludeSemantics: true,
          child: SizedBox.square(
            dimension: 168,
            child: CustomPaint(
              painter: _ScoreRing(
                fraction: maximum <= 0 ? 0 : latest.score / maximum,
                track: theme.colorScheme.outlineVariant,
                value: context.cozyColors.wellness.actionBlue,
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        word(latest),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 32,
                        ),
                      ),
                      Text('${latest.score} of $maximum', style: soft),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'Last taken ${DateFormat('d MMMM').format(latest.completedAt.toLocal())}.$change',
        textAlign: TextAlign.center,
        style: soft,
      ),
      if (history.length > 1) ...[
        const SizedBox(height: 32),
        Text(
          'Earlier results',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        for (final attempt in history.skip(1).take(3))
          Container(
            constraints: const BoxConstraints(minHeight: 52),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat('d MMMM').format(attempt.completedAt.toLocal()),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                SizedBox(width: 112, child: Text(word(attempt), style: soft)),
                SizedBox(
                  width: 32,
                  child: Text(
                    '${attempt.score}',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      const SizedBox(height: 8),
      Center(
        child: TextButton(
          onPressed: () => context.push(AppRouter.quizHistory),
          child: const Text('See all results'),
        ),
      ),
    ];
  }
}

class _ScoreRing extends CustomPainter {
  const _ScoreRing({
    required this.fraction,
    required this.track,
    required this.value,
  });
  final double fraction;
  final Color track, value;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(8);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (fraction > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * fraction.clamp(0, 1),
        false,
        paint..color = value,
      );
    }
  }

  @override
  bool shouldRepaint(_ScoreRing old) =>
      old.fraction != fraction || old.track != track || old.value != value;
}
