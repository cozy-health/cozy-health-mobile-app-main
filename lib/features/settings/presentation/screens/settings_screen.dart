import 'package:cozy_health/core/config/subscription_config.dart';
import '../../../../core/theme/app_spacing.dart';
import '../widgets/settings_profile_card.dart';
import 'about_screen.dart' show InstalledBuildLabel;
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/wellness_panel.dart';
import 'package:flutter/material.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/widgets/app_scaffold_padding.dart';
import '../../../auth/data/auth_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        title: Text(
          'Settings',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            pageGutter,
            0,
            pageGutter,
            AppScaffoldPadding.tabScrollBottom(context).bottom,
          ),
          child: CozyContentWidth(
            maxWidth: 560,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 24),
                const SettingsProfileCard(),
                const SizedBox(height: 24),
                _SettingsSection(
                  title: 'Safety and crisis',
                  children: [
                    _SettingsRow(
                      icon: Icons.favorite_outline,
                      label: 'Next of kin',
                      subtitle: 'Set up or contact someone you trust',
                      onTap: () => context.push(AppRouter.crisisContact),
                    ),
                    _SettingsRow(
                      icon: Icons.spa_outlined,
                      label: 'Support tools',
                      subtitle: 'Safety plan, breathing, grounding',
                      onTap: () => context.push(AppRouter.crisisHub),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                _SettingsSection(
                  title: 'Preferences',
                  children: [
                    _SettingsRow(
                      icon: Icons.notifications_none,
                      label: 'Notifications',
                      onTap: () =>
                          context.push(AppRouter.notificationPreferences),
                    ),
                    _SettingsRow(
                      icon: Icons.lock_outline,
                      label: 'Privacy',
                      onTap: () => context.push(AppRouter.privacySettings),
                    ),
                    _SettingsRow(
                      icon: Icons.palette_outlined,
                      label: 'Appearance',
                      onTap: () => context.push(AppRouter.appearanceSettings),
                    ),
                    _SettingsRow(
                      icon: Icons.accessibility_new,
                      label: 'Accessibility',
                      onTap: () =>
                          context.push(AppRouter.accessibilitySettings),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                _SettingsSection(
                  title: 'Account',
                  children: [
                    _SettingsRow(
                      icon: Icons.key_outlined,
                      label: 'Change password',
                      onTap: () => context.push(AppRouter.changePassword),
                    ),
                    _SettingsRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      onTap: () => context.push(AppRouter.emailSettings),
                    ),
                    _SettingsRow(
                      icon: Icons.security,
                      label: 'Sign-in protection',
                      onTap: () => context.push(AppRouter.signInProtection),
                    ),
                    _SettingsRow(
                      icon: Icons.devices,
                      label: 'Active sessions',
                      onTap: () => context.push(AppRouter.activeSessions),
                    ),
                    _SettingsRow(
                      icon: Icons.medical_services_outlined,
                      label: 'My provider',
                      subtitle: 'Manage your therapist connection',
                      onTap: () => context.push(AppRouter.provider),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                _SettingsSection(
                  title: 'Plans and challenges',
                  children: [
                    _SettingsRow(
                      icon: Icons.task_alt,
                      label: 'Cozy Challenges',
                      onTap: () => context.push(AppRouter.wellnessChallenges),
                    ),
                    if (SubscriptionConfig.enabled)
                      _SettingsRow(
                        icon: Icons.credit_card,
                        label: 'Subscription',
                        onTap: () => context.push(AppRouter.cancelSubscription),
                      ),
                  ],
                ),
                const SizedBox(height: 24),

                _SettingsSection(
                  title: 'Your data',
                  children: [
                    _SettingsRow(
                      icon: Icons.download_outlined,
                      label: 'Export your data',
                      onTap: () => context.push(AppRouter.dataExport),
                    ),
                    _SettingsRow(
                      icon: Icons.privacy_tip_outlined,
                      label: 'Privacy requests',
                      onTap: () => context.push(AppRouter.privacyRequests),
                    ),
                    if (LocalDbService.instance.activeUserId?.startsWith(
                          'guest_',
                        ) ==
                        false)
                      _SettingsRow(
                        icon: Icons.delete_outline,
                        label: 'Delete account',
                        emphasisColor: Theme.of(context).colorScheme.error,
                        onTap: () => context.push(AppRouter.accountDeletion),
                      ),
                  ],
                ),
                const SizedBox(height: 24),

                _SettingsSection(
                  title: 'Help and support',
                  children: [
                    _SettingsRow(
                      icon: Icons.help_outline,
                      label: 'Help & Support',
                      onTap: () => context.push(AppRouter.helpSupport),
                    ),
                    _SettingsRow(
                      icon: Icons.bug_report_outlined,
                      label: 'Report a problem',
                      onTap: () => context.push(AppRouter.reportProblem),
                    ),
                    _SettingsRow(
                      icon: Icons.lightbulb_outline,
                      label: 'Feedback',
                      onTap: () => context.push(AppRouter.feedback),
                    ),
                    _SettingsRow(
                      icon: Icons.card_giftcard,
                      label: 'Invite a friend',
                      onTap: () => context.push(AppRouter.referral),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                _SettingsSection(
                  title: 'About',
                  children: [
                    _SettingsRow(
                      icon: Icons.info_outline,
                      label: 'About Cozy Health',
                      onTap: () => context.push(AppRouter.about),
                    ),
                    _SettingsRow(
                      icon: Icons.description_outlined,
                      label: 'Legal',
                      onTap: () => context.push(AppRouter.legalHub),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                WellnessAction(
                  key: const ValueKey('settings-logout'),
                  label: 'Log out',
                  onPressed: () async {
                    final pending = LocalDbService().pendingItems.length;
                    final confirmed = await confirmWellnessAction(
                      context,
                      title: 'Log out?',
                      message: pending == 0
                          ? "You'll need to log in again."
                          : '$pending changes are saved securely on this device. They will upload only when you sign in to this account again.',
                      action: 'Log out',
                    );
                    if (!confirmed || !context.mounted) return;
                    try {
                      await AuthService().logout();
                    } catch (_) {
                      debugPrint('Logout error: details withheld.');
                    }
                    if (context.mounted) context.go(AppRouter.welcome);
                  },
                ),
                const SizedBox(height: 16),
                const InstalledBuildLabel(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dividerColor = Theme.of(context).dividerTheme.color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            title,
            style: AppTextStyles.body2.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
        ),
        Material(
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: MediaQuery.highContrastOf(context)
                ? BorderSide(color: colorScheme.outline)
                : BorderSide(color: colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          borderOnForeground: true,
          child: Column(
            children: List.generate(children.length, (index) {
              final isLast = index == children.length - 1;
              return Column(
                children: [
                  children[index],
                  if (!isLast)
                    Padding(
                      padding: const EdgeInsets.only(left: 56),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: dividerColor ?? colorScheme.outlineVariant,
                      ),
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color? emphasisColor;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.label,
    this.subtitle,
    this.emphasisColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = emphasisColor ?? Theme.of(context).colorScheme.onSurface;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: subtitle == null ? 56 : 72),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: emphasisColor ?? Theme.of(context).colorScheme.primary,
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: subtitle == null
                    ? Text(
                        label,
                        style: AppTextStyles.body1.copyWith(
                          color: color,
                          fontWeight: FontWeight.w400,
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: AppTextStyles.body1.copyWith(
                              color: color,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: AppTextStyles.body2.copyWith(
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? AppColors.textMutedDark
                                  : AppColors.textMutedLight,
                            ),
                          ),
                        ],
                      ),
              ),
              Icon(
                Icons.chevron_right,
                size: 20,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.textSubtleDark
                    : AppColors.textSubtleLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
