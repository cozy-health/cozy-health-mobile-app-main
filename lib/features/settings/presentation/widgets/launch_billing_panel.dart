import 'package:flutter/material.dart';
import '../../../../core/widgets/app_button.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import '../../data/store_package_option.dart';
import 'package_purchase_options.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/services/legal_documents.dart';
import '../../data/native_billing_service.dart';
import '../screens/student_verification_screen.dart';

class LaunchBillingPanel extends StatefulWidget {
  const LaunchBillingPanel({
    super.key,
    this.showStudentVerification = true,
    this.showPurchaseOptions = true,
    this.restoreIsPrimary = true,
    this.autoLoad = true,
    this.showCatalogStatus = true,
  });
  final bool showStudentVerification;
  final bool showPurchaseOptions;
  final bool restoreIsPrimary;
  final bool autoLoad;
  final bool showCatalogStatus;
  @override
  State<LaunchBillingPanel> createState() => _LaunchBillingPanelState();
}

class _LaunchBillingPanelState extends State<LaunchBillingPanel> {
  final _billing = NativeBillingService.instance;
  BillingInterval _interval = BillingInterval.monthly;
  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) _reload();
  }

  Future<void> _reload() async {
    if (_billing.loading || _billing.busy) return;
    try {
      await _billing.load();
    } catch (_) {
      // NativeBillingService exposes the failed catalogue state to the panel.
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _billing,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showCatalogStatus && _billing.catalogLoadFailed)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Some store prices could not be loaded.'),
              TextButton(
                key: const ValueKey('refresh-store-options'),
                onPressed: _billing.busy ? null : _reload,
                child: const Text('Try again'),
              ),
            ],
          ),
        if (widget.showPurchaseOptions && _billing.loading)
          const Text('Loading store prices…')
        else if (widget.showPurchaseOptions &&
            !_billing.enabled &&
            !_billing.catalogLoadFailed)
          const Text('Store purchases are currently unavailable.'),
        if (widget.showPurchaseOptions && _billing.enabled) ...[
          if (StorePackageOption.fromProducts(
            _billing.products,
            _billing.catalog,
          ).isNotEmpty)
            BillingIntervalSelector(
              value: _interval,
              onChanged: _billing.busy || _billing.loading
                  ? null
                  : (value) => setState(() => _interval = value),
            ),
          for (final tier in const ['standard', 'premium', 'student'])
            if (StorePackageOption.fromProducts(
              _billing.products,
              _billing.catalog,
            ).any((option) => option.tier == tier))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: PackagePurchaseOptions(
                  tier: tier,
                  interval: _interval,
                  options: StorePackageOption.fromProducts(
                    _billing.products,
                    _billing.catalog,
                  ),
                  enabled: _billing.enabled,
                  busy: _billing.busy,
                  loading: _billing.loading,
                  studentEligible: _billing.studentEligible,
                  onPurchase: (option) => _billing.purchase(option.product),
                ),
              ),
          // Preserve the existing Apple checkout until its own catalogue is configured.
          for (final product in _billing.products.where(
            (product) => product is! GooglePlayProductDetails,
          ))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: WellnessAction(
                key: ValueKey('purchase-${product.id}'),
                label: '${product.title} · ${product.price}',
                filled: true,
                onPressed: _billing.busy || _billing.loading
                    ? null
                    : () => _billing.purchase(product),
              ),
            ),
        ],
        if (_billing.message != null)
          Text(_billing.message!, semanticsLabel: _billing.message),
        if (widget.showStudentVerification) const StudentPricingAction(),
        if (widget.restoreIsPrimary) ...[
          const SizedBox(height: 8),
          AppButton(
            key: const ValueKey('restore-store-purchases'),
            text: 'Restore purchases',
            onPressed: _billing.busy || _billing.loading
                ? null
                : _billing.restore,
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (!widget.restoreIsPrimary)
              TextButton(
                key: const ValueKey('restore-store-purchases'),
                onPressed: _billing.busy || _billing.loading
                    ? null
                    : _billing.restore,
                child: const Text('Restore purchases'),
              ),
            TextButton(
              key: const ValueKey('billing-terms'),
              onPressed: () =>
                  LegalDocuments.open('https://cozyhealth.org/terms'),
              child: const Text('Terms'),
            ),
            TextButton(
              key: const ValueKey('billing-privacy'),
              onPressed: () =>
                  LegalDocuments.open('https://cozyhealth.org/privacy'),
              child: const Text('Privacy'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Shared Student entry point used beside the plan and on standalone restore.
class StudentPricingAction extends StatelessWidget {
  const StudentPricingAction({super.key, this.promoteVerification = false});

  final bool promoteVerification;
  @override
  Widget build(BuildContext context) {
    final billing = NativeBillingService.instance;
    return ListenableBuilder(
      listenable: billing,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (billing.studentReverificationRequired)
            const Text(
              'Verify your school email again to continue Student purchase eligibility. Your store-confirmed paid access and successful renewals remain valid. Manage automatic renewal through Apple or Google.',
            ),
          if (billing.studentEligible)
            const Text(
              'School email verified. Choose a Student plan to subscribe.',
            ),
          if (billing.studentEligible || billing.studentReverificationRequired)
            SizedBox(height: context.cozyColors.wellness.small),
          const SizedBox(height: 12),
          AppButton(
            key: const ValueKey('student-verification'),
            labelStyle: Theme.of(context).textTheme.labelLarge,
            role: promoteVerification && !billing.studentEligible
                ? AppButtonRole.primary
                : AppButtonRole.tertiary,
            text: billing.studentReverificationRequired
                ? 'Verify school email again'
                : billing.studentEligible
                ? 'View Student eligibility'
                : 'Verify school email',
            onPressed: billing.busy
                ? null
                : () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const StudentVerificationScreen(),
                      ),
                    );
                    if (!context.mounted) return;
                    try {
                      await billing.load();
                    } catch (_) {
                      // The billing panel offers a retry if prices could not load.
                    }
                  },
          ),
        ],
      ),
    );
  }
}
