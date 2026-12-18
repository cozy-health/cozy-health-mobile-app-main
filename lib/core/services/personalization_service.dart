import 'local_db_service.dart';

class PersonalizationService {
  static const pendingKey = 'personalization_setup_pending';
  final _local = LocalDbService();

  Future<bool> hasCompletedPersonalization() async {
    final owner = _local.activeUserId;
    final settings = await _local.settingsBox();
    if (owner != _local.activeUserId || settings.get(pendingKey) == true) {
      return false;
    }
    final preferences = await _local.getUserPreferences();
    return owner == _local.activeUserId && preferences != null;
  }

  Future<bool> needsSetup() async {
    final owner = _local.activeUserId;
    if (owner == null || await hasCompletedPersonalization()) return false;
    if (owner != _local.activeUserId) return false;
    if (owner.startsWith('guest_')) return true;
    final settings = await _local.settingsBox();
    return owner == _local.activeUserId &&
        (settings.get(pendingKey) == true ||
            settings.get('new_account_tour_pending') == true);
  }

  Future<void> markComplete() async {
    final owner = _local.activeUserId;
    final settings = await _local.settingsBox();
    if (owner != _local.activeUserId) throw StateError('Account changed');
    await settings.delete(pendingKey);
  }
}
