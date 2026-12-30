import 'purchase_problem.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../data/native_billing_service.dart';
import '../screens/student_verification_screen.dart';
import 'plan_chooser.dart';

/// What a locked feature offers, in the words shown on its upgrade screen.
class FeaturePitch {
  const FeaturePitch({
    required this.title,
    required this.headline,
    required this.benefits,
    this.icon = Icons.lock_outline,
    this.sheet = false,
    this.standard = false,
  });
  final String title, headline;
  final List<String> benefits;
  final IconData icon;

  /// Opens over the page the person is already on.
  final bool sheet;

  /// Whether the Standard plan also unlocks it.
  final bool standard;

  static FeaturePitch of(String feature) => switch (feature) {
    'provider_chat' || 'provider_connect' => const FeaturePitch(
      title: 'Provider',
      headline: 'Talk to your provider in Cozy',
      icon: Icons.medical_services_outlined,
      benefits: [
        'Connect with a provider and chat',
        'Share journals only when you choose',
        'Old messages stay readable',
      ],
    ),
    'trends_dashboard' => const FeaturePitch(
      title: 'Insights',
      headline: 'See what affects how you feel',
      icon: Icons.bar_chart_rounded,
      benefits: [
        'Mood trends and common causes',
        'Sleep and activity patterns',
        'Monthly report',
      ],
    ),
    'assessments' => const FeaturePitch(
      title: 'Assessments',
      headline: 'Check in on your wellbeing',
      icon: Icons.format_list_bulleted_rounded,
      benefits: [
        'Guided self-checks',
        'Keep your results over time',
        'Share a result when you choose',
      ],
    ),
    'challenges' => const FeaturePitch(
      title: 'Challenges',
      headline: 'Build small habits, day by day',
      icon: Icons.flag_outlined,
      benefits: ['Join guided challenges', 'Track each day you finish'],
    ),
    'voice' => const FeaturePitch(
      title: 'Record with your voice',
      headline: 'Voice is part of Premium and Student.',
      sheet: true,
      benefits: ['Voice journals', 'Voice messages to your provider'],
    ),
    'journal_share' => const FeaturePitch(
      title: 'Share with your provider',
      headline: 'Sharing is part of Premium and Student.',
      sheet: true,
      benefits: [
        'You choose each entry',
        'Your provider sees only what you share',
      ],
    ),
    'community_participate' => const FeaturePitch(
      title: 'Join the conversation',
      headline: 'You can still read every post.',
      sheet: true,
      benefits: ['Create posts and comments', 'Join groups'],
    ),
    _ => const FeaturePitch(
      title: 'Choose a plan',
      headline: 'You need an active plan for this.',
      sheet: true,
      standard: true,
      benefits: ['Your saved records stay readable'],
    ),
  };
}

class PaywallBenefits extends StatelessWidget {
  const PaywallBenefits(this.items, {super.key});
  final List<String> items;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final item in items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(
                Icons.check_rounded,
                size: 20,
                color: wellnessAccentInk(context),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(item)),
            ],
          ),
        ),
    ],
  );
}

/// The upgrade screen for one feature. Prices come from the store. Where the
/// store cannot sell, it says so and never shows a button that does nothing.
class FeaturePaywall extends StatefulWidget {
  const FeaturePaywall({
    super.key,
    required this.feature,
    required this.onUnlocked,
    this.onClose,
    this.offer,
  });
  final String feature;

  /// Called after a verified purchase, or when the person asks to check again.
  final VoidCallback onUnlocked;
  final VoidCallback? onClose;

  /// Replaces the store in previews and tests.
  final PlanOffer? offer;

  @override
  State<FeaturePaywall> createState() => _FeaturePaywallState();
}

class _FeaturePaywallState extends State<FeaturePaywall> {
  final _billing = NativeBillingService.instance;
  late int _verified = _billing.verificationRevision;

  @override
  void initState() {
    super.initState();
    _billing.addListener(_changed);
    if (widget.offer == null) unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await _billing.load();
    } catch (_) {
      // The unavailable state below offers another try.
    }
  }

  void _changed() {
    if (!mounted || _billing.verificationRevision <= _verified) return;
    _verified = _billing.verificationRevision;
    widget.onUnlocked();
  }

  @override
  void dispose() {
    _billing.removeListener(_changed);
    super.dispose();
  }

  Future<void> _verifyStudent() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const StudentVerificationScreen(),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final pitch = FeaturePitch.of(widget.feature);
    final theme = Theme.of(context), w = context.cozyColors.wellness;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final intro = pitch.sheet
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(pitch.headline, style: muted),
              const SizedBox(height: 6),
              PaywallBenefits(pitch.benefits),
            ],
          )
        : WellnessPanel(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: w.accentPanel(theme.colorScheme),
                  child: Icon(
                    pitch.icon,
                    size: 28,
                    color: wellnessAccentInk(context),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  pitch.headline,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                PaywallBenefits(pitch.benefits),
              ],
            ),
          );
    return PurchaseProblemListener(
      child: ListenableBuilder(
        listenable: _billing,
        builder: (context, _) {
          final offer = widget.offer ?? PlanOffer.fromStore(_billing);
          return PlanChooser(
            title: pitch.sheet ? null : pitch.title,
            onClose: pitch.sheet ? null : widget.onClose,
            intro: intro,
            embedded: pitch.sheet,
            tiers: pitch.standard ? null : const ['premium', 'student'],
            offer: offer,
            unavailable: offer.options.isEmpty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!pitch.standard)
                        Text(
                          'Included with Premium and verified Student',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                      const SizedBox(height: 8),
                      Text(
                        _billing.loading
                            ? 'Loading store prices…'
                            : 'Plans cannot be bought in the app right now.',
                        textAlign: TextAlign.center,
                        style: muted,
                      ),
                      const SizedBox(height: 16),
                      AppButton(
                        key: const ValueKey('plan-gate-retry'),
                        text: 'Try again',
                        onPressed: () {
                          unawaited(_load());
                          widget.onUnlocked();
                        },
                      ),
                      const SizedBox(height: 8),
                      AppButton(
                        key: const ValueKey('plan-gate-plans'),
                        text: 'View plans',
                        role: AppButtonRole.tertiary,
                        onPressed: () => context.push('/subscription'),
                      ),
                    ],
                  )
                : null,
            onPurchase: (option) =>
                unawaited(_billing.purchase(option.product)),
            onRestore: () => unawaited(_billing.restore()),
            onVerifyStudent: () => unawaited(_verifyStudent()),
            onOpen: context.push,
            onDone: null,
          );
        },
      ),
    );
  }
}

/// Shows the upgrade screen for [feature]. True once a plan has unlocked it.
Future<bool> showFeaturePaywall(BuildContext context, String feature) async {
  final pitch = FeaturePitch.of(feature);
  if (pitch.sheet) {
    return await showWellnessSheet<bool>(
          context: context,
          builder: (sheet) => WellnessSheet(
            title: pitch.title,
            children: [
              FeaturePaywall(
                feature: feature,
                onUnlocked: () => Navigator.of(sheet).pop(true),
              ),
            ],
          ),
        ) ??
        false;
  }
  return await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (page) => Scaffold(
            body: SafeArea(
              child: FeaturePaywall(
                feature: feature,
                onClose: () => Navigator.of(page).pop(false),
                onUnlocked: () => Navigator.of(page).pop(true),
              ),
            ),
          ),
        ),
      ) ??
      false;
}
