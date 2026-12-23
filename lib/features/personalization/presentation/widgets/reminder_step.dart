import 'package:flutter/material.dart';

import '../../../../core/services/local_db_service.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../settings/data/profile_repository.dart';
import 'setup_progress.dart';
import '../../../../core/widgets/wellness_panel.dart';

/// Offers one daily check-in reminder at a time of day the person picks.
class ReminderStep extends StatefulWidget {
  const ReminderStep({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<ReminderStep> createState() => _ReminderStepState();
}

class _ReminderStepState extends State<ReminderStep> {
  static const _times = [
    (
      label: 'Morning',
      shown: '8:00 AM',
      value: '08:00',
      icon: Icons.wb_sunny_outlined,
    ),
    (
      label: 'Afternoon',
      shown: '1:00 PM',
      value: '13:00',
      icon: Icons.schedule,
    ),
    (
      label: 'Evening',
      shown: '8:00 PM',
      value: '20:00',
      icon: Icons.nightlight_outlined,
    ),
  ];

  final _owner = LocalDbService().activeUserId;
  final _generation = TokenStorage.generation;
  var _chosen = _times.last.value;
  bool _busy = false;
  String? _error;

  bool get _current =>
      mounted &&
      _owner == LocalDbService().activeUserId &&
      _generation == TokenStorage.generation;

  Future<void> _remind() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? problem;
    try {
      final result = await PushNotificationService.instance.requestPermission();
      if (!_current) return;
      switch (result) {
        case ReminderPermissionResult.enabled:
          final profile = LocalDbService().getUserProfile();
          if (profile != null) {
            await ProfileRepository().saveProfile(
              profile
                  .copyWithField('daily_checkin_time', _chosen)
                  .copyWith(updatedAt: DateTime.now()),
            );
            await PushNotificationService.instance.refresh();
          }
        case ReminderPermissionResult.denied:
          problem = 'Notifications are off. You can enable them in Settings.';
        case ReminderPermissionResult.unavailable:
          problem = 'Could not enable reminders. Please try again.';
        case ReminderPermissionResult.sessionChanged:
          break;
      }
    } catch (_) {
      problem = 'Could not enable reminders. Please try again.';
    }
    if (!_current) return;
    if (problem == null) {
      widget.onDone();
    } else {
      setState(() {
        _busy = false;
        _error = problem;
      });
    }
  }

  Future<void> _skip() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // Stops the reminder prompt from appearing again straight away.
      await PushNotificationService.instance.decline(owner: _owner);
    } catch (_) {
      // Declining is a convenience; it must not hold the person here.
    }
    if (_current) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), w = context.cozyColors.wellness;
    final colors = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: EdgeInsets.all(w.page),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (box.maxHeight - w.page * 2).clamp(0, double.infinity),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SetupProgress(step: 2),
                  const SizedBox(height: 16),
                  Text(
                    'When should we remind you?',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 26,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'A gentle check-in once a day. You can change this later.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  for (final time in _times) ...[
                    const SizedBox(height: 14),
                    AppPressable(
                      key: ValueKey('reminder-time-${time.value}'),
                      label: '${time.label}, ${time.shown}',
                      selected: _chosen == time.value,
                      onPressed: _busy
                          ? null
                          : () => setState(() => _chosen = time.value),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 76),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          // Both states keep a 2px edge so nothing shifts.
                          border: Border.all(
                            width: 2,
                            color: _chosen == time.value
                                ? colors.primary
                                : colors.outlineVariant,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: colors.primary.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                time.icon,
                                color: wellnessAccentInk(context),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                time.label,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              time.shown,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error case final message?) ...[
                      Semantics(
                        liveRegion: true,
                        child: Text(message, textAlign: TextAlign.center),
                      ),
                      const SizedBox(height: 8),
                    ],
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 60),
                      child: AppButton(
                        key: const ValueKey('reminder-enable'),
                        text: 'Remind me',
                        isLoading: _busy,
                        onPressed: _busy ? null : _remind,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AppButton(
                      key: const ValueKey('reminder-skip'),
                      text: 'Not now',
                      role: AppButtonRole.tertiary,
                      onPressed: _busy ? null : _skip,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
