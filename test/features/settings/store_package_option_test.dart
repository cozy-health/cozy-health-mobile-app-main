import 'package:flutter_test/flutter_test.dart';
import 'package:cozy_health/features/settings/data/store_package_option.dart';
import 'billing_product_fixtures.dart';

const catalog = {
  'cozy_premium': {'platform': 'google', 'tier': 'premium'},
};
void main() {
  test(
    'same product exposes distinct monthly and yearly base-plan checkout identities',
    () {
      final options = StorePackageOption.fromProducts(
        billingProducts(),
        catalog,
      );
      expect(options.map((o) => o.key), [
        'cozy_premium-monthly',
        'cozy_premium-yearly',
      ]);
      expect(options.map((o) => o.interval), BillingInterval.values);
    },
  );
  test(
    'yearly checkout carries the yearly offer token and the original account binding',
    () {
      final selected = StorePackageOption.fromProducts(
        billingProducts(),
        catalog,
      ).last;
      final param = selected.purchaseParam('synthetic-account-binding');
      expect(param.offerToken, 'synthetic-year-token');
      expect(param.applicationUserName, 'synthetic-account-binding');
      expect(identical(param.productDetails, selected.product), true);
    },
  );
  test(
    'unknown mappings and other platform entries never become Google packages',
    () {
      expect(StorePackageOption.fromProducts(billingProducts(), {}), isEmpty);
      expect(
        StorePackageOption.fromProducts(billingProducts(), {
          'cozy_premium': {'platform': 'apple', 'tier': 'premium'},
        }),
        isEmpty,
      );
    },
  );
  test('introductory offers do not replace the regular base-plan price', () {
    expect(
      StorePackageOption.fromProducts(
        billingProducts(offerId: 'trial'),
        catalog,
      ),
      isEmpty,
    );
  });
  test('incorrect native billing periods are rejected rather than guessed', () {
    final result = StorePackageOption.fromProducts(
      billingProducts(yearPeriod: 'P3M'),
      catalog,
    );
    expect(result.single.interval, BillingInterval.monthly);
  });
  test(
    'ambiguous duplicate plans are unavailable instead of arbitrarily purchased',
    () {
      final products = billingProducts();
      expect(
        StorePackageOption.fromProducts([...products, ...products], catalog),
        isEmpty,
      );
    },
  );
  test(
    'localized annual savings uses actual prices, never a hardcoded 15 percent',
    () {
      final options = StorePackageOption.fromProducts(
        billingProducts(),
        catalog,
      );
      expect(annualSavings(options.first, options.last), 13);
    },
  );
  test('savings never compares different currencies, tiers or periods', () {
    final options = StorePackageOption.fromProducts(billingProducts(), catalog);
    final usd = StorePackageOption.fromProducts(
      billingProducts(currency: 'USD'),
      catalog,
    );
    expect(annualSavings(options.first, usd.last), isNull);
    expect(annualSavings(options.first, options.first), isNull);
    expect(annualSavings(null, options.last), isNull);
  });
}
