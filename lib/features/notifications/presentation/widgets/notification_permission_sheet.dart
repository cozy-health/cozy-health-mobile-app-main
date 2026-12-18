import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/storage/token_storage.dart';

typedef RequestReminders =
    Future<ReminderPermissionResult> Function({
      required bool journal,
      required bool streak,
      required bool affirmation,
    });

class NotificationPermissionSheet extends StatefulWidget {
  const NotificationPermissionSheet({super.key, this.requestReminders});
  final RequestReminders? requestReminders;
  static Future<void> show(BuildContext context) {
    final owner = LocalDbService().activeUserId;
    if (!PushNotificationService.canOfferForOwner(owner)) {
      return Future.value();
    }
    final generation = TokenStorage.generation;
    return showWellnessSheet<bool>(
      context: context,
      builder: (_) => const NotificationPermissionSheet(),
    ).then((enabled) async {
      if (enabled != true && generation == TokenStorage.generation) {
        await PushNotificationService.instance.decline(owner: owner);
      }
    });
  }

  @override
  State<NotificationPermissionSheet> createState() =>
      _NotificationPermissionSheetState();
}

class _NotificationPermissionSheetState
    extends State<NotificationPermissionSheet> {
  bool journal = false, streak = false, affirmation = false, busy = false;
  String? _error;
  bool _denied = false;
  final _owner = LocalDbService().activeUserId;
  final _generation = TokenStorage.generation;
  bool get _current =>
      mounted &&
      _owner == LocalDbService().activeUserId &&
      _generation == TokenStorage.generation;

  StreamSubscription<void>? _accounts, _sessions;

  @override
  void initState() {
    super.initState();
    _accounts = LocalDbService().accountChanges.listen(
      (_) => _closeOldSession(),
    );
    _sessions = TokenStorage.sessionClearing.listen((_) => _closeOldSession());
  }

  void _closeOldSession() {
    if (!mounted || _current) return;
    final route = ModalRoute.of(context);
    if (route is PopupRoute && route.isActive) {
      Navigator.of(context).removeRoute(route);
    }
  }

  @override
  void dispose() {
    _accounts?.cancel();
    _sessions?.cancel();
    super.dispose();
  }

  Future<void> _enable() async {
    if (busy) return;
    setState(() {
      busy = true;
      _error = null;
    });
    try {
      final request =
          widget.requestReminders ??
          PushNotificationService.instance.requestPermission;
      final result = await request(
        journal: journal,
        streak: streak,
        affirmation: affirmation,
      );
      if (!mounted || !_current) return;
      switch (result) {
        case ReminderPermissionResult.enabled:
          Navigator.pop(context, true);
        case ReminderPermissionResult.denied:
          setState(() {
            _denied = true;
            _error = 'Notifications are off. You can enable them in Settings.';
          });
        case ReminderPermissionResult.unavailable:
          setState(
            () => _error = 'Could not enable reminders. Please try again.',
          );
        case ReminderPermissionResult.sessionChanged:
          Navigator.pop(context, false);
      }
    } catch (_) {
      if (_current) {
        setState(
          () => _error = 'Could not enable reminders. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _openSettings() async {
    final opened = await openAppSettings();
    if (!mounted || !_current) return;
    if (opened) {
      Navigator.pop(context, false);
    } else {
      setState(() => _error = 'Could not open Settings. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    return WellnessSheet(
      title: 'Can we send you gentle reminders?',
      busy: busy,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            key: const ValueKey('reminder-enable'),
            text: busy
                ? 'Enabling\u2026'
                : (_denied ? 'Open Settings' : 'Yes, remind me'),
            onPressed: busy ? null : (_denied ? _openSettings : _enable),
          ),
          SizedBox(height: w.small),
          WellnessAction(
            key: const ValueKey('reminder-decline'),
            label: 'Not now',
            onPressed: busy ? null : () => Navigator.pop(context, false),
          ),
        ],
      ),
      children: [
        const Text(
          'Choose the reminders you want. Mood check-ins are included.',
        ),
        SizedBox(height: w.gap),
        const WellnessSheetOption(
          key: ValueKey('reminder-mood'),
          label: 'Mood check-in',
          subtitle: 'Included when today’s check-in is missing.',
          icon: Icons.favorite_border,
          selected: true,
          onPressed: null,
        ),
        WellnessSheetOption(
          key: const ValueKey('reminder-journal'),
          label: 'Journal prompts',
          icon: Icons.auto_stories_outlined,
          selected: journal,
          onPressed: busy ? null : () => setState(() => journal = !journal),
        ),
        WellnessSheetOption(
          key: const ValueKey('reminder-streak'),
          label: 'Streak reminders',
          icon: Icons.local_fire_department_outlined,
          selected: streak,
          onPressed: busy ? null : () => setState(() => streak = !streak),
        ),
        WellnessSheetOption(
          key: const ValueKey('reminder-affirmation'),
          label: 'Affirmations',
          icon: Icons.auto_awesome_outlined,
          selected: affirmation,
          onPressed: busy
              ? null
              : () => setState(() => affirmation = !affirmation),
        ),
        SizedBox(height: w.small),
        const Text(
          'Up to three reminders a day, at least two hours apart. Manage times and quiet hours in Settings.',
        ),
        if (_error != null) Semantics(liveRegion: true, child: Text(_error!)),
        SizedBox(height: w.small),
      ],
    );
  }
}
