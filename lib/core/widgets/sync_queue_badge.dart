import 'wellness_panel.dart';
import 'package:intl/intl.dart';
import 'wellness_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'app_snackbar.dart';
import '../models/sync_item.dart';
import '../services/local_db_service.dart';
import 'mood_artwork.dart';
import '../models/mood_entry.dart';
import '../routing/app_router.dart';
import 'package:go_router/go_router.dart';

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
    builder: (context, snapshot) {
      final items = snapshot.data ?? <SyncItem>[];
      final stuck = items.where(_isStuck).toList();
      final mood = stuck
          .where((item) => item.type == 'mood_entry')
          .map((item) => _mood(item.recordId))
          .nonNulls
          .firstOrNull;
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final dark = theme.brightness == Brightness.dark;
      final danger = dark ? const Color(0xFFFF7B72) : colors.error;
      const rounded = RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
      );
      final label = theme.textTheme.labelLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      );
      return WellnessSheet(
        title: stuck.isEmpty
            ? 'Waiting to sync'
            : stuck.length == 1
            ? "1 change didn't upload"
            : "${stuck.length} changes didn't upload",
        showClose: false,
        footer: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                shape: rounded,
                textStyle: label,
              ),
              onPressed: _retrying ? null : _retry,
              child: _retrying
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Try again'),
            ),
            const SizedBox(height: 12),
            if (stuck.isEmpty)
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              )
            else
              Row(
                children: [
                  if (mood != null)
                    Expanded(
                      child: _small(
                        context,
                        icon: Icons.edit_outlined,
                        text: 'Open',
                        spoken: 'Open check-in',
                        color: colors.onSurface,
                        onPressed: () {
                          final router = GoRouter.of(context);
                          Navigator.of(context).pop();
                          router.push(AppRouter.moodDetail, extra: mood);
                        },
                      ),
                    ),
                  if (mood != null && stuck.length == 1)
                    const SizedBox(width: 12),
                  if (stuck.length == 1)
                    Expanded(
                      child: _small(
                        context,
                        icon: Icons.delete_outline_rounded,
                        text: 'Discard',
                        spoken: 'Discard this change',
                        color: danger,
                        onPressed: _retrying
                            ? null
                            : () => _discard(stuck.first),
                      ),
                    ),
                ],
              ),
          ],
        ),
        children: [
          Text(
            stuck.isEmpty
                ? 'Saved on this phone. It uploads when you reconnect.'
                : 'It is still saved on this phone. Nothing is lost.',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontSize: 15,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          for (final item in items)
            _card(context, item, stuck.length > 1 && _isStuck(item), danger),
        ],
      );
    },
  );

  /// One of the two quieter choices under "Try again".
  Widget _small(
    BuildContext context, {
    required IconData icon,
    required String text,
    required String spoken,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    final theme = Theme.of(context);
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: color,
        backgroundColor: theme.brightness == Brightness.dark
            ? const Color(0xFF222426)
            : null,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        textStyle: theme.textTheme.labelLarge?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(text, semanticsLabel: spoken),
    );
  }

  Widget _card(
    BuildContext context,
    SyncItem item,
    bool discardable,
    Color danger,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final mood = item.type == 'mood_entry' ? _mood(item.recordId) : null;
    final soft = theme.textTheme.bodyMedium?.copyWith(
      fontSize: 13,
      height: 1.45,
      color: colors.onSurfaceVariant,
    );
    final card = Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF222426) : colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (mood != null)
                MoodArtwork(mood: mood.mood, size: 44)
              else
                Icon(
                  switch (item.type) {
                    'journal_entry' => Icons.article_outlined,
                    'safety_plan' => Icons.shield_outlined,
                    _ => Icons.cloud_upload_outlined,
                  },
                  size: 28,
                  color: wellnessAccentInk(context),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mood == null
                          ? _label(item.type)
                          : '${mood.displayFeeling} check-in',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(_when(mood?.createdAt ?? item.createdAt), style: soft),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: colors.outlineVariant),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _isStuck(item) ? Icons.error_outline : Icons.schedule_rounded,
                size: 18,
                color: _isStuck(item)
                    ? (dark ? const Color(0xFFFFB454) : const Color(0xFF9A5B00))
                    : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _failureLabel(item.lastErrorCode) ??
                      (item.action == 'delete'
                          ? 'Removal pending'
                          : 'Waiting for a connection'),
                  style: soft,
                ),
              ),
            ],
          ),
          if (discardable)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(foregroundColor: danger),
                onPressed: _retrying ? null : () => _discard(item),
                child: const Text('Discard'),
              ),
            ),
        ],
      ),
    );
    if (!LocalDbService.syncDiagnosticsEnabled) return card;
    // Test builds: hold a card to copy the details, without showing them.
    return GestureDetector(
      onLongPress: () => Clipboard.setData(
        ClipboardData(text: jsonEncode(LocalDbService().syncDiagnostics)),
      ),
      child: card,
    );
  }

  static String _when(DateTime date) {
    final local = date.toLocal();
    final now = DateTime.now();
    final today =
        local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    return '${today ? 'Today' : DateFormat('d MMMM').format(local)}, '
        '${DateFormat.jm().format(local)}';
  }

  /// Waiting for a network is normal; a refusal needs the person.
  static bool _isStuck(SyncItem item) => !const {
    null,
    'connection',
    'server',
    'dependency_missing',
  }.contains(item.lastErrorCode);

  static MoodEntry? _mood(String id) {
    final local = LocalDbService();
    if (!local.isBoxOpen(LocalDbService.moodBoxName)) return null;
    return local.moodBox.values.where((entry) => entry.id == id).firstOrNull;
  }

  Future<void> _discard(SyncItem item) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Discard this change?'),
        content: const Text(
          "It won't be uploaded. The copy on this phone stays.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (sure != true) return;
    await LocalDbService().discardPendingChange(item.id);
    if (mounted && LocalDbService().pendingItems.isEmpty) {
      Navigator.of(context).pop();
    }
  }

  String? _failureLabel(String? code) => const {
    'session_expired': 'Log in again to upload this change.',
    'access_denied': 'This account cannot sync right now. Contact support.',
    'plan_required':
        'An eligible active plan is needed to sync this change. It remains saved on this device.',
    'connection': 'Waiting for a connection.',
    'server': 'Sync is temporarily unavailable.',
    'secure_connection':
        'Secure connection unavailable. Check for an app update.',
    'invalid_payload':
        "The server didn't accept this edit. Try again, or open it and save it once more.",
    'ownership_conflict': 'This change could not be linked to your account.',
    'dependency_missing': 'Waiting for its related record to sync.',
    'database': 'The server could not save this change. Retry later.',
    'unknown_type': 'This change requires an app update or support.',
    'unknown_action': 'This change requires an app update or support.',
  }[code];
}
