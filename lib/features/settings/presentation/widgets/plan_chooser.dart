import 'purchase_problem.dart';
import 'dart:async';

import 'package:cozy_health/core/widgets/safety_help_action.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../data/native_billing_service.dart';
import '../../data/store_package_option.dart';
import '../screens/student_verification_screen.dart';
import 'package_purchase_options.dart';
import '../../../../core/widgets/wellness_panel.dart';

/// Test builds can show the plans step before the store can sell. Buying
/// stays off because there is nothing to buy.
const planPreview = bool.fromEnvironment('PLAN_PREVIEW');

/// What the store is offering right now, for the plans step after sign-up.
class PlanOffer {
  const PlanOffer({
    required this.options,
    this.studentEligible = false,
    this.busy = false,
    this.message,
  });
  final List<StorePackageOption> options;
  final bool studentEligible, busy;
  final String? message;

  /// Empty unless store purchases can really be started on this phone.
  static PlanOffer fromStore(NativeBillingService billing) => PlanOffer(
    options: billing.enabled
        ? StorePackageOption.fromProducts(billing.products, billing.catalog)
        : const [],
    studentEligible: billing.studentEligible,
    busy: billing.busy,
    message:
        billing.message ??
        (planPreview && !billing.enabled
            ? 'Preview only. Buying is switched off.'
            : null),
  );
}

/// The plans step: compare, pick a period and a plan, then buy or move on.
class PlanStep extends StatefulWidget {
  const PlanStep({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<PlanStep> createState() => _PlanStepState();
}

class _PlanStepState extends State<PlanStep> {
  final _billing = NativeBillingService.instance;
  late final int _verified;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _verified = _billing.verificationRevision;
    _billing.addListener(_changed);
  }

  void _changed() {
    if (!mounted || _done) return;
    if (_billing.verificationRevision > _verified) {
      _done = true;
      widget.onDone();
    }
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
    if (!mounted) return;
    try {
      await _billing.load();
    } catch (_) {
      // The current prices stay on screen if the refresh fails.
    }
  }

  @override
  Widget build(BuildContext context) => PurchaseProblemListener(
    child: ListenableBuilder(
      listenable: _billing,
      builder: (context, _) => PlanChooser(
        offer: PlanOffer.fromStore(_billing),
        onPurchase: (option) => unawaited(_billing.purchase(option.product)),
        onRestore: () => unawaited(_billing.restore()),
        onVerifyStudent: () => unawaited(_verifyStudent()),
        onOpen: context.push,
        onDone: widget.onDone,
      ),
    ),
  );
}

/// Layout only, so it can be drawn and tested without a store.
class PlanChooser extends StatefulWidget {
  const PlanChooser({
    super.key,
    required this.offer,
    required this.onPurchase,
    required this.onRestore,
    required this.onVerifyStudent,
    required this.onOpen,
    required this.onDone,
    this.title = 'Choose your plan',
    this.intro,
    this.tiers,
    this.unavailable,
    this.embedded = false,
    this.header,
    this.onClose,
    this.action,
    this.footer,
    this.currentTier,
    this.rowKey,
  });

  /// Null when the surrounding sheet already has a title.
  final String? title;

  /// Replaces the comparison table with one feature's own benefits.
  final Widget? intro;

  /// Limits the choices to plans that unlock the feature.
  final List<String>? tiers;

  /// Replaces the choices when the store has nothing to sell.
  final Widget? unavailable;

  /// Lets a sheet do the scrolling and padding.
  final bool embedded;

  /// Settings shows the current plan above the choices.
  final Widget? header;
  final VoidCallback? onClose;

  /// Replaces the sign-up button with the buyer's own purchase rules.
  final Widget Function(String tier, BillingInterval interval)? action;

  /// Replaces the renewal note, store links and "Not now".
  final Widget? footer;
  final String? currentTier;
  final Key Function(String tier)? rowKey;
  final PlanOffer offer;
  final ValueChanged<StorePackageOption> onPurchase;
  final VoidCallback onRestore, onVerifyStudent;

  /// Null hides "Not now", for screens that close another way.
  final VoidCallback? onDone;
  final ValueChanged<String> onOpen;

  @override
  State<PlanChooser> createState() => _PlanChooserState();
}

class _PlanChooserState extends State<PlanChooser> {
  static const _plans = [
    (tier: 'premium', name: 'Premium', about: 'Everything in Cozy'),
    (
      tier: 'standard',
      name: 'Standard',
      about: 'Journal, mood check-ins, read the community',
    ),
    (
      tier: 'student',
      name: 'Student',
      about: 'Same as Premium. Verified students in Nigeria',
    ),
  ];

  /// Feature, then whether Standard includes it. Premium and Student have all.
  static const _features = [
    ('Mood check-ins and journal', true),
    ('Community', true),
    ('Post in community', false),
    ('Voice journals', false),
    ('Provider chat and sharing', false),
    ('Trends and insights', false),
    ('Assessments and challenges', false),
    ('Safety tools, free', true),
  ];

  var _interval = BillingInterval.monthly;
  var _tier = 'premium';

