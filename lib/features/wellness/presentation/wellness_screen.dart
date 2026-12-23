import '../../../core/widgets/wellness_panel.dart';
import '../../../core/widgets/wellness_sheet.dart';
import 'dart:async';
import '../../settings/presentation/screens/achievements_screen.dart';
import '../../settings/data/achievements_repository.dart';
import '../../../core/widgets/motion_widgets.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../crisis/presentation/screens/crisis_screens.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/widgets/plan_access_prompt.dart';
import '../../../core/repositories/wellness_repository.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/cozy_dialog.dart';

class WellnessScreen extends StatefulWidget {
  const WellnessScreen({super.key, this.packages = false});
  final bool packages;
  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> {
  final repository = WellnessRepository();
  List<Map<String, dynamic>>? rows;
  String? error;
  bool busy = false;
  final _newlyEarned = <Object?>{};

  /// Redraws an open challenge page when its progress changes here.
  final _changes = ValueNotifier(0);
  int? _unsavedBreathingId;
  int? _unsavedBreathingGeneration;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _changes.dispose();
    super.dispose();
  }

  void _openChallenge(Map<String, dynamic> row) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ListenableBuilder(
        listenable: _changes,
        builder: (_, _) => ChallengePage(
          row: rows!.firstWhere(
            (current) => current['id'] == row['id'],
            orElse: () => row,
          ),
          onComplete: busy
              ? null
              : (day) =>
                    _action(() => repository.complete(row['id'] as int, day)),
        ),
      ),
    ),
  );

  Future<void> _load() async {
    final generation = TokenStorage.generation;
    try {
      final catalog = widget.packages ? await repository.catalog() : null;
      if (widget.packages && catalog == null) {
        throw StateError('Catalog unavailable');
      }
      final data = widget.packages
          ? (catalog!['packages'] as List)
                .where(
                  (row) =>
                      row is Map &&
                      const [
                        'standard',
                        'student',
                        'premium',
                      ].contains(row['tier']),
                )
                .map((row) => Map<String, dynamic>.from(row as Map))
                .toList()
          : await repository.challenges();
      if (mounted && generation == TokenStorage.generation) {
        final open = {
          for (final row in rows ?? const <Map<String, dynamic>>[])
            if (!_done(row)) row['id'],
        };
        final earned = data
            .where((row) => open.contains(row['id']) && _done(row))
            .toList();
        _newlyEarned.addAll(earned.map((row) => row['id']));
        setState(() {
          rows = data;
          error = null;
        });
        _changes.value++;
        if (earned.isNotEmpty) unawaited(_celebrate(earned.first));
      }
    } catch (_) {
      if (mounted && generation == TokenStorage.generation) {
        setState(
          () => error =
              'Could not load ${widget.packages ? 'packages' : 'challenges'}. Please retry.',
        );
      }
    }
  }

  Future<void> _action(Future<void> Function() action) async {
    final generation = TokenStorage.generation;
    if (!await ensurePlanAccess(context, 'challenges') || !mounted) return;
    if (generation != TokenStorage.generation || busy) return;
    setState(() => busy = true);
    _changes.value++;
    try {
      await action();
      await _load();
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          const SnackBar(
            content: Text(
              'Could not save progress. Check your connection and task availability.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        _changes.value++;
      }
    }
  }

  Future<void> _openActivity(Map<String, dynamic> row) async {
    final generation = TokenStorage.generation;
    if (!await ensurePlanAccess(context, 'challenges') ||
        !mounted ||
        generation != TokenStorage.generation) {
      return;
    }
    if (row['activity'] == 'breathing') {
      final id = row['id'] as int;
      if (_unsavedBreathingId != id ||
          _unsavedBreathingGeneration != generation) {
        final finished = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) =>
                const BreathingExerciseScreen(twoMinuteChallenge: true),
          ),
        );
        if (!mounted ||
            finished != true ||
            generation != TokenStorage.generation) {
          return;
        }
        setState(() {
          _unsavedBreathingId = id;
          _unsavedBreathingGeneration = generation;
        });
      }
      await _action(() async {
        await repository.complete(id, 1, elapsedSeconds: 120);
        _unsavedBreathingId = null;
        _unsavedBreathingGeneration = null;
      });
      return;
    }
    await context.push(
      row['activity'] == 'mood' ? AppRouter.moodFeeling : AppRouter.journal,
    );
    if (mounted && generation == TokenStorage.generation) await _load();
  }

  String _status(Map<String, dynamic> row) {
    final done = (row['completed_days'] as List?)?.length ?? 0;
    final tasks = (row['tasks'] as List?)?.length ?? 0;
    if (_done(row)) return 'Challenge complete';
    if (row['enrolled'] == true) {
      return '$done of $tasks completed';
    }
    return row['activity'] == 'mood'
        ? 'Three days within one week'
        : '${row['duration_days']} days';
  }

  Future<void> _celebrate(Map<String, dynamic> row) async {
    final see = await showDialog<bool>(
      context: context,
      builder: (context) => CozyDialog(
        scrollable: true,
        title: const Text('Congratulations!', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TrophyRise(
              child: Icon(
                Icons.emoji_events,
                size: 72,
                color: Color(0xFFE5A800),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'You finished ${row['name'] ?? 'your challenge'}.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '${(row['tasks'] as List).length} of ${(row['tasks'] as List).length} done. Your new trophy is saved.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Done'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('See my trophies'),
          ),
        ],
      ),
    );
    if (see != true || !mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AchievementsScreen()));
  }

  bool _done(Map<String, dynamic> row) => challengeFinished(row);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.packages ? 'Cozy Packages' : 'Cozy Challenges'),
    ),
    body: error != null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(error!),
                TextButton(onPressed: _load, child: const Text('Try again')),
              ],
            ),
          )
        : rows == null
        ? const ScreenSkeleton()
        : rows!.isEmpty
        ? Center(
            child: widget.packages
                ? const Text('No packages are available yet.')
                : const EmptyState(
                    title: 'No challenges yet',
                    subtitle: 'New challenges will show up here.',
                    icon: Icons.emoji_events_outlined,
                  ),
          )
        : RefreshIndicator.adaptive(
            onRefresh: _load,
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: rows!.length + (widget.packages ? 0 : 1),
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, position) {
                if (!widget.packages && position == 0) {
                  return const _TrophyBanner();
                }
                final row = rows![position - (widget.packages ? 0 : 1)];
                return Card(
                  elevation: 0,
                  color: !widget.packages && _done(row)
                      ? Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: .12)
                      : Theme.of(context).colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                (row[widget.packages
                                            ? 'package_name'
                                            : 'name'] ??
                                        '')
                                    .toString(),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            if (!widget.packages)
                              _newlyEarned.contains(row['id'])
                                  ? TrophyRise(
                                      child: Icon(
                                        Icons.emoji_events,
                                        size: 36,
                                        color: _done(row)
                                            ? const Color(0xFFE5A800)
                                            : Theme.of(
                                                context,
                                              ).colorScheme.outlineVariant,
                                      ),
                                    )
                                  : Icon(
                                      Icons.emoji_events,
                                      size: 36,
                                      color: _done(row)
                                          ? const Color(0xFFE5A800)
                                          : Theme.of(
                                              context,
                                            ).colorScheme.outlineVariant,
                                    ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text((row['description'] ?? '').toString()),
                        if (widget.packages) ...[
                          const SizedBox(height: 12),
                          Text(
                            '${row['currency']} ${row['price']} / ${row['duration']}',
                          ),
                          for (final feature in row['features'] as List? ?? [])
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text('• $feature'),
                            ),
                          const SizedBox(height: 12),
                          const Text('Purchasing is not available yet.'),
                        ] else ...[
                          const SizedBox(height: 12),
                          Text(
                            _status(row),
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                          const SizedBox(height: 12),
                          if (row['enrolled'] != true)
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                              ),
                              onPressed: busy
                                  ? null
                                  : () => _action(
                                      () => repository.enroll(row['id'] as int),
                                    ),
                              child: const Text('Join challenge'),
                            )
                          else ...[
                            LinearProgressIndicator(
                              value: (row['tasks'] as List).isEmpty
                                  ? 0
                                  : (row['completed_days'] as List).length /
                                        (row['tasks'] as List).length,
                              minHeight: 6,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.outlineVariant,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            const SizedBox(height: 8),
                            if (!_done(row)) ...[
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                ),
                                onPressed: busy
                                    ? null
                                    : () => row['activity'] == null
                                          ? _openChallenge(row)
                                          : _openActivity(row),
                                child: Text(switch (row['activity']) {
                                  'mood' => 'Start a mood check-in',
                                  'journal' => 'Open journal',
                                  null => 'Open challenge',
                                  _
                                      when _unsavedBreathingId == row['id'] &&
                                          _unsavedBreathingGeneration ==
                                              TokenStorage.generation =>
                                    'Retry saving progress',
                                  _ => 'Start breathing break',
                                }),
                              ),
                            ],
                          ],
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
  );
}

