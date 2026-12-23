import '../../../../core/widgets/state_art.dart';
import '../../../../core/widgets/blocking_layout.dart';
import '../../../../core/widgets/app_button.dart';
import '../widgets/purchase_problem.dart';
import 'package:flutter/foundation.dart';
import '../../data/store_package_option.dart';
import '../widgets/package_purchase_options.dart';
import '../widgets/launch_billing_panel.dart';
import '../widgets/store_plan_panel.dart';
import 'package:flutter/material.dart';
import '../widgets/plan_chooser.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/routing/app_router.dart';
import 'package:go_router/go_router.dart';
import '../../data/subscription_repository.dart';
import '../../data/native_billing_service.dart';
import '../../../../core/widgets/wellness_panel.dart';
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
  // Plan features are independent of country. Only native store product
  // metadata may supply checkout prices; legacy regional caches are ignored.
  int _billingRevision = 0;
  final _repo = SubscriptionRepository();
  final _owner = LocalDbService().activeUserId;
  late Future<SubscriptionStatus?> _subscription;
  bool _changing = false;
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
    final billing = NativeBillingService.instance;
    final store =
        !widget.deferBilling && defaultTargetPlatform != TargetPlatform.iOS;
    return Scaffold(
      body: PurchaseProblemListener(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: billing,
            builder: (context, _) => FutureBuilder<SubscriptionStatus?>(
              future: _subscription,
              builder: (context, latest) {
                final current = _owner == LocalDbService().activeUserId
                    ? latest.data
                    : null;
                final active = current != null && current.isActive;
                final waiting =
                    latest.connectionState == ConnectionState.waiting;
                if (latest.hasError && !waiting) {
                  return _page([
                    Expanded(
                      child: BlockingLayout(
                        art: const StateArt(icon: Icons.refresh),
                        title: 'Could not load your current plan.',
                        message: 'Check your connection and try again.',
                        actions: [
                          AppButton(
                            key: const ValueKey('retry-current-plan'),
                            text: 'Try again',
                            onPressed: () => setState(
                              () => _subscription = _repo.fetchSubscription(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ]);
                }
                if (active && current.isStoreManaged && !_changing) {
                  return _page([
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [StorePlanPanel(subscription: current)],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppButton(
                            text: 'Change plan',
                            onPressed: () => setState(() => _changing = true),
                          ),
                          AppButton(
                            text: 'Restore purchases',
                            role: AppButtonRole.tertiary,
                            onPressed: () =>
                                context.push(AppRouter.restorePurchases),
                          ),
                        ],
                      ),
                    ),
                  ]);
                }
                return PlanChooser(
                  title: widget.title == 'Plans and pricing'
                      ? 'Choose your plan'
                      : widget.title,
                  offer: PlanOffer(
                    options: store && billing.enabled
                        ? StorePackageOption.fromProducts(
                            billing.products,
                            billing.catalog,
                          )
                        : const [],
                    studentEligible: billing.studentEligible,
                    busy: billing.busy,
                  ),
                  currentTier: active ? current.tier.toLowerCase() : null,
                  rowKey: (tier) => ValueKey(
                    'subscription-plan-${const ['standard', 'student', 'premium'].indexOf(tier)}',
                  ),
                  header: _currentPlan(),
                  onClose: () =>
                      _changing ? setState(() => _changing = false) : _leave(),
                  onPurchase: (option) => billing.purchase(option.product),
                  onRestore: () => billing.restore(),
                  onVerifyStudent: () {},
                  onOpen: context.push,
                  onDone: () {},
                  action: (tier, interval) =>
                      _action(context, tier, interval, latest),
                  footer: _footer(context),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _leave() =>
      context.canPop() ? context.pop() : context.go(AppRouter.settings);

  Widget _page(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppBar(
        primary: false,
        leading: BackButton(onPressed: _leave),
        title: const Text('Your plan'),
      ),
      ...children,
    ],
  );

  Widget _action(
    BuildContext context,
    String tier,
    BillingInterval interval,
    AsyncSnapshot<SubscriptionStatus?> latest,
  ) {
    final billing = NativeBillingService.instance;
    final current = _owner == LocalDbService().activeUserId
        ? latest.data
        : null;
    final student = tier == 'student';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (student) ...[
          const Text(
            'For students in Nigeria. Verify your school email for 12 months of eligibility.',
          ),
          const SizedBox(height: 8),
        ],
        if (widget.deferBilling)
          const Text(
            'Store purchases are currently unavailable. No purchase can be started here.',
          )
        else if (defaultTargetPlatform != TargetPlatform.iOS)
          PackagePurchaseOptions(
            tier: tier,
            interval: interval,
            options: StorePackageOption.fromProducts(
              billing.products,
              billing.catalog,
            ),
            label: 'Continue with ${tier[0].toUpperCase()}${tier.substring(1)}',
            enabled: billing.enabled,
            busy:
                billing.busy ||
                latest.connectionState == ConnectionState.waiting ||
                latest.hasError,
            loading: billing.loading,
            onRetry: billing.catalogLoadFailed && !billing.busy
                ? _loadBilling
                : null,
            studentEligible: billing.studentEligible,
            hasStorePlan:
                current != null && current.isActive && current.isStoreManaged,
            onPurchase: (option) => billing.purchase(option.product),
          ),
        if (student && !widget.deferBilling) ...[
          const SizedBox(height: 8),
          const StudentPricingAction(promoteVerification: true),
        ],
      ],
    );
  }

  Widget _footer(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!widget.deferBilling)
        LaunchBillingPanel(
          showStudentVerification: false,
          autoLoad: false,
          restoreIsPrimary: false,
          showCatalogStatus: defaultTargetPlatform == TargetPlatform.iOS,
          showPurchaseOptions: defaultTargetPlatform == TargetPlatform.iOS,
        ),
      const SizedBox(height: 12),
      Text(
        'Safety tools are always free.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );

  Widget _currentPlan() => FutureBuilder<SubscriptionStatus?>(
    future: _subscription,
    builder: (context, snapshot) {
      final subscription = snapshot.data;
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
  );
}
