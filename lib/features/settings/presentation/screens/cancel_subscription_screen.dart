import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../widgets/settings_reference_scaffold.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/friendly_error.dart';
import '../../../../core/widgets/state_art.dart';
import '../widgets/feature_paywall.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/models/subscription_status.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/routing/app_router.dart';
import '../../data/subscription_repository.dart';
import '../widgets/store_plan_panel.dart';

class CancelSubscriptionScreen extends StatefulWidget {
  const CancelSubscriptionScreen({
    super.key,
    this.title = 'Cancel subscription',
    this.historyOnly = false,
    this.introduction =
        'Manage renewal and cancellation in the store account used to purchase. Deleting your Cozy Health account does not cancel store billing.',
  });

  final String title;
  final bool historyOnly;
  final String introduction;
  @override
  State<CancelSubscriptionScreen> createState() =>
      _CancelSubscriptionScreenState();
}

class _CancelSubscriptionScreenState extends State<CancelSubscriptionScreen> {
  final _repo = SubscriptionRepository();
  final _owner = LocalDbService().activeUserId;
  late Future<SubscriptionStatus?> _subscription;
  @override
  void initState() {
    super.initState();
    _subscription = _repo.fetchSubscription(requireFresh: true);
  }

  void _refresh() => setState(
    () => _subscription = _repo.fetchSubscription(requireFresh: true),
  );

  @override
  Widget build(BuildContext context) => SettingsReferenceScaffold(
    appBar: AppBar(
      title: Text(widget.title),
      leading: AppPressable(
        label: 'Back',
        onPressed: () =>
            context.canPop() ? context.pop() : context.go(AppRouter.settings),
        child: const SizedBox(
          width: 48,
          height: 48,
          child: Icon(Icons.arrow_back),
        ),
      ),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(pageGutter),
        children: [
          if (widget.historyOnly) ...[
            Text(widget.introduction),
            const SizedBox(height: 24),
          ],
          FutureBuilder<SubscriptionStatus?>(
            future: _subscription,
            builder: (context, snapshot) {
              if (_owner != LocalDbService().activeUserId) {
                return const SizedBox.shrink();
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const ScreenSkeleton();
              }
              if (snapshot.hasError) {
                return FriendlyError(
                  title: 'Could not load your subscription.',
                  onRetry: _refresh,
                );
              }
              final subscription = snapshot.data;
              if (subscription != null &&
                  subscription.isStoreManaged &&
                  !widget.historyOnly) {
                return _StoreCancel(subscription);
              }
              if (subscription != null && subscription.isStoreManaged) {
                return StorePlanPanel(
                  subscription: subscription,
                  historyOnly: widget.historyOnly,
                );
              }
              return FadeIn(
                child: WellnessPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'There is no store subscription linked to this account.',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (!widget.historyOnly) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => context.push(AppRouter.subscription),
              child: const Text('View plans'),
            ),
            TextButton(
              onPressed: () => context.push(AppRouter.restorePurchases),
              child: const Text('Restore purchases'),
            ),
          ],
        ],
      ),
    ),
  );
}

/// The store owns renewal, so this explains what happens and opens it.
class _StoreCancel extends StatelessWidget {
  const _StoreCancel(this.subscription);
  final SubscriptionStatus subscription;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 40),
        const Center(child: StateArt(icon: Icons.credit_card_outlined)),
        const SizedBox(height: 20),
        Text(
          'Cancel in your store',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(fontSize: 24),
        ),
        const SizedBox(height: 10),
        Text(
          'Your app store handles renewal. Cozy cannot cancel it for you.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 40),
        WellnessPanel(
          child: PaywallBenefits([
            if (subscription.isActive && subscription.expiresAt != null)
              '${subscription.tier} stays until ${DateFormat('d MMMM yyyy').format(subscription.expiresAt!.toLocal())}',
            'Your journals and check-ins stay saved',
            'Deleting your account does not stop billing',
          ]),
        ),
        const SizedBox(height: 16),
        AppButton(
          key: const ValueKey('manage-store-subscription'),
          text: 'Open store subscriptions',
          onPressed: () => StorePlanPanel(
            subscription: subscription,
          ).openManagement(context),
        ),
        const SizedBox(height: 8),
        AppButton(
          text: 'Keep my plan',
          role: AppButtonRole.tertiary,
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRouter.settings),
        ),
      ],
    );
  }
}
