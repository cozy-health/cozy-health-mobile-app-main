import 'package:cozy_health/core/config/subscription_config.dart';
import 'package:cozy_health/core/routing/app_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  tearDown(() => SubscriptionConfig.enabled = true);

  test('plan routes redirect to Settings while the app is free', () {
    final routes = AppRouter.router.configuration.routes
        .whereType<GoRoute>()
        .where(
          (route) => const {
            AppRouter.subscription,
            AppRouter.cancelSubscription,
            AppRouter.billingHistory,
            AppRouter.wellnessPackages,
          }.contains(route.path),
        )
        .toList();
    expect(routes, hasLength(4));
    expect(routes.every((route) => route.redirect != null), isTrue);
  });
}
