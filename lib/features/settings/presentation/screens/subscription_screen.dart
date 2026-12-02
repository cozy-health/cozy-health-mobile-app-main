import 'package:flutter/foundation.dart';
import '../../data/store_package_option.dart';
import '../widgets/package_purchase_options.dart';
import '../widgets/launch_billing_panel.dart';
import '../widgets/store_plan_panel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/routing/app_router.dart';
import 'package:go_router/go_router.dart';
import '../../data/subscription_repository.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../data/native_billing_service.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/models/subscription_status.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({
    super.key,
    this.title = 'Plans and pricing',
    this.deferBilling = false,
  });
  final String title;
  final bool deferBilling;
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  // Plan benefits are independent of country. Only native store product
  // metadata may supply checkout prices; legacy regional caches are ignored.
  static const List<Map<String, Object>> _packages = [
    {
      'package_name': 'Standard',
      'features': [
        'Written journals',
        'Mood tracking and streaks',
        'Emergency resources',
        'Read-only community access',
      ],
    },
    {
      'package_name': 'Student',
      'features': ['All Premium features', 'Verify a Nigerian academic email'],
    },
    {
      'package_name': 'Premium',
      'features': [
        'Written and voice journals',
        'Mood tracking and streaks',
        'Connect and chat with a provider',
        'Assessments and challenges',
        'Trends and insights dashboard',
        'Explicit journal sharing with your provider',
        'Full community access',
        'Emergency resources',
      ],
    },
  ];
  final _scroll = ScrollController();
  int _selectedPlan = 2;
  BillingInterval _interval = BillingInterval.monthly;
  int _billingRevision = 0;
  final _repo = SubscriptionRepository();
  final _owner = LocalDbService().activeUserId;
  late Future<SubscriptionStatus?> _subscription;
  @override
  void initState() {
    super.initState();
    _subscription = _repo.fetchSubscription();
    _billingRevision = NativeBillingService.instance.verificationRevision;
    NativeBillingService.instance.addListener(_billingChanged);
    if (!widget.deferBilling) _loadBilling();
  }

  Future<void> _loadBilling() async {
    try {
      await NativeBillingService.instance.load();
    } catch (_) {
      /* The controller exposes a retryable message in Store options. */
    }
  }

  void _billingChanged() {
    final revision = NativeBillingService.instance.verificationRevision;
    if (revision != _billingRevision) {
      _billingRevision = revision;
      if (mounted && _owner == LocalDbService().activeUserId) {
        setState(() => _subscription = _repo.fetchSubscription());
      }
    }
  }

  @override
  void dispose() {
    NativeBillingService.instance.removeListener(_billingChanged);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        leading: AppPressable(
          label: 'Back',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRouter.settings),
          child: SizedBox(
            width: context.cozyColors.wellness.touch,
            height: context.cozyColors.wellness.touch,
            child: const Icon(Icons.arrow_back),
          ),
        ),
      ),
      body: ListView(
        controller: _scroll,
        padding: EdgeInsets.all(context.cozyColors.wellness.page),
        children: [
          FutureBuilder<SubscriptionStatus?>(
            future: _subscription,
            builder: (context, snapshot) {
              final subscription = snapshot.data;
              if (snapshot.hasError) {
                return WellnessPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Your current plan could not be loaded. Refresh to check your access.',
                      ),
                      WellnessAction(
                        key: const ValueKey('retry-current-plan'),
                        label: 'Refresh plan status',
                        onPressed: () => setState(
                          () => _subscription = _repo.fetchSubscription(),
                        ),
                      ),
                    ],
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Text('Checking your current plan…');
              }
              if (_owner == LocalDbService().activeUserId &&
                  subscription != null &&
                  subscription.isStoreManaged) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: StorePlanPanel(
                    subscription: subscription,
                    onRefresh: () => setState(
                      () => _subscription = _repo.fetchSubscription(),
                    ),
                  ),
                );
              }
              if (_owner != LocalDbService().activeUserId ||
                  subscription == null ||
                  !subscription.isDevelopmentTest ||
                  !subscription.isActive) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: WellnessPanel(
                  tinted: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Development test access',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${subscription.tier} · Ends ${subscription.expiresAt == null ? 'at the scheduled expiry' : DateFormat.yMMMd().add_jm().format(subscription.expiresAt!.toLocal())}',
                      ),
                      const Text(
                        'Temporary access for testing. No payment was collected.',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Text(
            'Support that fits your everyday',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 18),
          if (!widget.deferBilling &&
              defaultTargetPlatform != TargetPlatform.iOS) ...[
            ListenableBuilder(
              listenable: NativeBillingService.instance,
              builder: (context, _) => BillingIntervalSelector(
                value: _interval,
                onChanged:
                    NativeBillingService.instance.busy ||
                        NativeBillingService.instance.loading
                    ? null
                    : (value) => setState(() => _interval = value),
              ),
            ),
            const SizedBox(height: 16),
          ],
          _plan(_packages[_selectedPlan]),
          for (final (index, plan) in _packages.indexed)
            if (index != _selectedPlan) _alternative(index, plan),
          const SizedBox(height: 20),
          if (widget.deferBilling)
            const Text(
              'Store purchases are currently unavailable. No purchase can be started here.',
            )
          else
            WellnessPanel(
              child: LaunchBillingPanel(
                showStudentVerification: false,
                autoLoad: false,
                restoreIsPrimary: false,
                showPurchaseOptions:
                    defaultTargetPlatform == TargetPlatform.iOS,
              ),
            ),
          if (!widget.deferBilling)
            TextButton(
              onPressed: () => context.push(AppRouter.billingHistory),
              child: const Text('Billing history'),
            ),
        ],
      ),
    );
  }

  Widget _alternative(int index, Map<String, Object> plan) {
    final name = plan['package_name'] as String;
    final student = name == 'Student';
    final theme = Theme.of(context);
    return Column(
      children: [
        ListTile(
          key: ValueKey('subscription-plan-$index'),
          contentPadding: EdgeInsets.zero,
          leading: Icon(switch (name) {
            'Student' => Icons.school_outlined,
            'Premium' => Icons.auto_awesome_outlined,
            _ => Icons.edit_note_outlined,
          }),
          title: Text(name, style: theme.textTheme.titleMedium),
          subtitle: Text(
            student
                ? 'Premium benefits for verified students in Nigeria'
                : name == 'Premium'
                ? 'Voice journals, provider chat and deeper insights'
                : 'Written journals, mood history and streaks',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            setState(() => _selectedPlan = index);
            _scroll.jumpTo(0);
          },
        ),
        const Divider(height: 1),
      ],
    );
  }

  String _billingNote(String plan) {
    final billing = NativeBillingService.instance;
    if (widget.deferBilling || !billing.enabled) {
      return 'Store purchases are currently unavailable. No purchase can be started here.';
    }
    if (billing.loading) return 'Checking store prices…';
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'See Store options for available App Store prices and renewal terms.';
    }
    final available =
        StorePackageOption.fromProducts(billing.products, billing.catalog).any(
          (option) =>
              option.tier == plan.toLowerCase() && option.interval == _interval,
        );
    return available
        ? 'The price is shown on the plan card. Review the price and renewal terms in your store before confirming.'
        : 'This ${_interval.name} plan is unavailable in your store. You can try a different plan or billing period.';
  }

  Widget _plan(Map<String, Object> row) {
    final w = context.cozyColors.wellness;
    final name = row['package_name'] as String;
    final features = row['features'] as List<String>;
    final student = name == 'Student';
    return Padding(
      padding: EdgeInsets.only(bottom: w.gap),
      child: WellnessPanel(
        tinted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  student
                      ? Icons.school_outlined
                      : name == 'Premium'
                      ? Icons.auto_awesome_outlined
                      : Icons.edit_note_outlined,
                  color: wellnessAccentInk(
                    context,
                    background: w.accentPanel(Theme.of(context).colorScheme),
                  ),
                ),
                SizedBox(width: w.small),
                Expanded(
                  child: Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            SizedBox(height: w.small),
            FutureBuilder<SubscriptionStatus?>(
              future: _subscription,
              builder: (context, snapshot) {
                final current = snapshot.data;
                return _owner == LocalDbService().activeUserId &&
                        current != null &&
                        current.isActive &&
                        current.tier.toLowerCase() == name.toLowerCase()
                    ? const Text('Current plan')
                    : const SizedBox.shrink();
              },
            ),
            Text(
              student
                  ? 'Premium benefits with verified academic email eligibility.'
                  : name == 'Premium'
                  ? 'More ways to reflect, connect and understand your wellbeing.'
                  : 'Everyday tools for your wellbeing.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: w.contentGap),
            for (final feature in features.take(3))
              Padding(
                padding: EdgeInsets.only(bottom: w.small),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_rounded,
                      size: w.actionIcon,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    SizedBox(width: w.small),
                    Expanded(child: Text(feature)),
                  ],
                ),
              ),
            if (!widget.deferBilling &&
                defaultTargetPlatform != TargetPlatform.iOS) ...[
              SizedBox(height: w.contentGap),
              ListenableBuilder(
                listenable: NativeBillingService.instance,
                builder: (context, _) => FutureBuilder<SubscriptionStatus?>(
                  future: _subscription,
                  builder: (context, snapshot) {
                    final billing = NativeBillingService.instance;
                    final current = _owner == LocalDbService().activeUserId
                        ? snapshot.data
                        : null;
                    return PackagePurchaseOptions(
                      tier: name.toLowerCase(),
                      interval: _interval,
                      options: StorePackageOption.fromProducts(
                        billing.products,
                        billing.catalog,
                      ),
                      enabled: billing.enabled,
                      busy:
                          billing.busy ||
                          snapshot.connectionState == ConnectionState.waiting ||
                          snapshot.hasError,
                      loading: billing.loading,
                      studentEligible: billing.studentEligible,
                      hasStorePlan:
                          current != null &&
                          current.isActive &&
                          current.isStoreManaged,
                      onPurchase: (option) => billing.purchase(option.product),
                    );
                  },
                ),
              ),
            ],
            if (student && !widget.deferBilling) ...[
              SizedBox(height: w.small),
              const StudentPricingAction(promoteVerification: true),
            ],
            SizedBox(height: w.small),
            WellnessAction(
              key: ValueKey('plan-details-${name.toLowerCase()}'),
              label: 'View $name details',
              onPressed: () => showWellnessSheet<void>(
                context: context,
                builder: (context) => ListenableBuilder(
                  listenable: NativeBillingService.instance,
                  builder: (context, _) => WellnessSheet(
                    title: name,
                    children: [
                      for (final feature in features)
                        Padding(
                          padding: EdgeInsets.only(bottom: w.small),
                          child: Text(feature),
                        ),
                      SizedBox(height: w.contentGap),
                      Text(_billingNote(name)),
                      if (student)
                        const Text(
                          'Student eligibility lasts 12 months. Verification enables Student pricing; it does not activate paid access.',
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
