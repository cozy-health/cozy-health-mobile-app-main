import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';

enum BillingInterval { monthly, yearly }

/// A regular renewing base plan, never an introductory phase or guessed price.
class StorePackageOption {
  const StorePackageOption({
    required this.product,
    required this.tier,
    required this.interval,
    required this.offerToken,
  });
  final GooglePlayProductDetails product;
  final String tier;
  final BillingInterval interval;
  final String offerToken;
  String get key => '${product.id}-${interval.name}';
  GooglePlayPurchaseParam purchaseParam(String accountToken) =>
      GooglePlayPurchaseParam(
        productDetails: product,
        applicationUserName: accountToken,
        offerToken: offerToken,
      );

  static List<StorePackageOption> fromProducts(
    List<ProductDetails> products,
    Map<String, dynamic> catalog,
  ) {
    final candidates = <StorePackageOption>[];
    for (final product in products) {
      final info = catalog[product.id];
      if (product is! GooglePlayProductDetails ||
          info is! Map ||
          info['platform'] != 'google' ||
          !const ['standard', 'premium', 'student'].contains(info['tier'])) {
        continue;
      }
      final index = product.subscriptionIndex;
      final offers = product.productDetails.subscriptionOfferDetails;
      if (index == null ||
          offers == null ||
          index < 0 ||
          index >= offers.length) {
        continue;
      }
      final offer = offers[index];
      final interval = switch (offer.basePlanId) {
        'monthly' => BillingInterval.monthly,
        'yearly' => BillingInterval.yearly,
        _ => null,
      };
      if (interval == null ||
          offer.offerId != null ||
          offer.offerIdToken.isEmpty ||
          offer.installmentPlanDetails != null ||
          offer.pricingPhases.length != 1) {
        continue;
      }
      final phase = offer.pricingPhases.single;
      if (phase.recurrenceMode != RecurrenceMode.infiniteRecurring ||
          phase.billingPeriod !=
              (interval == BillingInterval.monthly ? 'P1M' : 'P1Y') ||
          phase.priceAmountMicros <= 0 ||
          phase.priceCurrencyCode.isEmpty ||
          phase.formattedPrice.isEmpty) {
        continue;
      }
      candidates.add(
        StorePackageOption(
          product: product,
          tier: info['tier'] as String,
          interval: interval,
          offerToken: offer.offerIdToken,
        ),
      );
    }
    // An ambiguous tier/interval must never silently select a different checkout.
    return candidates
        .where(
          (option) =>
              candidates
                  .where(
                    (other) =>
                        other.tier == option.tier &&
                        other.interval == option.interval,
                  )
                  .length ==
              1,
        )
        .toList(growable: false);
  }
}

int? annualSavings(StorePackageOption? monthly, StorePackageOption? yearly) {
  if (monthly == null ||
      yearly == null ||
      monthly.interval != BillingInterval.monthly ||
      yearly.interval != BillingInterval.yearly ||
      monthly.tier != yearly.tier ||
      monthly.product.id != yearly.product.id ||
      monthly.product.currencyCode != yearly.product.currencyCode ||
      monthly.product.rawPrice <= 0 ||
      !monthly.product.rawPrice.isFinite ||
      !yearly.product.rawPrice.isFinite) {
    return null;
  }
  final saving =
      (1 - yearly.product.rawPrice / (monthly.product.rawPrice * 12)) * 100;
  return saving >= 1 && saving < 100 ? saving.floor() : null;
}