  StorePackageOption? _option(String tier, [BillingInterval? interval]) =>
      widget.offer.options
          .where(
            (option) =>
                option.tier == tier &&
                option.interval == (interval ?? _interval),
          )
          .firstOrNull;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), w = context.cozyColors.wellness;
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final selected = _option(_tier);
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    Widget price(String tier, CrossAxisAlignment align) => Column(
      crossAxisAlignment: align,
      children: [
        Text(
          _option(tier)?.product.price ?? '—',
          style: theme.textTheme.titleMedium,
        ),
        Text(
          _interval == BillingInterval.monthly ? 'per month' : 'per year',
          style: muted,
        ),
      ],
    );
    final needsStudentCheck =
        _tier == 'student' && !widget.offer.studentEligible;
    final name = _plans.firstWhere((plan) => plan.tier == _tier).name;
    Widget mark(bool included) => SizedBox(
      width: 56,
      child: Icon(
        included ? Icons.check_rounded : Icons.remove_rounded,
        size: 18,
        color: included ? colors.primary : colors.outline,
        semanticLabel: included ? 'Included' : 'Not included',
      ),
    );
    Widget heading(String text) => SizedBox(
      width: 56,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, style: theme.textTheme.labelSmall),
      ),
    );
    final plans = _plans.where(
      (plan) => widget.tiers?.contains(plan.tier) ?? true,
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.header case final header?) header,
        if (widget.title case final title?) ...[
          Row(
            children: [
              if (widget.onClose case final close?) ...[
                IconButton.outlined(
                  key: const ValueKey('plan-close'),
                  tooltip: 'Close',
                  onPressed: close,
                  icon: const Icon(Icons.close),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.headlineMedium?.copyWith(fontSize: 26),
                ),
              ),
              const SafetyHelpAction(),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (widget.intro case final intro?)
          intro
        else ...[
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Spacer(),
                    heading('Standard'),
                    heading('Student'),
                    heading('Premium'),
                  ],
                ),
                for (final (feature, standard) in _features)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            feature,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        if (feature == 'Community')
                          SizedBox(
                            width: 56,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Read only', style: muted),
                            ),
                          )
                        else
                          mark(standard),
                        mark(true),
                        mark(true),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('Student is for verified students in Nigeria.', style: muted),
        ],
        const SizedBox(height: 12),
        if (widget.unavailable case final unavailable?)
          unavailable
        else ...[
          BillingIntervalSelector(
            value: _interval,
            yearlySavings: annualSavings(
              _option(_tier, BillingInterval.monthly),
              _option(_tier, BillingInterval.yearly),
            ),
            onChanged: (value) => setState(() => _interval = value),
          ),
          for (final plan in plans) ...[
            const SizedBox(height: 10),
            AppPressable(
              key:
                  widget.rowKey?.call(plan.tier) ??
                  ValueKey('plan-${plan.tier}'),
              label:
                  '${plan.name}. ${plan.about}. ${_option(plan.tier)?.product.price ?? 'Price unavailable'}',
              selected: _tier == plan.tier,
              onPressed: () => setState(() => _tier = plan.tier),
              child: Container(
                key: _tier == plan.tier
                    ? ValueKey('plan-card-${plan.tier}')
                    : null,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _tier == plan.tier
                      ? w.accentPanel(colors)
                      : colors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    width: 2,
                    color: _tier == plan.tier
                        ? colors.primary
                        : colors.outlineVariant,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _tier == plan.tier
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: _tier == plan.tier
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(plan.name, style: theme.textTheme.titleMedium),
                          Text(plan.about, style: muted),
                          if (widget.currentTier == plan.tier)
                            Text(
                              'Current plan',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: wellnessAccentInk(context),
                              ),
                            ),
                          if (stacked)
                            price(plan.tier, CrossAxisAlignment.start),
                        ],
                      ),
                    ),
                    if (!stacked) ...[
                      const SizedBox(width: 12),
                      price(plan.tier, CrossAxisAlignment.end),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (widget.offer.message case final message?) ...[
            Semantics(
              liveRegion: true,
              child: Text(message, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 8),
          ],
          if (widget.action case final action?)
            action(_tier, _interval)
          else
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: AppButton(
                key: const ValueKey('plan-continue'),
                text: needsStudentCheck
                    ? 'Verify school email'
                    : 'Continue with $name',
                isLoading: widget.offer.busy,
                onPressed: widget.offer.busy
                    ? null
                    : needsStudentCheck
                    ? widget.onVerifyStudent
                    : selected == null
                    ? null
                    : () => widget.onPurchase(selected),
              ),
            ),
          if (widget.footer case final footer?)
            footer
          else ...[
            const SizedBox(height: 8),
            Text(
              'Renews automatically until you cancel in your store account.',
              textAlign: TextAlign.center,
              style: muted,
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: widget.offer.busy ? null : widget.onRestore,
                  child: const Text('Restore purchases'),
                ),
                TextButton(
                  onPressed: () => widget.onOpen('/legal/terms'),
                  child: const Text('Terms'),
                ),
                TextButton(
                  onPressed: () => widget.onOpen('/legal/privacy'),
                  child: const Text('Privacy'),
                ),
              ],
            ),
            if (widget.onDone case final done?)
              AppButton(
                key: const ValueKey('plan-skip'),
                text: 'Not now',
                role: AppButtonRole.tertiary,
                onPressed: done,
              )
            else
              Text(
                'Safety tools are always free.',
                textAlign: TextAlign.center,
                style: muted,
              ),
          ],
        ],
      ],
    );
    if (widget.embedded) return content;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, w.gap, 20, w.section),
      child: content,
    );
  }
}
