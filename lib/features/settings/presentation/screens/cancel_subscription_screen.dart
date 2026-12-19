import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../widgets/settings_reference_scaffold.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/models/subscription_status.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/routing/app_router.dart';
import '../../data/subscription_repository.dart';
import '../widgets/store_plan_panel.dart';

class CancelSubscriptionScreen extends StatefulWidget {
  const CancelSubscriptionScreen({
    super.key,
    this.title = 'Subscription',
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
          Text(widget.introduction),
          const SizedBox(height: 24),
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
                return WellnessPanel(
                  child: Column(
                    children: [
                      const Text('Could not load your subscription.'),
                      TextButton(
                        onPressed: _refresh,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                );
              }
              final subscription = snapshot.data;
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
