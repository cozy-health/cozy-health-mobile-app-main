import 'package:intl/intl.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';

List<GooglePlayProductDetails> billingProducts({
  String id = 'cozy_premium',
  String currency = 'NGN',
  String? offerId,
  String yearPeriod = 'P1Y',
  int monthlyPrice = 10500,
  int yearlyPrice = 109500,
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
              formattedPrice:
                  'NGN${NumberFormat.decimalPattern("en").format(annual ? yearlyPrice : monthlyPrice)}',
              priceAmountMicros:
                  (annual ? yearlyPrice : monthlyPrice) * 1000000,
              priceCurrencyCode: currency,
              recurrenceMode: RecurrenceMode.infiniteRecurring,
            ),
          ],
        ),
    ],
  ),
);
