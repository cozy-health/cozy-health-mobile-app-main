import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/widgets/app_button.dart';
import '../../data/store_package_option.dart';

class BillingIntervalSelector extends StatelessWidget {
  const BillingIntervalSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.yearlySavings,
  });
  final BillingInterval value;
  final ValueChanged<BillingInterval>? onChanged;
  final int? yearlySavings;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final track = Color.alphaBlend(
      colors.onSurface.withValues(alpha: .08),
      colors.surface,
    );
    final showSavingsBelow = MediaQuery.textScalerOf(context).scale(14) > 21;
    final selector = CupertinoSlidingSegmentedControl<BillingInterval>(
      groupValue: value,
      proportionalWidth: false,
      padding: const EdgeInsets.all(4),
      backgroundColor: track,
      thumbColor: colors.primary,
      disabledChildren: onChanged == null ? BillingInterval.values.toSet() : {},
      onValueChanged: (interval) {
        if (interval != null && interval != value) onChanged?.call(interval);
      },
      children: {
        for (final interval in BillingInterval.values)
          interval: ConstrainedBox(
            key: ValueKey('billing-period-${interval.name}'),
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              heightFactor: 1,
              child: Text.rich(
                TextSpan(
                  text: interval == BillingInterval.monthly
                      ? 'Monthly'
                      : 'Yearly',
                  children: [
                    if (interval == BillingInterval.yearly &&
                        yearlySavings != null &&
                        !showSavingsBelow)
                      TextSpan(
                        text: '\nSave $yearlySavings%',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: interval == value
                              ? colors.onPrimary
                              : colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: interval == value
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: interval == value
                      ? colors.onPrimary
                      : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
      },
    );
    if (!showSavingsBelow || yearlySavings == null) return selector;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        selector,
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Text(
            'Yearly · Save $yearlySavings%',
            style: theme.textTheme.labelSmall,
          ),
        ),
      ],
    );
  }
}

/// Pure presentation: no account, API, native store connection or fallback prices.
class PackagePurchaseOptions extends StatelessWidget {
  const PackagePurchaseOptions({
    super.key,
    required this.tier,
    required this.interval,
    required this.options,
    required this.enabled,
    required this.busy,
    required this.loading,
    required this.studentEligible,
    required this.onPurchase,
    this.hasStorePlan = false,
    this.onRetry,
    this.label,
  });
  final String? label;
  final String tier;
  final BillingInterval interval;
  final List<StorePackageOption> options;
  final bool enabled, busy, loading, studentEligible, hasStorePlan;
  final VoidCallback? onRetry;
  final ValueChanged<StorePackageOption> onPurchase;
  @override
  Widget build(BuildContext context) {
    StorePackageOption? monthly, yearly;
    for (final option in options.where((option) => option.tier == tier)) {
      if (option.interval == BillingInterval.monthly) {
        monthly = option;
      } else {
        yearly = option;
      }
    }
    final selected = interval == BillingInterval.monthly ? monthly : yearly;
    final eligible = tier != 'student' || studentEligible;
    final canStartPurchase = eligible && !hasStorePlan && !busy;
    final period = interval == BillingInterval.monthly ? 'month' : 'year';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (loading)
          const Text('Loading store price…')
        else if (onRetry != null && (!enabled || selected == null))
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Could not load the store price.'),
              TextButton(
                key: const ValueKey('refresh-store-options'),
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          )
        else if (!enabled)
          const Text(
            'Store purchases are currently unavailable. No purchase can be started here.',
          )
        else if (selected == null)
          Text(
            'This ${interval.name} plan is unavailable in your store. Choose another billing period or plan.',
          )
        else ...[
          if (!canStartPurchase)
            Text(
              '${selected.product.price} / $period',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          if (hasStorePlan)
            const Text(
              'Manage your existing subscription before starting another plan.',
            ),
          if (eligible && !hasStorePlan) ...[
            const SizedBox(height: 12),
            AppButton(
              key: ValueKey('purchase-${selected.key}'),
              labelStyle: Theme.of(context).textTheme.labelLarge,
              text:
                  label ??
                  (canStartPurchase
                      ? 'Subscribe · ${selected.product.price} / $period'
                      : 'Subscribe'),
              onPressed: canStartPurchase ? () => onPurchase(selected) : null,
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              interval == BillingInterval.monthly
                  ? 'Renews monthly until cancelled.'
                  : 'Renews yearly until cancelled.',
              textAlign: eligible && !hasStorePlan ? TextAlign.center : null,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ],
    );
  }
}
