import 'dart:async';
import 'package:flutter/material.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/wellness_panel.dart';

class FeatureTourTargets {
  final hero = GlobalKey();
  final journal = GlobalKey();
  final provider = GlobalKey();
  final crisis = GlobalKey();
}

/// Offers a tour once the loaded Home and its navigation targets are laid out.
class FeatureTour extends StatefulWidget {
  const FeatureTour({super.key, required this.builder, this.targets});
  final Widget Function(Widget? offer) builder;
  final FeatureTourTargets? targets;
  @override
  State<FeatureTour> createState() => _FeatureTourState();
}

class _FeatureTourState extends State<FeatureTour> {
  TutorialCoachMark? _tour;
  bool _closing = false;
  bool _offerVisible = false;
  bool _starting = false;
  String? _offerOwner;

  @override
  void initState() {
    super.initState();
    if (widget.targets != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _offer());
    }
  }

  Future<void> _offer() async {
    try {
      final local = LocalDbService();
      final owner = local.activeUserId;
      if (owner?.startsWith('guest_') == true) return;
      final settings = await local.settingsBox();
      if (!mounted ||
          owner != local.activeUserId ||
          settings.get('new_account_tour_pending') != true ||
          settings.get('has_seen_tour', defaultValue: false) == true) {
        return;
      }
      setState(() {
        _offerOwner = owner;
        _offerVisible = true;
      });
    } catch (_) {
      // The tour should never prevent access to Home.
    }
  }

  Future<void> _complete() async {
    if (_closing || _offerOwner != LocalDbService().activeUserId) return;
    _closing = true;
    if (mounted) setState(() => _offerVisible = false);
    try {
      final settings = await LocalDbService().settingsBox();
      if (_offerOwner != LocalDbService().activeUserId) return;
      await settings.putAll({
        'has_seen_tour': true,
        'new_account_tour_pending': false,
      });
    } catch (_) {
      _closing = false;
      if (mounted && _offerOwner == LocalDbService().activeUserId) {
        setState(() => _offerVisible = true);
      }
    }
  }

  Future<void> _openTour() async {
    if (_starting ||
        _closing ||
        _tour != null ||
        _offerOwner != LocalDbService().activeUserId) {
      return;
    }
    final targets = widget.targets;
    final hero = targets?.hero.currentContext;
    if (targets == null ||
        hero == null ||
        targets.journal.currentContext == null ||
        targets.crisis.currentContext == null) {
      return;
    }
    _starting = true;
    await Scrollable.ensureVisible(hero, alignment: .12);
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _starting = false;
      if (mounted &&
          hero.mounted &&
          !_closing &&
          _offerOwner == LocalDbService().activeUserId &&
          targets.journal.currentContext != null &&
          targets.crisis.currentContext != null) {
        _start();
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _start() {
    final targets = widget.targets!;
    final reduceMotion =
        MediaQuery.of(context).disableAnimations ||
        MediaQuery.of(context).accessibleNavigation;
    final heroBox =
        targets.hero.currentContext!.findRenderObject() as RenderBox;
    final heroBottom =
        heroBox.localToGlobal(Offset.zero).dy + heroBox.size.height;
    final compactHero = MediaQuery.sizeOf(context).height - heroBottom < 360;
    final steps = [
      (
        targets.hero,
        "Log how you're feeling",
        'Your check-in starts here.',
        ContentAlign.bottom,
      ),
      (
        targets.journal,
        'Keep a private journal',
        'Tap Journal to make room for your thoughts.',
        ContentAlign.top,
      ),
      if (targets.provider.currentContext != null)
        (
          targets.provider,
          'Talk to your provider',
          'Message your provider and share selected history in the Provider tab.',
          ContentAlign.top,
        ),
      (
        targets.crisis,
        'Get help when you need it',
        'The heart button helps you contact your next of kin.',
        ContentAlign.top,
      ),
      (
        targets.crisis,
        "You're all set",
        'Explore at your own pace.',
        ContentAlign.top,
      ),
    ];
    _tour = TutorialCoachMark(
      targets: [
        for (var i = 0; i < steps.length; i++)
          TargetFocus(
            identify: 'feature-$i',
            // The last step points at nothing.
            keyTarget: i == steps.length - 1 ? null : steps[i].$1,
            targetPosition: i == steps.length - 1
                ? TargetPosition(Size.zero, const Offset(-100, -100))
                : null,
            shape: ShapeLightFocus.RRect,
            radius: 16,
            enableOverlayTab: false,
            enableTargetTab: false,
            contents: [
              TargetContent(
                align: i == 0 && !compactHero
                    ? ContentAlign.bottom
                    : ContentAlign.custom,
                customPosition: CustomTargetContentPosition(
                  top: i == 0 ? null : 24,
                  bottom: i == 0 ? 24 : null,
                  left: 12,
                  right: 12,
                ),
                builder: (context, controller) => TweenAnimationBuilder<double>(
                  key: ValueKey(i),
                  tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) => Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, (1 - value) * 8),
                      child: child,
                    ),
                  ),
                  child: Card(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * .65,
                      ),
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Tour ${i + 1} of ${steps.length}'),
                              const SizedBox(height: 12),
                              Semantics(
                                liveRegion: true,
                                header: true,
                                child: Text(
                                  steps[i].$2,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(steps[i].$3),
                              const SizedBox(height: 24),
                              FilledButton(
                                onPressed: controller.next,
                                child: Text(
                                  i == steps.length - 1 ? 'Done' : 'Next',
                                ),
                              ),
                              if (i < steps.length - 1)
                                TextButton(
                                  onPressed: controller.skip,
                                  child: const Text('Skip tour'),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
      colorShadow: Theme.of(context).colorScheme.scrim,
      opacityShadow: .65,
      hideSkip: true,
      pulseEnable: false,
      // The package hardcodes its own easing. Animate our cards with easeOutCubic
      // instead, and keep focus changes instantaneous (also safe for reduced motion).
      focusAnimationDuration: Duration.zero,
      unFocusAnimationDuration: Duration.zero,
      backgroundSemanticLabel: 'Feature tour',
      onSkip: () {
        unawaited(_complete());
        return true;
      },
      onFinish: () => unawaited(_complete()),
    )..show(context: context, rootOverlay: true);
  }

  @override
  void dispose() {
    _tour?.removeOverlayEntry();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    return widget.builder(
      !_offerVisible || _offerOwner != LocalDbService().activeUserId
          ? null
          : WellnessPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'A quick introduction',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SizedBox(height: w.small),
                  const Text(
                    'Take a short tour of the check-in and support tools.',
                  ),
                  SizedBox(height: w.small),
                  AppButton(
                    text: 'Show me',
                    role: AppButtonRole.secondary,
                    onPressed: _openTour,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    text: 'Skip',
                    role: AppButtonRole.tertiary,
                    onPressed: _complete,
                  ),
                ],
              ),
            ),
    );
  }
}
