import '../../../../core/widgets/wellness_panel.dart';
import '../widgets/settings_reference_scaffold.dart';
import 'package:flutter/cupertino.dart';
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
    this.title = 'Manage subscription',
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
    _subscription = _repo.fetchSubscription();
  }

  void _refresh() => setState(() => _subscription = _repo.fetchSubscription());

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
          child: Icon(CupertinoIcons.chevron_back),
        ),
      ),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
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
              final subscription = snapshot.data;
              if (subscription != null && subscription.isStoreManaged) {
                return StorePlanPanel(
                  subscription: subscription,
                  onRefresh: _refresh,
                  historyOnly: widget.historyOnly,
                );
              }
              return WellnessPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'No confirmed store subscription is available for this Cozy account.',
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _refresh,
                      child: const Text('Refresh plan status'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}
