import '../widgets/settings_reference_scaffold.dart';
import 'package:flutter/cupertino.dart';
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
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/models/subscription_status.dart';
import '../../../../core/constants/api_constants.dart';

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
  static const _premiumBenefits = [
    'Written and voice journals',
    'Mood trends and streaks',
    'Provider chat and journal sharing',
    'Assessments and challenges',
    'Full community access and emergency resources',
  ];
  static const _packages = [
    (
      name: 'Standard',
      summary: 'Written journals, mood history and streaks',
      benefits: [
        'Written journals',
        'Mood tracking and streaks',
        'Emergency resources',
        'Read-only community access',
      ],
    ),
    (
      name: 'Student',
      summary: 'Premium benefits for verified students in Nigeria',
      benefits: _premiumBenefits,
    ),
    (
      name: 'Premium',
      summary: 'Voice journals, provider chat and deeper insights',
      benefits: _premiumBenefits,
    ),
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
      // The plan displays a retry if the store lookup fails.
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
    final theme = Theme.of(context);
    if (theme.platform != TargetPlatform.iOS) return _buildScreen(context);
    final typography = Typography.material2021(platform: theme.platform);
    final systemText = theme.brightness == Brightness.dark
        ? typography.white
        : typography.black;
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          fontFamily: systemText.bodyMedium?.fontFamily,
        ),
      ),
      child: Builder(builder: _buildScreen),
    );
  }

  Widget _buildScreen(BuildContext context) {
    return SettingsReferenceScaffold(
      appBar: AppBar(
        title: Text(widget.title),
        leading: AppPressable(
          label: 'Back',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRouter.settings),
          child: SizedBox(
            width: context.cozyColors.wellness.touch,
            height: context.cozyColors.wellness.touch,
            child: const Icon(CupertinoIcons.chevron_back),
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
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: WellnessPanel(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('Could not load your current plan.'),
                        TextButton(
                          key: const ValueKey('retry-current-plan'),
                          onPressed: () => setState(
                            () => _subscription = _repo.fetchSubscription(),
                          ),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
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
                  child: StorePlanPanel(subscription: subscription),
                );
              }
              if (ApiConstants.environment == 'production' ||
                  _owner != LocalDbService().activeUserId ||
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
            'Choose your pace',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 6),
          const Text('Choose Standard, Student, or Premium.'),
          const SizedBox(height: 18),
          if (!widget.deferBilling &&
              defaultTargetPlatform != TargetPlatform.iOS) ...[
            ListenableBuilder(
              listenable: NativeBillingService.instance,
              builder: (context, _) {
                final billing = NativeBillingService.instance;
                final tier = _packages[_selectedPlan].name.toLowerCase();
                final options = StorePackageOption.fromProducts(
                  billing.products,
                  billing.catalog,
                ).where((option) => option.tier == tier);
                return BillingIntervalSelector(
                  value: _interval,
                  yearlySavings: billing.enabled && !billing.loading
                      ? annualSavings(
                          options
                              .where(
                                (option) =>
                                    option.interval == BillingInterval.monthly,
                              )
                              .firstOrNull,
                          options
                              .where(
                                (option) =>
                                    option.interval == BillingInterval.yearly,
                              )
                              .firstOrNull,
                        )
                      : null,
                  onChanged: billing.busy || billing.loading
                      ? null
                      : (value) => setState(() => _interval = value),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
          _plan(
            context,
            _packages[_selectedPlan].name,
            _packages[_selectedPlan].benefits,
          ),
          for (final (index, plan) in _packages.indexed)
            if (index != _selectedPlan)
              _alternative(context, index, plan.name, plan.summary),
          const SizedBox(height: 20),
          if (widget.deferBilling)
            const Text(
              'Store purchases are currently unavailable. No purchase can be started here.',
            )
          else
            LaunchBillingPanel(
              showStudentVerification: false,
              autoLoad: false,
              restoreIsPrimary: false,
              showCatalogStatus: defaultTargetPlatform == TargetPlatform.iOS,
              showPurchaseOptions: defaultTargetPlatform == TargetPlatform.iOS,
            ),
        ],
      ),
    );
  }

  Widget _alternative(
    BuildContext context,
    int index,
    String name,
    String summary,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final student = name == 'Student';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: student
            ? Color.alphaBlend(
                colors.primary.withValues(alpha: .08),
                colors.surface,
              )
            : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: MediaQuery.highContrastOf(context)
                ? colors.outline
                : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          key: ValueKey('subscription-plan-$index'),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 3,
          ),
          title: Text(name, style: theme.textTheme.titleMedium),
          subtitle: Text(summary),
          trailing: const Icon(CupertinoIcons.chevron_forward, size: 16),
          onTap: () {
            setState(() => _selectedPlan = index);
            _scroll.jumpTo(0);
          },
        ),
      ),
    );
  }

  Widget _plan(BuildContext context, String name, List<String> features) {
    final w = context.cozyColors.wellness;
    final theme = Theme.of(context);
    final student = name == 'Student';
    return Padding(
      padding: EdgeInsets.only(bottom: w.gap),
      child: Container(
        key: ValueKey('plan-card-${name.toLowerCase()}'),
        padding: EdgeInsets.all(w.gap),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(w.radius),
          border: Border.all(
            color: MediaQuery.highContrastOf(context)
                ? Theme.of(context).colorScheme.outline
                : Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(name, style: theme.textTheme.headlineSmall),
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
            if (student) ...[
              SizedBox(height: w.small),
              Text(
                'For students in Nigeria. Verify your school email for 12 months of eligibility.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
            SizedBox(height: w.gap),
            for (final feature in features)
              Padding(
                padding: EdgeInsets.only(bottom: w.small),
                child: Text(
                  feature,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            if (!widget.deferBilling &&
                defaultTargetPlatform != TargetPlatform.iOS) ...[
              Divider(height: w.contentGap),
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
                      onRetry: billing.catalogLoadFailed && !billing.busy
                          ? _loadBilling
                          : null,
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
          ],
        ),
      ),
    );
  }
}
