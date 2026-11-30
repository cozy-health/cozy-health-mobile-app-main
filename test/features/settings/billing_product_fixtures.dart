import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';

List<GooglePlayProductDetails> billingProducts({
  String id = 'cozy_premium',
  String currency = 'NGN',
  String? offerId,
  String yearPeriod = 'P1Y',
}) => GooglePlayProductDetails.fromProductDetails(
  ProductDetailsWrapper(
    description: 'Synthetic package',
    name: 'Premium',
    productId: id,
    productType: ProductType.subs,
    title: 'Premium',
    subscriptionOfferDetails: [
      for (final annual in [false, true])
        SubscriptionOfferDetailsWrapper(
          basePlanId: annual ? 'yearly' : 'monthly',
          offerId: offerId,
          offerTags: const [],
          offerIdToken: annual
              ? 'synthetic-year-token'
              : 'synthetic-month-token',
          pricingPhases: [
            PricingPhaseWrapper(
              billingCycleCount: 0,
              billingPeriod: annual ? yearPeriod : 'P1M',
              formattedPrice: annual ? 'NGN109,500' : 'NGN10,500',
              priceAmountMicros: (annual ? 109500 : 10500) * 1000000,
              priceCurrencyCode: currency,
              recurrenceMode: RecurrenceMode.infiniteRecurring,
            ),
          ],
        ),
    ],
  ),
);
