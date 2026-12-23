import '../../../../core/widgets/cozy_dialog.dart';
import '../../../../core/widgets/friendly_error.dart';
import '../../../../core/widgets/motion_widgets.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/services/streak_controller.dart';
import '../../../../core/models/streak_progress.dart';
import '../../../../core/data/demo_mode.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../data/achievements_repository.dart';
import '../../data/wellness_progress.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key, this.load});
  final Future<AchievementSnapshot> Function()? load;
  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  late Future<AchievementSnapshot> _future = _load();
  final _owner = LocalDbService().activeUserId;
  StreakController? _streak;
  @override
  void initState() {
    super.initState();
    if (_owner != null &&
        !_owner.startsWith('guest_') &&
        !DemoMode.instance.enabled) {
      _streak = StreakController()
        ..addListener(_changed)
        ..start();
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _streak?.removeListener(_changed);
    _streak?.dispose();
    super.dispose();
  }

  Future<AchievementSnapshot> _load() =>
      (widget.load ?? AchievementsRepository().load)();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), w = context.cozyColors.wellness;
    return Scaffold(
      backgroundColor: w.canvas(
        t.brightness,
        MediaQuery.highContrastOf(context),
      ),
      appBar: AppBar(title: const Text('Your achievements')),
      body: SafeArea(
        child: StreamBuilder<void>(
          stream: LocalDbService().accountChanges,
          builder: (context, _) {
            if (_owner != LocalDbService().activeUserId) {
              return const Center(
                child: Text('Reopen achievements for this account.'),
              );
            }
            return FutureBuilder<AchievementSnapshot>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: FriendlyError(
                      title: 'Your trophies could not be loaded',
                      onRetry: () => setState(() => _future = _load()),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const ScreenSkeleton();
                }
                return FadeIn(
                  child: AchievementContent(
                    snapshot: snapshot.data!,
                    streak: _streak?.progress,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class AchievementContent extends StatelessWidget {
  const AchievementContent({super.key, required this.snapshot, this.streak});
  final AchievementSnapshot snapshot;
  final StreakProgress? streak;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), w = context.cozyColors.wellness;
    final current = streak?.currentDays ?? snapshot.progress.current;
    return ListView(
      padding: EdgeInsets.all(w.page),
      children: [
        Text('Small steps, recognised', style: t.textTheme.headlineSmall),
        SizedBox(height: w.small),
        Text(
          '${snapshot.earnedCount} of ${snapshot.total} trophies earned. Your progress belongs to you.',
        ),
        SizedBox(height: w.sectionSpacing),
        if (snapshot.localOnly || snapshot.remoteUnavailable) ...[
          WellnessPanel(
            child: Text(
              snapshot.localOnly
                  ? 'Progress on this device. Sign in to keep milestones with your account.'
                  : 'Showing saved progress. Account milestones will refresh when you reconnect.',
            ),
          ),
          SizedBox(height: w.gap),
        ],
        Text('Check-ins and journal', style: t.textTheme.titleSmall),
        SizedBox(height: w.contentGap),
        _TrophyGrid([
          for (final milestone in WellnessMilestone.catalog)
            _milestone(milestone, current),
        ]),
        if (snapshot.challenges.isNotEmpty) ...[
          SizedBox(height: w.sectionSpacing),
          Text('Challenges', style: t.textTheme.titleSmall),
          SizedBox(height: w.contentGap),
          _TrophyGrid([
            for (final challenge in snapshot.challenges)
              _Trophy(
                title: challenge.title,
                description: challenge.description,
                earned: challenge.finished,
                status: !challenge.finished
                    ? 'Not earned yet. Finish the challenge to earn it.'
                    : challenge.earned == null
                    ? 'Earned'
                    : _earnedOn(challenge.earned!),
              ),
          ]),
        ],
      ],
    );
  }

  static String _earnedOn(DateTime date) =>
      'Earned ${DateFormat('d MMMM yyyy').format(date)}';

  _Trophy _milestone(WellnessMilestone milestone, int current) {
    final earned = snapshot.awards[milestone.id];
    final target = milestone.streakTarget;
    return _Trophy(
      title: milestone.title,
      description: milestone.description,
      earned: earned != null,
      status: earned != null
          ? _earnedOn(earned)
          : target != null
          ? 'Not earned yet. $current of $target check-in days in your current streak.'
          : 'Not earned yet.',
    );
  }
}

class _TrophyGrid extends StatelessWidget {
  const _TrophyGrid(this.trophies);
  final List<Widget> trophies;

  @override
  Widget build(BuildContext context) => WellnessPanel(
    child: LayoutBuilder(
      builder: (context, box) {
        final columns = MediaQuery.textScalerOf(context).scale(12) > 18 ? 2 : 3;
        return Wrap(
          runSpacing: context.cozyColors.wellness.gap,
          children: [
            for (final trophy in trophies)
              SizedBox(width: box.maxWidth / columns, child: trophy),
          ],
        );
      },
    ),
  );
}

/// A gold cup once earned, grey until then. Tapping it says how to earn it.
class _Trophy extends StatelessWidget {
  const _Trophy({
    required this.title,
    required this.description,
    required this.earned,
    required this.status,
  });
  final String title, description, status;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$title. $status',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialog) => CozyDialog(
            title: Text(title),
            content: Text('$description\n\n$status'),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            children: [
              Icon(
                Icons.emoji_events,
                size: 48,
                color: earned
                    ? const Color(0xFFE5A800)
                    : theme.colorScheme.outlineVariant,
              ),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: earned
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
