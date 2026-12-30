import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/user_preferences.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/services/personalization_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../onboarding/presentation/screens/steps/focus_areas_step.dart';
import '../../../onboarding/presentation/screens/steps/challenges_step.dart';
import '../widgets/reminder_step.dart';
import '../widgets/setup_progress.dart';
import '../../../settings/data/native_billing_service.dart';
import '../../../settings/presentation/widgets/plan_chooser.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/data/demo_mode.dart';

class PersonalizationScreen extends StatefulWidget {
  const PersonalizationScreen({super.key});

  @override
  State<PersonalizationScreen> createState() => _PersonalizationScreenState();
}

class _PersonalizationScreenState extends State<PersonalizationScreen> {
  final _focus = <String>{};
  final _challenges = <String>{};
  final _local = LocalDbService();
  late final _owner = _local.activeUserId;
  final _generation = TokenStorage.generation;
  bool _reminderStep = false;
  bool _planStep = false;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  bool _saving = false;
  bool _saveFailed = false;

  bool get _current =>
      mounted &&
      _owner == _local.activeUserId &&
      _generation == TokenStorage.generation;

  void _toggle(Set<String> selection, String value) {
    if (_saving) return;
    setState(() {
      if (!selection.add(value)) selection.remove(value);
    });
  }

  /// A reminder needs a signed-in account with a profile to save it on.
  bool get _offersReminder =>
      PushNotificationService.canOfferForOwner(_owner) &&
      !DemoMode.instance.enabled &&
      _local.getUserProfile() != null &&
      _local.getUserProfile()?.pushConsent != true;

  /// Plans appear only when the store can really sell one on this phone.
  void _afterReminder() {
    if (!mounted) return;
    if (_current &&
        !DemoMode.instance.enabled &&
        (planPreview ||
            PlanOffer.fromStore(
              NativeBillingService.instance,
            ).options.isNotEmpty)) {
      setState(() {
        _reminderStep = false;
        _planStep = true;
      });
    } else {
      context.go(AppRouter.home);
    }
  }

  /// Fetched early so the prices are ready by the time the step is reached.
  Future<void> _loadPlans() async {
    if (!PushNotificationService.canOfferForOwner(_owner) ||
        DemoMode.instance.enabled) {
      return;
    }
    try {
      await NativeBillingService.instance.load();
    } catch (_) {
      // No prices means no plans step; Settings still offers them later.
    }
  }

  Future<void> _finish({required bool skip}) async {
    if (_saving || !_current) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      final existing = await _local.getUserPreferences();
      if (!mounted || !_current) return;
      final settings = await _local.settingsBox();
      if (!mounted || !_current) return;
      await settings.put(PersonalizationService.pendingKey, true);
      if (!mounted || !_current) return;
      final keepRestored =
          existing != null && (skip || (_focus.isEmpty && _challenges.isEmpty));
      await _local.saveUserPreferences(
        keepRestored
            ? existing
            : UserPreferences(
                focusAreas: skip ? [] : _focus.toList(),
                currentChallenges: skip ? [] : _challenges.toList(),
                checkInFrequency:
                    existing?.checkInFrequency ?? 'A few times a week',
                attribution: existing?.attribution,
                completedAt: DateTime.now().toUtc(),
                skipped: skip || (_focus.isEmpty && _challenges.isEmpty),
              ),
      );
      if (!mounted || !_current) return;
      await PersonalizationService().markComplete();
      if (!mounted || !_current) return;
      // The guest queue stays local; authenticated choices sync normally.
      if (_owner != null && !_owner.startsWith('guest_')) {
        _local.processSyncQueue();
      }
      if (_offersReminder) {
        setState(() => _reminderStep = true);
      } else {
        _afterReminder();
      }
    } catch (_) {
      if (!mounted || !_current) return;
      setState(() {
        _saving = false;
        _saveFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    final theme = Theme.of(context);
    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_saveFailed) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              "We couldn't save your choices. Please try again.",
              style: w.entryBody(context),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(height: w.small),
        ],
        const SizedBox(height: 12),
        AppButton(
          key: const ValueKey('preferences-continue'),
          text: 'Continue',
          isLoading: _saving,
          onPressed: _saving ? null : () => _finish(skip: false),
        ),
        SizedBox(height: w.tight),
        SetupSkipButton(
          key: const ValueKey('preferences-skip'),
          text: _focus.isEmpty && _challenges.isEmpty
              ? 'Skip preferences'
              : 'Skip without saving',

          onPressed: _saving ? null : () => _finish(skip: true),
        ),
      ],
    );
    final content = [
      const SetupProgress(step: 1),
      SizedBox(height: w.gap),
      Text(
        'Make Cozy yours',
        style: theme.textTheme.headlineMedium?.copyWith(
          fontSize: 26,
          height: 1.25,
        ),
      ),
      SizedBox(height: w.small),
      Text(
        'Pick focus areas and current challenges to guide your Home suggestions. Both are optional.',
        style: w.entryBody(context),
      ),
      SizedBox(height: w.gap),
      FocusAreasStep(
        selected: _focus,
        onToggle: (value) => _toggle(_focus, value),
      ),
      SizedBox(height: w.gap),
      ChallengesStep(
        selected: _challenges,
        onToggle: (value) => _toggle(_challenges, value),
      ),
      SizedBox(height: w.contentGap),
    ];
    return Scaffold(
      backgroundColor: w.canvas(
        theme.brightness,
        MediaQuery.highContrastOf(context),
      ),
      body: SafeArea(
        child: _planStep
            ? Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: w.onboardingContentWidth,
                  ),
                  child: PlanStep(onDone: () => context.go(AppRouter.home)),
                ),
              )
            : _reminderStep
            ? Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: w.onboardingContentWidth,
                  ),
                  child: ReminderStep(onDone: _afterReminder),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: w.onboardingContentWidth,
                  ),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final scrollActions =
                          box.maxHeight < w.touch * 8 ||
                          MediaQuery.textScalerOf(context).scale(w.label) >
                              w.label + w.small;
                      final list = SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          w.page,
                          w.tight,
                          w.page,
                          w.small,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [...content, if (scrollActions) actions],
                        ),
                      );
                      if (scrollActions) return list;
                      return Column(
                        children: [
                          Expanded(child: list),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: w.page,
                              vertical: w.small,
                            ),
                            child: actions,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
      ),
    );
  }
}
