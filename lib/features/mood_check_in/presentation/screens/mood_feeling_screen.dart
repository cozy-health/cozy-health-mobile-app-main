import 'package:cozy_health/core/widgets/mood_artwork.dart';
import 'package:cozy_health/core/widgets/state_art.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../core/widgets/safety_help_action.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/cozy_dialog.dart';
import '../../../crisis/data/next_of_kin_repository.dart';
import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/data/mood_recording_catalog.dart';
import '../../../../core/models/mood_entry.dart';
import '../../../../core/repositories/mood_repository.dart';
import '../../../home/presentation/screens/home_screen.dart';
import '../../../../core/routing/app_router.dart';
import '../../../settings/presentation/widgets/feature_paywall.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/app_scroll_body.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/security_blur.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../crisis/presentation/screens/crisis_screens.dart';
import '../../../crisis/services/crisis_detector.dart';
import '../mood_recording_controller.dart';
import 'mood_intensity_control.dart';
import '../../../../core/widgets/mood_category_grid.dart';
import 'mood_recording_widgets.dart';

class MoodFeelingScreen extends StatefulWidget {
  const MoodFeelingScreen({
    super.key,
    this.entry,
    this.initialMood,
    this.controller,
  });
  final MoodEntry? entry;
  final String? initialMood;
  final MoodRecordingController? controller;
  @override
  State<MoodFeelingScreen> createState() => _MoodFeelingScreenState();
}

class _MoodFeelingScreenState extends State<MoodFeelingScreen> {
  static const _causeGroups = [
    'Work',
    'School',
    'Relationship',
    'Sleep',
    'Health',
    'Life changes',
  ];
  static const _icons = [
    Icons.work_outline,
    Icons.school_outlined,
    Icons.people_outline,
    Icons.bedtime_outlined,
    Icons.favorite_border,
    Icons.home_outlined,
  ];
  final _scroll = ScrollController();
  String? _visibleCategory;
  String? _lastAnswerMood, _lastAnswerExpression;
  final Set<String> _expanded = {'Work', 'Previously selected'};
  late final MoodRecordingController _flow;
  MoodRecordingStep? _lastStep;
  String? _lastError;
  bool _closing = false;
  int get _step => _flow.state.step.index;
  List<Map<String, dynamic>> _rows(String key) => _flow.rows(key);
  @override
  void initState() {
    super.initState();
    _flow =
        widget.controller ??
        MoodRecordingController(
          entry: widget.entry,
          initialMood: widget.initialMood,
        );
    _visibleCategory = _flow.state.mood;
    _flow.addListener(_onFlow);
    _openSelectedGroups();
    unawaited(_flow.initialize());
  }

  void _openSelectedGroups() {
    for (final row in _rows('triggers')) {
      if (_flow.state.causes.contains(row['name'])) {
        _expanded.add(row['group_name'] as String? ?? 'Other');
      }
    }
  }

