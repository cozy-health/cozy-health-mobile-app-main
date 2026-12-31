/// Cozy Health launches free. Set to true (or build with
/// --dart-define=SUBSCRIPTIONS_ENABLED=true) to bring plans back.
abstract final class SubscriptionConfig {
  static bool enabled = const bool.fromEnvironment('SUBSCRIPTIONS_ENABLED');
}
