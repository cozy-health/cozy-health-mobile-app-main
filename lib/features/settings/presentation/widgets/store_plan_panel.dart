import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/subscription_status.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../data/store_subscription_links.dart';

class StorePlanPanel extends StatelessWidget {
  const StorePlanPanel({
    super.key,
    required this.subscription,
    this.onRefresh,
    this.historyOnly = false,
    this.openLink = StoreSubscriptionLinks.open,
  });

  final SubscriptionStatus subscription;
  final VoidCallback? onRefresh;
  final bool historyOnly;
  final Future<bool> Function(Uri) openLink;

  Future<void> _open(BuildContext context, Uri? uri) async {
    final opened = uri != null && await openLink(uri);
    if (!opened && context.mounted) {
      await showWellnessDialog<void>(
        context: context,
        builder: (dialogContext) {
          final spacing = dialogContext.cozyColors.wellness;
          return SingleChildScrollView(
            padding: EdgeInsets.all(spacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Could not open the store',
                  style: Theme.of(dialogContext).textTheme.headlineSmall,
                ),
                SizedBox(height: spacing.contentGap),
                const Text('Check the store on your device and try again.'),
                SizedBox(height: spacing.contentGap),
                WellnessAction(
                  label: 'Close',
                  filled: true,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!subscription.isStoreManaged) return const SizedBox.shrink();
    final state = subscription.isActive
        ? subscription.storeState ?? 'active'
        : const [
            'on_hold',
            'paused',
            'revoked',
            'billing_retry',
            'pending',
            'unknown',
          ].contains(subscription.storeState)
        ? subscription.storeState!
        : 'expired';
    final status = switch (state) {
      'trial' => 'Trial active',
      'canceled' => 'Automatic renewal off',
      'grace_period' => 'Payment needs attention — temporary grace period',
      'billing_retry' || 'on_hold' => 'Payment needs attention',
      'paused' => 'Paused',
      'revoked' => 'Store access removed',
      'pending' => 'Waiting for store confirmation',
      'unknown' => 'Store status could not be confirmed',
      'expired' => 'Ended',
      _ => 'Active',
    };
    final dateLabel = state == 'grace_period'
        ? 'Grace period ends'
        : state == 'expired'
        ? 'Ended'
        : subscription.isActive &&
              subscription.autoRenews == true &&
              const ['active', 'trial'].contains(state)
        ? 'Scheduled renewal'
        : const [
            'revoked',
            'on_hold',
            'paused',
            'billing_retry',
            'pending',
            'unknown',
          ].contains(state)
        ? 'Store-recorded period end'
        : 'Confirmed period end';
    if (historyOnly) {
      return WellnessPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Cozy Health ${subscription.tier}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(status),
            const SizedBox(height: 4),
            if (subscription.storeName case final name?) Text(name),
            const SizedBox(height: 12),
            WellnessAction(
              key: const ValueKey('store-purchase-history'),
              label: 'Open store',
              filled: true,
              onPressed: () => _open(
                context,
                StoreSubscriptionLinks.history(subscription.storePlatform),
              ),
            ),
          ],
        ),
      );
    }

    return WellnessPanel(
      tinted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your ${subscription.tier} plan',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (onRefresh != null)
                IconButton(
                  key: const ValueKey('refresh-plan-status'),
                  tooltip: 'Refresh plan status',
                  onPressed: onRefresh,
                  icon: const Icon(CupertinoIcons.arrow_clockwise),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(status, style: Theme.of(context).textTheme.titleMedium),
          ),
          Text('Managed through ${subscription.storeName}'),
          if (subscription.expiresAt != null)
            Text(
              '$dateLabel: ${DateFormat.yMMMd().add_jm().format(subscription.expiresAt!.toLocal())}',
            ),
          const SizedBox(height: 12),
          const Text(
            'Your store provides payment receipts and tax details. Deleting your Cozy account does not cancel store billing.',
          ),
          const SizedBox(height: 16),
          WellnessAction(
            key: const ValueKey('manage-store-subscription'),
            label: 'Manage subscription',
            filled: true,
            onPressed: () => _open(
              context,
              StoreSubscriptionLinks.manage(subscription.storePlatform),
            ),
          ),
          const SizedBox(height: 8),
          WellnessAction(
            key: const ValueKey('store-purchase-history'),
            label: 'View store purchase history',
            onPressed: () => _open(
              context,
              StoreSubscriptionLinks.history(subscription.storePlatform),
            ),
          ),
        ],
      ),
    );
  }
}
