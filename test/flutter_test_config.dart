import 'dart:async';

import 'package:cozy_health/core/config/subscription_config.dart';

/// Keep the plan screens covered while the shipped app hides them.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  SubscriptionConfig.enabled = true;
  await testMain();
}