  void _onFlow() {
    if (!mounted) return;
    if (_flow.error == null) _lastError = null;
    final stage = _flow.state.step;
    final changed = _lastStep != stage;
    _lastStep = stage;
    if (stage == MoodRecordingStep.feeling &&
        (changed ||
            _visibleCategory == null ||
            _lastAnswerMood != _flow.state.mood ||
            _lastAnswerExpression != _flow.state.expression)) {
      _visibleCategory = _flow.state.mood;
    }
    _lastAnswerMood = _flow.state.mood;
    _lastAnswerExpression = _flow.state.expression;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (changed && _scroll.hasClients) _scroll.jumpTo(0);
      if (_flow.error != null && _flow.error != _lastError) {
        _lastError = _flow.error;
        AppSnackbar.show(context, AppSnackbar.error(_flow.error!));
      }
    });
  }

  void _selectFeeling(
    Map<String, dynamic> mood,
    Map<String, dynamic> feeling,
    BuildContext choiceContext,
  ) {
    _flow.selectFeeling(mood['slug'] as String, feeling['slug'] as String);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !choiceContext.mounted) return;
      Scrollable.ensureVisible(
        choiceContext,
        duration: motionDuration(
          context,
          context.cozyColors.wellness.transition,
        ),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _exit() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRouter.home);
    }
  }

  Future<void> _close() async {
    if (_flow.saving || _closing) return;
    if (!_flow.hasUnsavedChanges) {
      _exit();
      return;
    }
    _closing = true;
    final discard = await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) {
        final platform = Theme.of(context).platform;
        if (platform == TargetPlatform.iOS) {
          return CupertinoAlertDialog(
            title: const Text('Discard this entry?'),
            content: const Text('This check-in will not be saved.'),
            actions: [
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep editing'),
              ),
              CupertinoDialogAction(
                isDestructiveAction: true,
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Discard'),
              ),
            ],
          );
        }
        return CozyDialog(
          title: const Text('Discard this entry?'),
          content: const Text('This check-in will not be saved.'),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep editing'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Discard'),
            ),
          ],
        );
      },
    );
    _closing = false;
    if (discard != true || !mounted) return;
    try {
      await _flow.discard();
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          AppSnackbar.error("We couldn't discard your draft. Try again."),
        );
      }
      return;
    }
    if (mounted) _exit();
  }

  void _back() {
    if (_flow.back()) unawaited(_close());
  }

  Future<void> _offerSupport(String note) async {
    const detector = CrisisDetector();
    final signal = detector.analyze(note);
    if (detector.canTrigger('mood', signal)) {
      detector.markTriggered('mood');
      await showCrisisSupportOverlay(context, signal: signal);
    }
  }

  Future<void> _save({bool offerPlan = true}) async {
    final saved = await _flow.save();
    if (!mounted || !_flow.active) return;
    if (saved == null) {
      if (!_flow.planRequired || !offerPlan) return;
      // A refused save must not swallow a note that asks for help.
      await _offerSupport(_flow.draftNote);
      if (!mounted || !_flow.active) return;
      final unlocked = await showFeaturePaywall(context, 'mood_checkin');
      if (unlocked && mounted && _flow.active) await _save(offerPlan: false);
      return;
    }
    await _offerSupport(saved.note ?? '');
    if (mounted && _flow.active) {
      context.go(AppRouter.moodSuccess, extra: saved);
    }
  }

  @override
  void dispose() {
    _flow.removeListener(_onFlow);
    if (widget.controller == null) _flow.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.cozyColors.recording;
    final stage = _flow.state.step;
    final feelingStage = stage == MoodRecordingStep.feeling;
    final heading = switch (stage) {
      MoodRecordingStep.feeling => 'How are you feeling?',
      MoodRecordingStep.intensity => 'How strong is this feeling?',
      MoodRecordingStep.causes => 'What made you feel this way?',
      MoodRecordingStep.coping => 'How have you expressed these feelings?',
      MoodRecordingStep.review => 'Review your check-in',
    };
    return PopScope<Object?>(
      canPop: !_flow.active,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        // Search lives in its own inset-aware sheet. Keep the check-in behind it
        // stable while the keyboard is open.
        resizeToAvoidBottomInset: false,
        backgroundColor: feelingStage
            ? context.cozyColors.wellness.canvas(
                theme.brightness,
                MediaQuery.highContrastOf(context),
              )
            : theme.scaffoldBackgroundColor,
        body: SecurityBlur(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: t.contentWidth),
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: t.small),
                      child: Row(
                        children: [
                          AppPressable(
                            label: 'Back',
                            onPressed: _flow.saving ? null : _back,
                            child: Container(
                              width: t.touch,
                              height: t.touch,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: theme.colorScheme.surface,
                                border: Border.all(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                              child: const Icon(Icons.arrow_back),
                            ),
                          ),
                          SizedBox(width: t.small),
                          Expanded(
                            child: Semantics(
                              label: 'Check-in, step ${_step + 1} of 5',
                              child: Row(
                                children: [
                                  for (var i = 0; i < 5; i++) ...[
                                    if (i > 0) SizedBox(width: t.tiny),
                                    Expanded(
                                      child: AnimatedContainer(
                                        duration: context
                                            .cozyColors
                                            .wellness
                                            .transition,
                                        height: t.tiny,
                                        decoration: BoxDecoration(
                                          color: i <= _step
                                              ? theme.colorScheme.primary
                                              : theme
                                                    .colorScheme
                                                    .outlineVariant,
                                          borderRadius: BorderRadius.circular(
                                            t.tiny,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          // Large text leaves no room for the count; the bar
                          // beside it still shows and announces the step.
                          if (MediaQuery.textScalerOf(context).scale(1) <= 1.3)
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: t.small,
                              ),
                              child: Text(
                                '${_step + 1} of 5',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          const SafetyHelpAction(),
                          AppPressable(
                            label: 'Close check-in',
                            onPressed: _flow.saving ? null : _close,
                            child: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: StepSlide(
                        step: stage,
                        child: SingleChildScrollView(
                          controller: _scroll,
                          padding: EdgeInsets.fromLTRB(
                            t.page,
                            t.small,
                            feelingStage ? 15 : t.page,
                            t.section,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!_flow.active) ...[
                                const Text(
                                  'Your account changed. Return home to start a new check-in.',
                                ),
                                RecordingAction(
                                  label: 'Back to Home',
                                  onPressed: () => context.go(AppRouter.home),
                                ),
                              ] else ...[
                                if (_flow.resumeDraft != null) ...[
                                  Text(
                                    _flow.supportedDraft
                                        ? 'You have an unsaved check-in. Resume?'
                                        : 'This draft was made by a newer app version. Keep it, or discard it to start again.',
                                  ),
                                  Row(
                                    children: [
                                      if (_flow.supportedDraft)
                                        TextButton(
                                          onPressed: () {
                                            _flow.resume();
                                            _openSelectedGroups();
                                          },
                                          child: const Text('Resume'),
                                        ),
                                      TextButton(
                                        onPressed: () async {
                                          try {
                                            await _flow.discard();
                                          } catch (_) {
                                            if (context.mounted) {
                                              AppSnackbar.show(
                                                context,
                                                AppSnackbar.error(
                                                  "We couldn't discard your draft.",
                                                ),
                                              );
                                            }
                                          }
                                        },
                                        child: const Text('Discard'),
                                      ),
                                    ],
                                  ),
                                ],
                                IgnorePointer(
                                  ignoring:
                                      _flow.loading ||
                                      _flow.saving ||
                                      _flow.resumeDraft != null,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Semantics(
                                        header: true,
                                        child: Text(
                                          heading,
                                          style: theme.textTheme.bodyLarge
                                              ?.copyWith(
                                                fontSize: feelingStage
                                                    ? context
                                                          .cozyColors
                                                          .wellness
                                                          .heading
                                                    : t.headingSize,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      if (stage == MoodRecordingStep.causes ||
                                          stage ==
                                              MoodRecordingStep.coping) ...[
                                        SizedBox(height: t.small),
                                        Text(
                                          'Optional. Choose any that apply.',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                      SizedBox(
                                        height: feelingStage
                                            ? t.small
                                            : t.section,
                                      ),
                                      if (feelingStage) ...[
                                        Text(
                                          'Choose a group, then the feeling that fits.',
                                          style: TextStyle(
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        SizedBox(height: t.large),
                                        ..._feelingCards(),
                                      ],
                                      if (stage ==
                                          MoodRecordingStep.intensity) ...[
                                        _summary(),
                                        SizedBox(height: t.section),
                                        Text(
                                          'Move the slider to match how strongly you feel it.',
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                        SizedBox(height: t.large),
                                        MoodIntensityControl(
                                          value: moodIntensityToDisplay(
                                            _flow.state.intensity,
                                          ),
                                          feeling: _flow.feeling,
                                          mood: _flow.state.mood ?? '',
                                          onChanged: _flow.setIntensity,
                                        ),
                                      ],
                                      if (stage ==
                                          MoodRecordingStep.causes) ...[
                                        ..._causes(),
                                      ],
                                      if (stage ==
                                          MoodRecordingStep.coping) ...[
                                        _summary(),
                                        SizedBox(height: t.large),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    'Coping mechanisms',
                                                    style: theme
                                                        .textTheme
                                                        .titleMedium
                                                        ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                  ),
                                                ),
                                                SizedBox(width: t.small),
                                                AppPressable(
                                                  key: const ValueKey(
                                                    'coping-see-all',
                                                  ),
                                                  label:
                                                      'See all responses (${_allResponses().length})',
                                                  onPressed: _showResponses,
                                                  child: Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                          horizontal: t.small,
                                                        ),
                                                    child: Text(
                                                      'See all (${_allResponses().length})',
                                                      style: TextStyle(
                                                        color: t.controlColor(
                                                          theme
                                                              .colorScheme
                                                              .primary,
                                                          theme
                                                              .colorScheme
                                                              .surface,
                                                          theme
                                                              .colorScheme
                                                              .onSurface,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            SizedBox(height: t.medium),
                                            RecordingChoices(
                                              options: _previewResponses(),
                                              selected: _flow.state.coping,
                                              collection: 'coping',
                                              onToggle: (name) {
                                                final values = Set.of(
                                                  _flow.state.coping,
                                                );
                                                if (!values.add(name)) {
                                                  values.remove(name);
                                                }
                                                _flow.setCoping(values);
                                              },
                                            ),
                                          ],
                                        ),
                                      ],
                                      if (stage == MoodRecordingStep.review)
                                        ..._review(),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_flow.active) _footer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // The strength step names the feeling's group, not the value being chosen.
  Widget _summary() => RecordingSummary(
    mood: _flow.state.mood ?? 'good',
    feeling: _flow.feeling,
    intensity: _flow.state.step == MoodRecordingStep.intensity
        ? null
        : _flow.state.intensity,
    showGroup: _flow.state.step == MoodRecordingStep.intensity,
  );
  Widget _footer() {
    final t = context.cozyColors.recording;
    final stage = _flow.state.step;
    final mood = _flow.state.mood;
    final moodLabel = mood == null || mood.isEmpty
        ? ''
        : '${mood[0].toUpperCase()}${mood.substring(1)}';
    final values = stage == MoodRecordingStep.causes
        ? _flow.state.causes
        : stage == MoodRecordingStep.coping
        ? _flow.state.coping
        : const <String>{};
    final optional =
        stage == MoodRecordingStep.causes || stage == MoodRecordingStep.coping;
    final noun = stage == MoodRecordingStep.causes ? 'cause' : 'response';
    return Padding(
      padding: EdgeInsets.fromLTRB(t.page, t.small, t.page, t.small),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stage == MoodRecordingStep.feeling) ...[
            Text(
              _flow.canContinue
                  ? 'Selected: ${_flow.feeling}'
                  : 'Choose a feeling to continue.',
              key: const ValueKey('feeling-selection-summary'),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_flow.canContinue && moodLabel.isNotEmpty)
              Text(moodLabel, style: Theme.of(context).textTheme.bodySmall),
            SizedBox(height: t.small),
          ],
          if (optional && values.isNotEmpty) ...[
            Text(
              '${values.length} $noun${values.length == 1 ? '' : 's'} selected',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              values.join(', '),
              style: Theme.of(context).textTheme.bodyMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: t.small),
          ],
          RecordingAction(
            key: const ValueKey('recording-continue'),
            label: stage == MoodRecordingStep.review
                ? 'Save entry'
                : 'Continue',
            busy: _flow.saving,
            onPressed: _flow.canContinue
                ? () {
                    if (stage == MoodRecordingStep.review) {
                      unawaited(_save());
                    } else {
                      _flow.next();
                    }
                  }
                : null,
          ),
          if (optional && values.isEmpty && _flow.canContinue)
            AppPressable(
              key: const ValueKey('recording-skip'),
              label: 'Skip for now',
              onPressed: _flow.next,
              child: Center(
                child: Text(
                  'Skip for now',
                  style: TextStyle(
                    color: t.controlColor(
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.surface,
                      Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _causes() {
    final t = context.cozyColors.recording;
    final catalogRows = _rows('triggers');
    final rows = [
      ...catalogRows,
      for (final name in _flow.state.causes)
        if (!catalogRows.any((row) => row['name'] == name))
          {
            'name': name,
            'slug': 'historical-$name',
            'group_name': 'Previously selected',
          },
    ];
    final groups = {
      ..._causeGroups,
      for (final row in rows) row['group_name'] as String? ?? 'Other',
    };
    return [
      for (final (index, group) in groups.indexed)
        Padding(
          padding: EdgeInsets.only(bottom: t.small),
          child: RecordingPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppPressable(
                  key: ValueKey('cause-group-$group'),
                  expanded: _expanded.contains(group),
                  onPressed: () => setState(() {
                    if (!_expanded.add(group)) _expanded.remove(group);
                  }),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(t.small),
                        decoration: BoxDecoration(
                          color: context
                              .cozyColors
                              .recordingCategoryFills[index % 6],
                          borderRadius: BorderRadius.circular(t.controlRadius),
                        ),
                        child: Icon(
                          _icons[index % 6],
                          color: context
                              .cozyColors
                              .recording
                              .categoryInks[index % 6],
                        ),
                      ),
                      SizedBox(width: t.small),
                      Expanded(
                        child: Text(
                          group,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Icon(
                        _expanded.contains(group)
                            ? Icons.expand_less
                            : Icons.expand_more,
                      ),
                    ],
                  ),
                ),
                if (_expanded.contains(group)) ...[
                  SizedBox(height: t.small),
                  RecordingChoices(
                    options: rows
                        .where((row) => (row['group_name'] ?? 'Other') == group)
                        .toList(),
                    selected: _flow.state.causes,
                    collection: 'triggers',
                    category: index % 6,
                    onToggle: _flow.toggleCause,
                  ),
                ],
              ],
            ),
          ),
        ),
    ];
  }

  List<Map<String, dynamic>> _allResponses() {
    final rows = _rows('coping');
    return [
      ...rows,
      for (final name in _flow.state.coping)
        if (!rows.any((row) => row['name'] == name))
          {'name': name, 'slug': 'historical-$name'},
    ];
  }

  List<Map<String, dynamic>> _previewResponses() {
    const names = {
      'Deep breathing',
      'Meditation',
      'Journaling',
      'Talking to a friend',
      'Exercise',
      'Listening to music',
      'Resting',
      'Taking a walk',
    };
    return _allResponses()
        .where(
          (row) =>
              names.contains(row['name']) ||
              _flow.state.coping.contains(row['name']),
        )
        .toList();
  }

  Future<void> _showResponses() async {
    final selected = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      sheetAnimationStyle: shouldReduceMotion(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => FractionallySizedBox(
        heightFactor: .95,
        child: CopingResponseSheet(
          options: _allResponses(),
          selected: _flow.state.coping,
        ),
      ),
    );
    if (mounted && selected != null && _flow.active) _flow.setCoping(selected);
  }

  List<Widget> _review() {
    final t = context.cozyColors.recording;
    return [
      RecordingSummary(
        mood: _flow.state.mood ?? 'good',
        feeling: _flow.feeling,
        intensity: _flow.state.intensity,
        large: true,
      ),
      SizedBox(height: t.large),
      RecordingPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _reviewRow('Feeling', _flow.feeling, MoodRecordingStep.feeling),
            const Divider(),
            _reviewRow(
              'Intensity',
              '${_flow.intensityLabel}, ${moodIntensityToDisplay(_flow.state.intensity)} of 5',
              MoodRecordingStep.intensity,
            ),
            const Divider(),
            _reviewRow(
              'Causes',
              _flow.state.causes.isEmpty
                  ? 'None selected'
                  : _flow.state.causes.join(', '),
              MoodRecordingStep.causes,
            ),
            const Divider(),
            _reviewRow(
              'Coping mechanisms',
              _flow.state.coping.isEmpty
                  ? 'None selected'
                  : _flow.state.coping.join(', '),
              MoodRecordingStep.coping,
            ),
          ],
        ),
      ),
    ];
  }

  Widget _reviewRow(String title, String value, MoodRecordingStep section) {
    final t = context.cozyColors.recording;
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                value,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        AppPressable(
          key: ValueKey('recording-edit-${section.name}'),
          label: 'Edit $title',
          onPressed: () => _flow.edit(section),
          child: Center(
            child: Text(
              'Edit',
              style: TextStyle(
                color: t.controlColor(
                  theme.colorScheme.primary,
                  theme.colorScheme.surface,
                  theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _feelingCards() {
    final t = context.cozyColors.recording;
    final scheme = Theme.of(context).colorScheme;
    final category = _visibleCategory;
    final moods = _rows('moods');
    final mood = moods.where((row) => row['slug'] == category).firstOrNull;
    final choices = mood == null
        ? <Map<String, dynamic>>[]
        : _rows(
            'expressions',
          ).where((row) => row['feeling_id'] == mood['id']).toList();
    final selection = t.controlColor(
      scheme.primary,
      scheme.surface,
      scheme.onSurface,
      minimumContrast: 3,
    );
    return [
      MoodCategoryGrid(
        compact: true,
        selected: category,
        onSelected: (value) => setState(() => _visibleCategory = value),
      ),
      SizedBox(height: t.section),
      if (mood == null)
        const Text('Choose a category to see its feelings.')
      else ...[
        Semantics(
          liveRegion: true,
          header: true,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  mood['name'] as String,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '${choices.length} feelings',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        SizedBox(height: t.medium),
        AnimatedSwitcher(
          duration: motionDuration(
            context,
            context.cozyColors.wellness.transition,
          ),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [
              for (final child in previous)
                IgnorePointer(child: ExcludeSemantics(child: child)),
              if (current != null) current,
            ],
          ),
          child: KeyedSubtree(
            key: ValueKey(category),
            child: LayoutBuilder(
              builder: (context, box) {
                final columns =
                    box.maxWidth >= t.twoColumnWidth &&
                        MediaQuery.textScalerOf(context).scale(t.bodySize) <
                            t.singleColumnTextSize
                    ? 2
                    : 1;
                return Wrap(
                  spacing: t.small,
                  runSpacing: t.small,
                  children: [
                    for (final feeling in choices)
                      SizedBox(
                        width:
                            (box.maxWidth - t.small * (columns - 1)) / columns,
                        child: Builder(
                          builder: (choiceContext) => AppPressable(
                            key: ValueKey(
                              'recording-hit-expressions-${feeling['slug']}',
                            ),
                            selected: _flow.state.expression == feeling['slug'],
                            label: feeling['name'] as String,
                            onPressed: () =>
                                _selectFeeling(mood, feeling, choiceContext),
                            child: Container(
                              key: ValueKey(
                                'recording-expressions-${feeling['slug']}',
                              ),
                              padding: EdgeInsets.all(t.medium),
                              decoration: BoxDecoration(
                                color: scheme.surface,
                                borderRadius: BorderRadius.circular(
                                  t.controlRadius,
                                ),
                                border: Border.all(
                                  color:
                                      _flow.state.expression == feeling['slug']
                                      ? selection
                                      : scheme.outline,
                                  width: t.selectedBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      feeling['name'] as String,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: scheme.onSurface,
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                  ),
                                  ...[
                                    SizedBox(width: t.small),
                                    Opacity(
                                      opacity:
                                          _flow.state.expression ==
                                              feeling['slug']
                                          ? 1
                                          : 0,
                                      child: Icon(
                                        Icons.check_circle,
                                        size: t.iconSize,
                                        color: selection,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    ];
  }
}

/// Whether [entry] is the only check-in on its day, so the streak just moved.
bool isFirstCheckInOfDay(MoodEntry entry, Iterable<MoodEntry> entries) {
  final day = DateUtils.dateOnly(entry.createdAt.toLocal());
  return !entries.any(
    (other) =>
        other.id != entry.id &&
        DateUtils.dateOnly(other.createdAt.toLocal()) == day,
  );
}

class MoodCheckInSuccessScreen extends StatelessWidget {
  const MoodCheckInSuccessScreen({super.key, this.entry, this.showStreak});
  final MoodEntry? entry;

  /// Replaced in tests. By default the streak screen opens over this one.
  final Future<void> Function(BuildContext context)? showStreak;

  Future<void> _celebrateStreak(BuildContext context, MoodEntry saved) async {
    if (!isFirstCheckInOfDay(saved, MoodRepository().currentEntries())) return;
    if (showStreak != null) return showStreak!(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const StreakDetailScreen(streak: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cozyColors.recording;
    final saved = entry;
    return Scaffold(
      body: SecurityBlur(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: t.contentWidth),
              child: AppScrollBody(
                child: Padding(
                  padding: EdgeInsets.all(t.page),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (saved != null &&
                          MoodArtwork.assetFor(saved.mood) != null)
                        MoodArtwork(mood: saved.mood, size: t.touch * 1.75)
                      else
                        const StateArt.done(),
                      SizedBox(height: t.section),
                      Text(
                        'Entry saved',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      SizedBox(height: t.medium),
                      Text(
                        'Thanks for checking in with yourself.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      SizedBox(height: t.section),
                      if (saved != null) ...[
                        RecordingPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _savedMood(context, saved),
                              _savedRow(context, 'Causes', saved.triggers),
                              _savedRow(
                                context,
                                'Responses',
                                saved.copingStrategies,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: t.section),
                      ],
                      RecordingAction(
                        label: 'Back to Home',
                        onPressed: () async {
                          // The first check-in of the day moves the streak.
                          if (saved != null) {
                            await _celebrateStreak(context, saved);
                          }
                          if (!context.mounted) return;
                          final showReminder =
                              saved != null &&
                              await NextOfKinRepository().needsSetup(
                                afterMood: true,
                              );
                          if (!context.mounted) return;
                          context.go(
                            showReminder
                                ? '${AppRouter.nextOfKinSetup}?afterMood=true'
                                : AppRouter.home,
                          );
                        },
                      ),
                      SizedBox(height: t.medium),
                      RecordingAction(
                        label: 'Log another',
                        outlined: true,
                        onPressed: () => context.go(AppRouter.moodFeeling),
                      ),
                      SizedBox(height: t.small),
                      AppPressable(
                        label: 'See past entries',
                        onPressed: () => context.push(AppRouter.moodHistory),
                        child: Center(
                          child: Text(
                            'See past entries',
                            style: TextStyle(
                              color: t.controlColor(
                                Theme.of(context).colorScheme.primary,
                                Theme.of(context).colorScheme.surface,
                                Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _savedMood(BuildContext context, MoodEntry saved) {
    final t = context.cozyColors.recording;
    final text = Theme.of(context).textTheme;
    final group = saved.mood.isEmpty
        ? ''
        : '${saved.mood[0].toUpperCase()}${saved.mood.substring(1)}';
    final level = moodIntensityToDisplay(saved.intensity);
    return Row(
      children: [
        if (MoodArtwork.assetFor(saved.mood) != null) ...[
          MoodArtwork(mood: saved.mood, size: t.faceSize),
          SizedBox(width: t.medium),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                saved.displayFeeling,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                [
                  if (group != saved.displayFeeling) group,
                  '${MoodIntensityLabels.values[level - 1]}, $level of 5',
                ].join(', '),
                style: text.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _savedRow(BuildContext context, String title, List<String>? values) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(top: context.cozyColors.recording.medium),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.bodyMedium),
          SizedBox(width: context.cozyColors.recording.medium),
          Expanded(
            child: Text(
              (values ?? []).isEmpty ? 'None selected' : values!.join(', '),
              textAlign: TextAlign.end,
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class MoodHistoryScreen extends StatelessWidget {
  const MoodHistoryScreen({super.key, this.selectedDay});
  final DateTime? selectedDay;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<MoodEntry>>(
          stream: MoodRepository().watchMoodEntries(),
          initialData: LocalDbService().getAllMoodEntries(),
          builder: (context, snapshot) {
            final entries = (snapshot.data ?? const <MoodEntry>[]).where((
              entry,
            ) {
              if (selectedDay == null) return true;
              final day = entry.createdAt.toLocal();
              return day.year == selectedDay!.year &&
                  day.month == selectedDay!.month &&
                  day.day == selectedDay!.day;
            }).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(pageGutter, 8, pageGutter, 24),
              children: [
                Row(
                  children: [
                    BackButton(
                      onPressed: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          context.go(AppRouter.home);
                        }
                      },
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Mood history',
                        style: AppTextStyles.heading2.copyWith(
                          fontSize: 26,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData)
                  const SizedBox(height: 320, child: ListSkeleton())
                else if (entries.isEmpty)
                  EmptyState(
                    onOfflineRetry: () => MoodRepository().fetchMoodEntries(),
                    title: 'Your moods will appear here',
                    primaryCtaLabel: 'Log a mood',
                    onPrimaryCta: () => context.push(AppRouter.moodFeeling),
                  )
                else ...[
                  Text(
                    '${entries.length} ${entries.length == 1 ? 'entry' : 'entries'}',
                    style: AppTextStyles.body2.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final group in _grouped(entries).entries) ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        group.key,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    WellnessPanel(
                      child: Column(
                        children: [
                          for (final (index, entry) in group.value.indexed) ...[
                            if (index > 0) const Divider(height: 1),
                            _MoodHistoryCard(entry: entry),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

Map<String, List<MoodEntry>> _grouped(List<MoodEntry> entries) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day - 6);
  final groups = <String, List<MoodEntry>>{};
  for (final entry in [
    ...entries,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt))) {
    final week = !entry.createdAt.toLocal().isBefore(start);
    (groups[week ? 'This week' : 'Earlier'] ??= []).add(entry);
  }
  return groups;
}

class _MoodHistoryCard extends StatelessWidget {
  const _MoodHistoryCard({required this.entry});

  final MoodEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final score = moodIntensityToDisplay(entry.intensity);
    return Semantics(
      button: true,
      label: '${entry.displayFeeling}, intensity $score of 5',
      child: ListTile(
        dense: true,
        visualDensity: const VisualDensity(vertical: -2),
        contentPadding: EdgeInsets.zero,
        title: Text(entry.displayFeeling, style: theme.textTheme.titleSmall),
        subtitle: Text(_formatMoodDate(entry.createdAt)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$score/5', style: theme.textTheme.labelLarge),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: () => context.push(AppRouter.moodDetail, extra: entry),
      ),
    );
  }
}

class MoodDetailViewScreen extends StatelessWidget {
  const MoodDetailViewScreen({super.key, this.entry});

  final MoodEntry? entry;

  static const _tints = {
    'angry': Color(0xFFFF7A45),
    'sad': Color(0xFF3FC5D6),
    'good': Color(0xFFF5C451),
    'upset': Color(0xFF5B6CFF),
    'spectacular': Color(0xFFFF6F91),
    'happy': Color(0xFF8FB4FF),
  };

  @override
  Widget build(BuildContext context) {
    final page = SecurityBlur(child: _buildProtected(context));
    // Beside an upright fold or hinge the check-in stays on the first side.
    final fold = CozyDuoLayout.separatingFold(context);
    if (fold == null || fold.width > fold.height) return page;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: EdgeInsets.only(
          right: MediaQuery.sizeOf(context).width - fold.left,
        ),
        child: page,
      ),
    );
  }

  Widget _buildProtected(BuildContext context) {
    final moodEntry = entry;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(pageGutter, 12, pageGutter, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  BackButton(onPressed: () => Navigator.of(context).pop()),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Your check-in',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: 22,
                      ),
                    ),
                  ),
                  if (moodEntry != null)
                    TextButton(
                      onPressed: () =>
                          context.push(AppRouter.moodFeeling, extra: moodEntry),
                      child: const Text('Edit'),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (moodEntry == null)
                const WellnessPanel(child: Text('Mood entry not found.'))
              else
                ..._details(context, moodEntry),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _details(BuildContext context, MoodEntry entry) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final category = entry.mood.trim().toLowerCase();
    final tint = _tints[category] ?? colors.primary;
    final level = moodIntensityToDisplay(entry.intensity);
    final categoryName = category.isEmpty
        ? ''
        : '${category[0].toUpperCase()}${category.substring(1)}';
    final facts = _facts(entry);
    final triggers = [
      ...?entry.triggers,
      if ((entry.customTrigger ?? '').isNotEmpty) entry.customTrigger!,
    ];
    return [
      Container(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            tint.withValues(alpha: dark ? .16 : .12),
            colors.surface,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: tint.withValues(alpha: .35)),
        ),
        child: Column(
          children: [
            MoodArtwork(mood: entry.mood, size: 104),
            const SizedBox(height: 8),
            Text(
              entry.displayFeeling,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              [
                if (categoryName != entry.displayFeeling) categoryName,
                _formatMoodDate(entry.createdAt),
              ].where((part) => part.isNotEmpty).join(' · '),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Intensity', style: theme.textTheme.bodySmall),
                Text('$level of 5', style: theme.textTheme.labelLarge),
              ],
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < 5; i++)
                    Expanded(
                      child: Container(
                        height: 10,
                        margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
                        decoration: BoxDecoration(
                          color: i < level ? tint : colors.outlineVariant,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      if (triggers.isNotEmpty) ...[
        const SizedBox(height: 12),
        _Tags('What set it off', triggers, tint),
      ],
      if ((entry.copingStrategies ?? []).isNotEmpty) ...[
        const SizedBox(height: 12),
        _Tags('What you tried', entry.copingStrategies!, colors.primary),
      ],
      if (facts.isNotEmpty) ...[
        const SizedBox(height: 12),
        WellnessPanel(
          child: Column(
            children: [
              for (final (index, row) in facts.indexed) ...[
                if (index > 0) const Divider(height: 1),
                _DetailRow(row.$1, row.$2),
              ],
            ],
          ),
        ),
      ],
      if ((entry.note ?? '').isNotEmpty) ...[
        const SizedBox(height: 12),
        WellnessPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Note', style: theme.textTheme.labelMedium),
              const SizedBox(height: 4),
              Text(entry.note!),
            ],
          ),
        ),
      ],
      const SizedBox(height: 24),
      WellnessAction(
        label: 'Breathe for a minute',
        filled: true,
        onPressed: () => context.push(AppRouter.breathing),
      ),
      const SizedBox(height: 12),
      WellnessAction(
        label: 'Write about it',
        outlined: true,
        onPressed: () => context.push(AppRouter.journalCompose),
      ),
    ];
  }

  List<(String, String)> _facts(MoodEntry entry) => [
    if ((entry.bodySensations ?? []).isNotEmpty)
      ('Body', entry.bodySensations!.join(', ')),
    if ((entry.sleepQuality ?? 0) > 0) ('Sleep', '${entry.sleepQuality}/5'),
    if ((entry.energyLevel ?? 0) > 0) ('Energy', '${entry.energyLevel}/10'),
  ];
}

class _Tags extends StatelessWidget {
  const _Tags(this.title, this.values, this.tint);

  final String title;
  final List<String> values;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WellnessPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final value in values)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: tint.withValues(alpha: .35)),
                  ),
                  child: Text(value, style: theme.textTheme.bodyMedium),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String _formatMoodDate(DateTime date) {
  final local = date.toLocal();
  final now = DateTime.now();
  final sameDay =
      local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  final dayLabel = sameDay
      ? 'Today'
      : local.isAfter(DateTime(now.year, now.month, now.day - 6))
      ? DateFormat('EEEE').format(local)
      : DateFormat('d MMMM y').format(local);
  final older = !local.isAfter(DateTime(now.year, now.month, now.day - 6));
  return older && !sameDay ? dayLabel : '$dayLabel, $hour:$minute $period';
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.labelLarge,
            ),
          ),
        ],
      ),
    );
  }
}
