import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:cozy_health/core/theme/cozy_colors.dart';
import 'package:cozy_health/features/settings/data/native_billing_service.dart';
import 'package:cozy_health/features/settings/presentation/widgets/launch_billing_panel.dart';
import 'billing_product_fixtures.dart';
import 'package:cozy_health/features/settings/data/store_package_option.dart';
import 'package:cozy_health/features/settings/presentation/widgets/package_purchase_options.dart';
import 'package:cozy_health/core/widgets/app_button.dart';

void main() {
  testWidgets(
    'monthly and yearly for the same product have distinct selectable checkout controls',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      final billing = NativeBillingService.instance;
      billing.enabled = true;
      billing.products = billingProducts();
      billing.catalog = {
        'cozy_premium': {'platform': 'google', 'tier': 'premium'},
      };
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        billing.enabled = false;
        billing.products = [];
        billing.catalog = {};
      });
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [CozyColors.light]),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: LaunchBillingPanel(showStudentVerification: false),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey('purchase-cozy_premium-monthly')),
          findsOneWidget,
        );
        await tester.tap(find.text('Yearly'));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('purchase-cozy_premium-yearly')),
          findsOneWidget,
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets(
    'legacy Apple options do not display a nonfunctional interval selector',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      final billing = NativeBillingService.instance;
      billing.enabled = true;
      billing.products = [
        ProductDetails(
          id: 'synthetic-apple-monthly',
          title: 'Premium monthly',
          description: 'Synthetic Apple product',
          price: 'USD7.49',
          rawPrice: 7.49,
          currencyCode: 'USD',
        ),
      ];
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [CozyColors.light]),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: LaunchBillingPanel(showStudentVerification: false),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(BillingIntervalSelector), findsNothing);
        expect(
          find.byKey(const ValueKey('purchase-synthetic-apple-monthly')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
        billing.products = [];
        billing.enabled = false;
      }
    },
  );
  for (final brightness in Brightness.values) {
    testWidgets(
      'yearly price and checkout fit 320px at 200 percent text in $brightness',
      (tester) async {
        tester.view.physicalSize = const Size(320, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final options = StorePackageOption.fromProducts(billingProducts(), {
          'cozy_premium': {'platform': 'google', 'tier': 'premium'},
        });
        StorePackageOption? chosen;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              brightness: brightness,
              extensions: [
                brightness == Brightness.dark
                    ? CozyColors.dark
                    : CozyColors.light,
              ],
            ),
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(2)),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        BillingIntervalSelector(
                          value: BillingInterval.yearly,
                          yearlySavings: annualSavings(
                            options.first,
                            options.last,
                          ),
                          onChanged: (_) {},
                        ),
                        PackagePurchaseOptions(
                          tier: 'premium',
                          interval: BillingInterval.yearly,
                          options: options,
                          enabled: true,
                          busy: false,
                          loading: false,
                          studentEligible: false,
                          onPurchase: (o) => chosen = o,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('Subscribe · NGN109,500 / year'), findsOneWidget);
        expect(find.text('Renews yearly until cancelled.'), findsOneWidget);
        expect(find.text('Yearly · Save 13%'), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const ValueKey('purchase-cozy_premium-yearly')),
        );
        await tester.tap(
          find.byKey(const ValueKey('purchase-cozy_premium-yearly')),
        );
        expect(chosen?.offerToken, 'synthetic-year-token');
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'unverified Student, pending checkout and current store plan disable new purchases',
    (tester) async {
      final options = StorePackageOption.fromProducts(
        billingProducts(id: 'cozy_student'),
        {
          'cozy_student': {'platform': 'google', 'tier': 'student'},
        },
      );
      var purchases = 0;
      for (final state in [
        (eligible: false, busy: false, active: false),
        (eligible: true, busy: true, active: false),
        (eligible: true, busy: false, active: true),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [CozyColors.light]),
            home: Scaffold(
              body: SingleChildScrollView(
                child: PackagePurchaseOptions(
                  tier: 'student',
                  interval: BillingInterval.monthly,
                  options: options,
                  enabled: true,
                  busy: state.busy,
                  loading: false,
                  studentEligible: state.eligible,
                  hasStorePlan: state.active,
                  onPurchase: (_) => purchases++,
                ),
              ),
            ),
          ),
        );
        expect(find.text('NGN10,500 / month'), findsOneWidget);
        final purchase = find.byKey(
          const ValueKey('purchase-cozy_student-monthly'),
        );
        if (state.busy) {
          expect(tester.widget<AppButton>(purchase).onPressed, isNull);
        } else {
          expect(purchase, findsNothing);
        }
      }
      expect(purchases, 0);
    },
  );
  testWidgets(
    'disabled, loading and missing plans never show a fallback price or purchase',
    (tester) async {
      for (final state in [
        (enabled: false, loading: false),
        (enabled: true, loading: true),
        (enabled: true, loading: false),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [CozyColors.light]),
            home: Scaffold(
              body: PackagePurchaseOptions(
                tier: 'premium',
                interval: BillingInterval.yearly,
                options: const [],
                enabled: state.enabled,
                busy: false,
                loading: state.loading,
                studentEligible: false,
                onPurchase: (_) => fail('Unexpected checkout'),
              ),
            ),
          ),
        );
        expect(find.byType(AppButton), findsNothing);
        expect(find.textContaining(' / year'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
