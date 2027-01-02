import 'package:flutter/material.dart';

import '../../../../core/models/streak_progress.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import '../../../../core/widgets/pinned_page.dart';
import '../../../../core/widgets/wellness_panel.dart';

/// What a finished breathing session shows. The streak part is left out when
/// there is no streak to show (guests, or nothing loaded yet).
class BreathingFinished extends StatelessWidget {
  const BreathingFinished({
    super.key,
    required this.cycles,
    required this.seconds,
    required this.progress,
    required this.onDone,
    required this.onWorse,
    required this.onClose,
    required this.onAgain,
    required this.onCheckIn,
  });
  final int cycles, seconds;
  final StreakProgress? progress;
  final VoidCallback onDone, onWorse, onClose, onAgain, onCheckIn;

  String get _time {
    final minutes = seconds ~/ 60, rest = seconds % 60;
    return [
      if (minutes > 0) '$minutes ${minutes == 1 ? 'minute' : 'minutes'}',
      if (rest > 0) '$rest seconds',
    ].join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), w = context.cozyColors.wellness;
    final soft = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final streak = progress;
    final answers = [('Better', onDone), ('Same', onDone), ('Worse', onWorse)];
    Widget answer((String, VoidCallback) choice) => OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(84, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        foregroundColor: theme.colorScheme.onSurface,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        shape: const StadiumBorder(),
      ),
      onPressed: choice.$2,
      child: Text(choice.$1),
    );
    // Small phones drop the tick and tighten up so all three answers show.
    // The top half of a fold bent like a laptop is short too.
    final fold = CozyDuoLayout.separatingFold(context);
    final short =
        MediaQuery.sizeOf(context).height < 640 ||
        (fold != null && fold.width > fold.height);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Close',
          onPressed: onClose,
          icon: const Icon(Icons.close),
        ),
      ),
      body: PinnedPage(
        body: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!short) ...[
              Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: w.accentPanel(theme.colorScheme),
                  child: Icon(
                    Icons.check_rounded,
                    size: 36,
                    color: wellnessAccentInk(context),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
            Semantics(
              header: true,
              child: Text(
                'Breathing complete',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(fontSize: 28),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$cycles breaths in $_time',
              textAlign: TextAlign.center,
              style: soft,
            ),
            if (streak != null) ...[
              SizedBox(height: short ? 16 : 40),
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              SizedBox(height: short ? 12 : 24),
              _Streak(progress: streak, onCheckIn: onCheckIn),
            ],
          ],
        ),
        footer: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'How do you feel now?',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            // Wraps onto a second line when large text needs the room.
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [for (final choice in answers) answer(choice)],
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: onAgain,
                child: const Text('Breathe again'),
              ),
            ),
            // Keeps the answers clear of the bottom edge.
            if (!short) const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

String _key(DateTime day) =>
    '${day.year}-${'${day.month}'.padLeft(2, '0')}-'
    '${'${day.day}'.padLeft(2, '0')}';

class _Streak extends StatelessWidget {
  const _Streak({required this.progress, required this.onCheckIn});
  final StreakProgress progress;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), w = context.cozyColors.wellness;
    final today = DateTime.parse('${progress.localDate}T00:00:00Z');
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final done = progress.completedDates.contains(progress.localDate);
    final count = progress.currentDays;
    final title = count == 0 && !done
        ? 'No streak yet'
        : '$count ${count == 1 ? 'day' : 'days'} in a row';
    final detail = done
        ? 'Today’s check-in is done.'
        : count > 0
        ? 'Check in today to make it ${count + 1}.'
        : 'A mood check-in today is day one.';
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    Widget day(int index) {
      final date = monday.add(Duration(days: index));
      final key = _key(date);
      final complete = progress.completedDates.contains(key);
      final rest = progress.protectedDates.contains(key);
      final now = key == progress.localDate;
      return Expanded(
        child: Semantics(
          label:
              '${date.day}/${date.month}: ${complete
                  ? 'checked in'
                  : rest
                  ? 'rest day'
                  : 'no check-in'}',
          excludeSemantics: true,
          child: Column(
            children: [
              Text(
                letters[index],
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: now && !complete ? FontWeight.w800 : null,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: complete ? w.actionBlue : null,
                  border: complete
                      ? null
                      : Border.all(
                          color: now || rest
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outlineVariant,
                          width: now || rest ? 2 : 1,
                        ),
                ),
                child: complete
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Row(children: [for (var i = 0; i < 7; i++) day(i)]),
        // The space is kept once today is done, so the screen does not jump.
        SizedBox(
          height: done ? 48 : null,
          child: done
              ? null
              : Center(
                  child: TextButton(
                    onPressed: onCheckIn,
                    child: const Text('Check in now'),
                  ),
                ),
        ),
      ],
    );
  }
}
