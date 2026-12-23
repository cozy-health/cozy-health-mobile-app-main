import 'package:flutter/material.dart';
import '../../../../core/widgets/wellness_panel.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/app_notification.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/cozy_toolbar_symbol.dart';
import '../../data/notification_repository.dart';

/// Home and Community share the same account-scoped inbox and unread state.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, this.notifications});
  final Stream<List<AppNotification>>? notifications;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<AppNotification>>(
    stream: notifications ?? NotificationRepository().watchNotifications(),
    builder: (context, snapshot) {
      final unread = (snapshot.data ?? []).where((n) => !n.read).length;
      return Tooltip(
        message: unread == 0
            ? 'Notifications'
            : 'Notifications: $unread unread',
        excludeFromSemantics: true,
        child: AppPressable(
          key: const ValueKey('notification-bell'),
          label: unread == 0
              ? 'Notifications'
              : 'Notifications, $unread unread',
          onPressed: () => context.push(AppRouter.notifications),
          child: Container(
            width: context.cozyColors.wellness.touch,
            height: context.cozyColors.wellness.touch,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Center(
              child: SizedBox(
                width: 30,
                height: 30,
                child: Stack(
                  children: [
                    if (Theme.of(context).platform == TargetPlatform.iOS)
                      const Center(
                        child: CozyToolbarSymbol(
                          name: 'bell',
                          fallback: Icons.notifications_none_rounded,
                        ),
                      )
                    else
                      SvgPicture.asset(
                        'assets/svg/home_notification_bell.svg',
                        width: 30,
                        height: 30,
                        colorFilter: ColorFilter.mode(
                          wellnessAccentInk(context),
                          BlendMode.srcIn,
                        ),
                        excludeFromSemantics: true,
                      ),
                    if (unread > 0)
                      const Positioned(
                        left: 16,
                        top: 4,
                        child: DecoratedBox(
                          key: ValueKey('notification-unread-dot'),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox(width: 8, height: 8),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
