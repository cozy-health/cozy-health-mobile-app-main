import '../../../../core/widgets/state_art.dart';
import '../../../../core/widgets/blocking_layout.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/app_notification.dart';
import '../../../../core/routing/app_router.dart';
import '../../data/notification_repository.dart';
import '../../../../core/widgets/wellness_panel.dart';

class NotificationDetailScreen extends StatelessWidget {
  const NotificationDetailScreen({super.key, this.notification});
  final AppNotification? notification;

  @override
  Widget build(BuildContext context) {
    final item = notification;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification'),
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRouter.notifications),
        ),
      ),
      body: item == null
          ? const _NotificationGone()
          : StreamBuilder<List<AppNotification>>(
              stream: NotificationRepository().watchNotifications(),
              initialData: NotificationRepository().currentEntries(),
              builder: (context, snapshot) {
                final current = (snapshot.data ?? [])
                    .where((row) => row.id == item.id)
                    .firstOrNull;
                if (current == null) {
                  return const _NotificationGone();
                }
                final theme = Theme.of(context);
                final destination = switch (current.type) {
                  'support' => AppRouter.supportInbox,
                  'reply' || 'like' => AppRouter.communityHub,
                  'community_moderation' => '/community/moderation',
                  'quiz_share' => '/quiz-shared',
                  'crisis' => AppRouter.crisisContact,
                  'journal' => AppRouter.journal,
                  _ => AppRouter.moodHistory,
                };
                if (!current.read) {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => NotificationRepository().markAsRead(current.id),
                  );
                }
                final icon = switch (current.type) {
                  'support' => Icons.help_outline,
                  'reply' || 'like' || 'comment' => Icons.chat_bubble_outline,
                  'quiz_share' => Icons.format_list_bulleted,
                  _ => Icons.notifications_none,
                };
                return SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(pageGutter),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    radius: 56,
                                    backgroundColor: theme.colorScheme.primary
                                        .withValues(alpha: .12),
                                    child: Icon(
                                      icon,
                                      size: 44,
                                      color: wellnessAccentInk(context),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    current.title,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.headlineMedium,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    current.body,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    MaterialLocalizations.of(
                                      context,
                                    ).formatMediumDate(
                                      current.createdAt.toLocal(),
                                    ),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(60),
                          ),
                          onPressed: () => context.push(destination),
                          child: Text(
                            current.type == 'quiz_share'
                                ? 'View result'
                                : 'View related activity',
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            foregroundColor: theme.colorScheme.onSurfaceVariant,
                          ),
                          onPressed: () async {
                            await NotificationRepository().deleteNotification(
                              current.id,
                            );
                            if (!context.mounted) return;
                            context.canPop()
                                ? context.pop()
                                : context.go(AppRouter.notifications);
                          },
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _NotificationGone extends StatelessWidget {
  const _NotificationGone();
  @override
  Widget build(BuildContext context) => BlockingLayout(
    art: const StateArt(icon: Icons.notifications_none),
    title: 'This notification is no longer available.',
    actions: [
      AppButton(
        text: 'Back to notifications',
        onPressed: () => context.canPop()
            ? context.pop()
            : context.go(AppRouter.notifications),
      ),
    ],
  );
}
