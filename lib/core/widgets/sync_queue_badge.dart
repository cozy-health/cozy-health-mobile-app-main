import 'wellness_panel.dart';
import 'wellness_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'app_snackbar.dart';
import '../models/sync_item.dart';
import '../services/local_db_service.dart';
import 'app_button.dart';

class SyncQueueBadge extends StatelessWidget {
  const SyncQueueBadge({super.key});
  @override
  Widget build(BuildContext context) {
    final local = LocalDbService();
    if (local.activeUserId?.startsWith('guest_') == true) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<List<SyncItem>>(
      stream: local.watchPendingItems(),
      initialData: local.pendingItems,
      builder: (context, snapshot) {
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const SizedBox.shrink();
        return TextButton.icon(
          icon: const Icon(Icons.cloud_upload_outlined, size: 18),
          label: Text('${items.length} pending'),
          onPressed: () => showWellnessSheet<void>(
            context: context,
            builder: (_) => const _QueueSheet(),
          ),
        );
      },
    );
  }
}

class _QueueSheet extends StatefulWidget {
  const _QueueSheet();
  @override
  State<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends State<_QueueSheet> {
  bool _retrying = false;
  Future<void> _retry() async {
    setState(() => _retrying = true);
    try {
      final result = await LocalDbService().processSyncQueue(
        force: true,
        trigger: 'pending_sheet',
      );
      if (mounted) {
        AppSnackbar.show(
          context,
          result.failed == 0
              ? AppSnackbar.success(result.message)
              : AppSnackbar.error(result.message),
        );
      }
      if (mounted &&
          result.failed == 0 &&
          LocalDbService().pendingItems.isEmpty) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  static String _label(String type) =>
      const {
        'mood_entry': 'Mood check-in',
        'journal_entry': 'Journal entry',
        'user_profile': 'Profile',
        'user_preferences': 'Onboarding preferences',
        'safety_plan': 'Safety plan',
        'next_of_kin': 'Next of kin',
        'chat_message': 'Chat message',
        'chat_conversation': 'Conversation',
        'quiz_attempt': 'Assessment result',
        'saved_article': 'Saved article',
        'app_notification': 'Notification',
        'affirmation_read': 'Affirmation read today',
      }[type] ??
      'Saved change';
  @override
  Widget build(BuildContext context) => StreamBuilder<List<SyncItem>>(
    stream: LocalDbService().watchPendingItems(),
    initialData: LocalDbService().pendingItems,
    builder: (context, snapshot) => WellnessSheet(
      title: 'Waiting to sync',
      showClose: false,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            text: 'Retry sync',
            isLoading: _retrying,
            onPressed: _retrying ? null : _retry,
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
      children: [
        const Text('Saved on this phone. It uploads when you reconnect.'),
        const SizedBox(height: 16),
        for (final item in snapshot.data ?? <SyncItem>[])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: WellnessPanel(
              child: Row(
                children: [
                  Icon(switch (item.type) {
                    'mood_entry' => Icons.check_circle_outline_rounded,
                    'journal_entry' => Icons.article_outlined,
                    'safety_plan' => Icons.shield_outlined,
                    _ => Icons.cloud_upload_outlined,
                  }, color: wellnessAccentInk(context)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _label(item.type),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          '${_failureLabel(item.lastErrorCode) ?? (item.action == 'delete' ? 'Removal pending' : 'Waiting for a connection')}'
                          '${LocalDbService.syncDiagnosticsEnabled ? '\nOperation: ${item.id}\nType: ${item.type} · ${item.action}\nRetries: ${item.retryCount} · Error: ${item.lastErrorCode ?? 'none'}\nCreated: ${item.createdAt.toIso8601String()}\nNext retry: ${item.nextRetryAt?.toIso8601String() ?? 'ready'}' : ''}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (LocalDbService.syncDiagnosticsEnabled)
          TextButton(
            onPressed: () => Clipboard.setData(
              ClipboardData(text: jsonEncode(LocalDbService().syncDiagnostics)),
            ),
            child: const Text('Copy sync diagnostics (no saved content)'),
          ),
      ],
    ),
  );

  String? _failureLabel(String? code) => const {
    'session_expired': 'Log in again to upload this change.',
    'access_denied': 'This account cannot sync right now. Contact support.',
    'plan_required':
        'An eligible active plan is needed to sync this change. It remains saved on this device.',
    'connection': 'Waiting for a connection.',
    'server': 'Sync is temporarily unavailable.',
    'secure_connection':
        'Secure connection unavailable. Check for an app update.',
    'invalid_payload': 'This change needs review before it can sync.',
    'ownership_conflict': 'This change could not be linked to your account.',
    'dependency_missing': 'Waiting for its related record to sync.',
    'database': 'The server could not save this change. Retry later.',
    'unknown_type': 'This change requires an app update or support.',
    'unknown_action': 'This change requires an app update or support.',
  }[code];
}
