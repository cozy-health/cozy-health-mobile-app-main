import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_surface.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/wellness_panel.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/models/reminder_settings.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../data/profile_repository.dart';

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});
  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  final _repo = ProfileRepository();
  final _push = PushNotificationService.instance;
  bool _saving = false;
  bool _testingPhone = false;

  Future<void> _testPhone(String category) async {
    if (_testingPhone) return;
    setState(() => _testingPhone = true);
    final message = await _push.phoneTests.schedule(category);
    if (!mounted) return;
    setState(() => _testingPhone = false);
    AppSnackbar.show(context, SnackBar(content: Text(message)));
  }

  Future<void> _change(UserProfile profile, String key, dynamic value) =>
      _save(profile.copyWithField(key, value));

  Future<void> _save(UserProfile profile) async {
    setState(() => _saving = true);
    try {
      await _repo.saveProfile(profile.copyWith(updatedAt: DateTime.now()));
      await _push.refresh();
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          const SnackBar(
            content: Text(
              'Could not save reminder settings. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setting(UserProfile profile, String key, dynamic value) =>
      _change(profile, 'reminder_settings', {
        ...ReminderSettings.resolve(profile.reminderSettings),
        key: value,
      });

  /// Each switch stands on its own: the first one turned on asks the phone for
  /// permission, and turning the last one off withdraws reminder consent.
  Future<void> _toggle(UserProfile profile, String category, bool on) async {
    final settings = ReminderSettings.resolve(profile.reminderSettings);
    final flags = {
      'mood': profile.dailyCheckinEnabled,
      'journal': profile.journalReminderEnabled,
      'streak': settings['streak_enabled'] as bool,
      'affirmation': settings['affirmation_enabled'] as bool,
      'community': settings['community_push_enabled'] as bool,
    };
    if (on && !(profile.pushConsent && profile.notificationsMaster)) {
      final result = await _push.requestPermission(
        journal: category == 'journal',
        streak: category == 'streak',
        affirmation: category == 'affirmation',
      );
      if (!mounted) return;
      if (result != ReminderPermissionResult.enabled) {
        if (result != ReminderPermissionResult.sessionChanged) {
          AppSnackbar.show(
            context,
            const SnackBar(
              content: Text(
                'Notifications are off. You can enable them in Settings.',
              ),
            ),
          );
        }
        return;
      }
      final current = LocalDbService().getUserProfile();
      if (current != null) await _save(_with(current, {category: true}, flags));
      return;
    }
    final next = {...flags, category: on};
    var changed = _with(profile, next, next);
    if (!next.containsValue(true)) {
      changed = changed.copyWithField('push_consent', false);
    }
    await _save(changed);
  }

  /// Writes every switch, taking [chosen] where given and off for the rest of a
  /// first-time turn on.
  UserProfile _with(
    UserProfile profile,
    Map<String, bool> chosen,
    Map<String, bool> all,
  ) {
    bool value(String key) => chosen[key] ?? false;
    return profile
        .copyWithField('daily_checkin_enabled', value('mood'))
        .copyWithField('journal_reminder_enabled', value('journal'))
        .copyWithField('reminder_settings', {
          ...ReminderSettings.resolve(profile.reminderSettings),
          'streak_enabled': value('streak'),
          'affirmation_enabled': value('affirmation'),
          'community_push_enabled': value('community'),
        });
  }

  Future<void> _quietHours(
    UserProfile profile,
    String initialStart,
    String initialEnd,
  ) async {
    var start = initialStart;
    var end = initialEnd;
    final saved = await showWellnessSheet<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          Widget time(String key, String label, String value) => ListTile(
            key: ValueKey(key),
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            trailing: Text(
              _clock(context, value),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: wellnessAccentInk(context),
              ),
            ),
            onTap: () async {
              final parts = value.split(':');
              final chosen = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                  hour: int.parse(parts[0]),
                  minute: int.parse(parts[1]),
                ),
              );
              if (chosen == null) return;
              final text =
                  '${chosen.hour.toString().padLeft(2, '0')}:${chosen.minute.toString().padLeft(2, '0')}';
              update(() {
                if (key == 'quiet_start') {
                  start = text;
                } else {
                  end = text;
                }
              });
            },
          );
          return WellnessSheet(
            title: 'Quiet hours',
            showClose: false,
            children: [
              time('quiet_start', 'From', start),
              time('quiet_end', 'To', end),
              const SizedBox(height: 8),
              const Text(
                'Delayed reminders are spaced out afterward. Times use your saved account timezone.',
              ),
              SizedBox(height: context.cozyColors.wellness.gap),
              WellnessAction(
                key: const ValueKey('quiet-save'),
                label: 'Save',
                filled: true,
                onPressed: () => Navigator.pop(context, true),
              ),
              SizedBox(height: context.cozyColors.wellness.small),
              WellnessAction(
                label: 'Cancel',
                onPressed: () => Navigator.pop(context, false),
              ),
            ],
          );
        },
      ),
    );
    if (saved != true || !mounted) return;
    await _change(profile, 'reminder_settings', {
      ...ReminderSettings.resolve(profile.reminderSettings),
      'quiet_start': start,
      'quiet_end': end,
    });
  }

  static const _names = {
    'mood': 'Mood check-in',
    'journal': 'Journal prompt',
    'streak': 'Streak reminder',
    'affirmation': 'Affirmation',
  };

  static const _about = {
    'mood': 'Only when you have not checked in today.',
    'journal': 'A writing prompt on your chosen days.',
    'streak': 'Only when you have not checked in today.',
    'affirmation': 'Encouragement; no action required.',
  };

  static String _clock(BuildContext context, String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    ).format(context);
  }

  static String _daysText(List<int> days) {
    final sorted = [...days]..sort();
    if (sorted.length == 7) return 'every day';
    if (sorted.join() == '12345') return 'weekdays';
    const short = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return sorted.map((day) => short[day - 1]).join(', ');
  }

  Future<void> _reminder(
    UserProfile profile,
    String category,
    String initialTime,
    List<int> initialDays,
  ) async {
    final selected = initialDays.toSet();
    var time = initialTime;
    final saved = await showWellnessSheet<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final colors = Theme.of(context).colorScheme;
          return WellnessSheet(
            title: '${_names[category]} reminder',
            showClose: false,
            children: [
              Center(
                child: TextButton(
                  key: ValueKey('reminder-time-$category'),
                  onPressed: () async {
                    final parts = time.split(':');
                    final chosen = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: int.parse(parts[0]),
                        minute: int.parse(parts[1]),
                      ),
                    );
                    if (chosen == null) return;
                    update(
                      () => time =
                          '${chosen.hour.toString().padLeft(2, '0')}:${chosen.minute.toString().padLeft(2, '0')}',
                    );
                  },
                  child: Text(
                    _clock(context, time),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: wellnessAccentInk(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 1; i <= 7; i++)
                    Semantics(
                      key: ValueKey('reminder-day-$i'),
                      button: true,
                      selected: selected.contains(i),
                      label: const [
                        'Monday',
                        'Tuesday',
                        'Wednesday',
                        'Thursday',
                        'Friday',
                        'Saturday',
                        'Sunday',
                      ][i - 1],
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: () => update(() {
                          if (!selected.add(i)) selected.remove(i);
                        }),
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: selected.contains(i)
                              ? colors.primary
                              : colors.surfaceContainerHighest,
                          foregroundColor: selected.contains(i)
                              ? colors.onPrimary
                              : colors.onSurface,
                          child: Text(
                            const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i - 1],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: context.cozyColors.wellness.gap),
              WellnessAction(
                key: const ValueKey('reminder-days-save'),
                label: 'Save',
                filled: true,
                onPressed: selected.isEmpty
                    ? null
                    : () => Navigator.pop(context, true),
              ),
              SizedBox(height: context.cozyColors.wellness.small),
              WellnessAction(
                key: const ValueKey('reminder-days-cancel'),
                label: 'Cancel',
                onPressed: () => Navigator.pop(context, false),
              ),
            ],
          );
        },
      ),
    );
    if (saved != true || !mounted) return;
    final days = selected.toList()..sort();
    final settings = {
      ...ReminderSettings.resolve(profile.reminderSettings),
      '${category}_days': days,
      if (category != 'mood') '${category}_time': time,
    };
    var changed = profile.copyWithField('reminder_settings', settings);
    if (category == 'mood') {
      changed = changed.copyWithField('daily_checkin_time', time);
    }
    await _save(changed);
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _card(Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: AppSurface.shape(context, BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifications')),
    body: StreamBuilder<UserProfile?>(
      stream: _repo.watchProfile(),
      initialData: LocalDbService().getUserProfile(),
      builder: (context, snapshot) {
        final p = snapshot.data;
        if (p == null) {
          return const Center(child: Text('Sign in to configure reminders.'));
        }
        final w = context.cozyColors.wellness;
        final s = ReminderSettings.resolve(p.reminderSettings);
        final enabled = p.pushConsent && p.notificationsMaster;
        return ListView(
          padding: EdgeInsets.all(w.page),
          children: [
            ListenableBuilder(
              listenable: _push,
              builder: (_, _) => _push.phonePermission.allowed
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: EdgeInsets.only(bottom: w.gap),
                      child: WellnessPanel(
                        tinted: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Phone alerts are off',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            SizedBox(height: w.small),
                            const Text('Your inbox still works.'),
                            SizedBox(height: w.contentGap),
                            WellnessAction(
                              key: const ValueKey(
                                'notification-phone-permission',
                              ),
                              onPressed: _push.phonePermission.needsSettings
                                  ? openAppSettings
                                  : () => _push.enablePhoneAlerts(),
                              label: _push.phonePermission.needsSettings
                                  ? 'Open phone settings'
                                  : 'Enable phone alerts',
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            _heading('Reminders'),
            for (final c in _names.keys)
              _card(
                Builder(
                  builder: (context) {
                    final on =
                        enabled &&
                        switch (c) {
                          'mood' => p.dailyCheckinEnabled,
                          'journal' => p.journalReminderEnabled,
                          _ => s['${c}_enabled'] as bool,
                        };
                    final time = c == 'mood'
                        ? p.dailyCheckinTime
                        : s['${c}_time'] as String;
                    final days = List<int>.from(s['${c}_days'] as List);
                    return ListTile(
                      key: ValueKey('reminder-days-$c'),
                      title: Text(_names[c]!),
                      subtitle: Text(
                        on
                            ? '${_clock(context, time)}, ${_daysText(days)}'
                            : _about[c]!,
                      ),
                      onTap: _saving ? null : () => _reminder(p, c, time, days),
                      trailing: Switch(
                        key: ValueKey('reminder-switch-$c'),
                        value: on,
                        onChanged: _saving ? null : (v) => _toggle(p, c, v),
                      ),
                    );
                  },
                ),
              ),
            _card(
              ListTile(
                key: const ValueKey('quiet-hours'),
                title: const Text('Quiet hours'),
                subtitle: Text(
                  '${_clock(context, s['quiet_start'] as String)} to ${_clock(context, s['quiet_end'] as String)}',
                ),
                onTap: _saving
                    ? null
                    : () => _quietHours(
                        p,
                        s['quiet_start'] as String,
                        s['quiet_end'] as String,
                      ),
                trailing: Switch(
                  value: s['quiet_enabled'] as bool,
                  onChanged: _saving
                      ? null
                      : (v) => _setting(p, 'quiet_enabled', v),
                ),
              ),
            ),
            _heading('Community'),
            _card(
              SwitchListTile(
                title: const Text('Replies to my posts'),
                value: p.commentsNotifications,
                onChanged: _saving
                    ? null
                    : (v) => _change(p, 'comments_notifications', v),
              ),
            ),
            _card(
              SwitchListTile(
                title: const Text('Likes on my posts'),
                value: s['community_likes_enabled'] as bool,
                onChanged: _saving
                    ? null
                    : (v) => _setting(p, 'community_likes_enabled', v),
              ),
            ),
            _card(
              SwitchListTile(
                title: const Text('Phone alerts'),
                subtitle: const Text('Also send these to your phone.'),
                value: enabled && s['community_push_enabled'] as bool,
                onChanged: _saving ? null : (v) => _toggle(p, 'community', v),
              ),
            ),
            if (PushNotificationService.internalBuild) ...[
              const Divider(),
              const Text('Internal notification testing'),
              const Text(
                'Tap Simulate to show an in-app notification banner. Tap the banner to open its destination. This does not send a phone push.',
              ),
              for (final c in ['mood', 'journal', 'streak', 'affirmation'])
                ListTile(
                  title: Text('Test $c'),
                  subtitle: Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => _push.simulate(c),
                        child: const Text('Simulate'),
                      ),
                      TextButton(
                        onPressed: _testingPhone ? null : () => _testPhone(c),
                        child: const Text('Phone test'),
                      ),
                    ],
                  ),
                  onTap: () => _push.simulate(c),
                ),
              const Text(
                'Phone test: enable phone alerts, tap the button, then lock your phone. The test uses the Cozy sound and follows your phone notification settings.',
              ),
            ],
          ],
        );
      },
    ),
  );
}