class _TrophyBanner extends StatefulWidget {
  const _TrophyBanner();

  @override
  State<_TrophyBanner> createState() => _TrophyBannerState();
}

class _TrophyBannerState extends State<_TrophyBanner> {
  late final _earned = AchievementsRepository().load().then(
    (snapshot) => snapshot.earnedCount,
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FutureBuilder<int>(
      future: _earned,
      builder: (context, snapshot) {
        final count = snapshot.data;
        return Material(
          color: colors.primary,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            minVerticalPadding: 16,
            textColor: colors.onPrimary,
            iconColor: colors.onPrimary,
            leading: const CircleAvatar(
              radius: 26,
              backgroundColor: Colors.white,
              child: Icon(Icons.emoji_events, color: Color(0xFFE5A800)),
            ),
            title: Text(
              count == null
                  ? 'Your trophies'
                  : '$count ${count == 1 ? 'trophy' : 'trophies'} earned',
            ),
            subtitle: const Text('See your trophies'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AchievementsScreen(),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One challenge: the trophy it gives, how far along it is, and each day.
class ChallengePage extends StatelessWidget {
  const ChallengePage({super.key, required this.row, required this.onComplete});
  final Map<String, dynamic> row;
  final void Function(int day)? onComplete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final tasks = row['tasks'] as List, done = row['completed_days'] as List;
    final finished = challengeFinished(row);
    return Scaffold(
      appBar: AppBar(title: Text('${row['name'] ?? 'Challenge'}')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            WellnessPanel(
              tinted: true,
              child: Row(
                children: [
                  Icon(
                    Icons.emoji_events,
                    size: 56,
                    color: finished
                        ? const Color(0xFFE5A800)
                        : colors.outlineVariant,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          finished
                              ? 'You earned this trophy'
                              : 'Finish all ${tasks.length} days to earn this trophy',
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${row['description'] ?? ''}',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: tasks.isEmpty ? 0 : done.length / tasks.length,
              minHeight: 6,
              backgroundColor: colors.outlineVariant,
              borderRadius: BorderRadius.circular(3),
            ),
            const SizedBox(height: 12),
            Text(
              '${done.length} of ${tasks.length} completed',
              style: text.labelMedium?.copyWith(
                color: wellnessAccentInk(context),
              ),
            ),
            const SizedBox(height: 12),
            for (final (index, task) in tasks.indexed)
              WellnessSheetOption(
                label: 'Day ${index + 1}: $task',
                icon: done.contains(index + 1) ? null : Icons.circle_outlined,
                selected: done.contains(index + 1),
                onPressed: onComplete == null || done.contains(index + 1)
                    ? null
                    : () => onComplete!(index + 1),
              ),
          ],
        ),
      ),
    );
  }
}
