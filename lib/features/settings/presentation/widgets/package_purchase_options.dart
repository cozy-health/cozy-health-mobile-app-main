import 'package:flutter/material.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../data/store_package_option.dart';

class BillingIntervalSelector extends StatelessWidget {
  const BillingIntervalSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final BillingInterval value;
  final ValueChanged<BillingInterval>? onChanged;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final interval in BillingInterval.values)
        ChoiceChip(
          label: Text(
            interval == BillingInterval.monthly ? 'Monthly' : 'Yearly',
          ),
          selected: value == interval,
          onSelected: onChanged == null ? null : (_) => onChanged!(interval),
        ),
    ],
  );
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
  });
  final String tier;
  final BillingInterval interval;
  final List<StorePackageOption> options;
  final bool enabled, busy, loading, studentEligible, hasStorePlan;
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
    final savings = interval == BillingInterval.yearly
        ? annualSavings(monthly, yearly)
        : null;
    final eligible = tier != 'student' || studentEligible;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (loading)
          const Text('Loading store price…')
        else if (!enabled)
          const Text(
            'Store purchases are currently unavailable. No purchase can be started here.',
          )
        else if (selected == null)
          Text(
            'This ${interval.name} plan is unavailable in your store. Refresh store options to check again.',
          )
        else ...[
          Text(
            '${selected.product.price} / ${interval == BillingInterval.monthly ? 'month' : 'year'}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            interval == BillingInterval.monthly
                ? 'Charged monthly. Renews automatically until cancelled.'
                : 'Charged once per year. Renews automatically until cancelled.',
          ),
          if (savings != null)
            Text('Save $savings% compared with 12 monthly payments'),
          const Text(
            'Review the final price in Google Play. Manage or cancel renewal in your store.',
          ),
          if (!eligible)
            const Text(
              'Verify your Nigerian school email before purchasing Student. Verification alone does not activate paid access.',
            ),
          if (hasStorePlan)
            const Text(
              'Manage your existing subscription before starting another plan.',
            ),
          const SizedBox(height: 12),
          WellnessAction(
            key: ValueKey('purchase-${selected.key}'),
            label:
                'Choose ${tier[0].toUpperCase()}${tier.substring(1)} ${interval.name}',
            filled: true,
            onPressed: busy || !eligible || hasStorePlan
                ? null
                : () => onPurchase(selected),
          ),
        ],
      ],
    );
  }
}
