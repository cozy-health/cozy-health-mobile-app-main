import 'package:cozy_health/core/config/subscription_config.dart';
import '../../../../core/widgets/safety_help_action.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/app_button.dart';
import '../widgets/next_of_kin_panel.dart';
import '../../data/next_of_kin_repository.dart';
import 'package:cozy_health/core/widgets/app_scroll_body.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:cozy_health/core/widgets/security_blur.dart';
import '../../../../core/services/crash_reporting.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/models/safety_plan.dart';
import '../../services/crisis_detector.dart';
import '../../services/crisis_launcher.dart';
import '../../services/safety_plan_storage.dart';

const CrisisLauncher _crisisLauncher = CrisisLauncher();
bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _crisisBg(BuildContext context) =>
    _isDark(context) ? AppColors.crisisBgDark : AppColors.crisisBg;

Color _crisisSurface(BuildContext context) =>
    _isDark(context) ? AppColors.crisisSurfaceDark : AppColors.crisisSurface;

Color _crisisSubtle(BuildContext context) =>
    _isDark(context) ? AppColors.crisisSubtleDark : AppColors.crisisSubtle;

class CrisisShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final bool showBack, duoNavigation;

  /// Shows a close button in the back button's place.
  final VoidCallback? onClose;

  const CrisisShell({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(24, 16, 24, 24),
    this.showBack = true,
    this.onClose,
    this.duoNavigation = false,
    this.step,
    this.steps,
  });

  /// Zero-based position in a guided set, drawn as bars under the back button.
  final int? step, steps;

  @override
  Widget build(BuildContext context) {
    final side =
        duoNavigation &&
        CozyDuoLayout.sideControls(context, MediaQuery.sizeOf(context));
    final body = CozyContentWidth(
      maxWidth: 600,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!side || trailing != null || onClose != null)
                Row(
                  children: [
                    if ((showBack || onClose != null) && !side)
                      IconButton.outlined(
                        tooltip: onClose == null ? 'Back' : 'Close',
                        onPressed: onClose ?? () => context.pop(),
                        icon: Icon(
                          onClose == null ? Icons.arrow_back : Icons.close,
                        ),
                        color: Theme.of(context).colorScheme.onSurface,
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                      )
                    else
                      const SizedBox(width: 48, height: 48),
                    const Spacer(),
                    if (trailing != null)
                      Flexible(
                        flex: 2,
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: trailing!,
                        ),
                      ),
                  ],
                ),
              SizedBox(height: side ? 16 : 20),
              if (steps != null) ...[
                Semantics(
                  label: 'Step ${step! + 1} of $steps',
                  child: Row(
                    spacing: 6,
                    children: [
                      for (var i = 0; i < steps!; i++)
                        Expanded(
                          child: Container(
                            height: 5,
                            decoration: BoxDecoration(
                              color: i <= step!
                                  ? AppColors.crisisPrimary
                                  : Theme.of(
                                      context,
                                    ).colorScheme.outlineVariant,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Text(
                title,
                style: CrisisText.h1.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 12),
                Text(
                  subtitle!,
                  style: CrisisText.bodyMuted.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              ...children,
            ],
          ),
        ),
      ),
    );
    if (side) {
      return CozyDuoPage(
        backgroundColor: _crisisBg(context),
        toolbar: AppBar(
          backgroundColor: _crisisBg(context),
          automaticallyImplyLeading: false,
          leading: showBack ? BackButton(onPressed: () => context.pop()) : null,
        ),
        body: body,
      );
    }
    return Scaffold(backgroundColor: _crisisBg(context), body: body);
  }
}

/// "1 of 6" and a way to help now, top right on every guided step.
class _StepHelp extends StatelessWidget {
  const _StepHelp({required this.step, required this.steps});
  final int step, steps;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.end,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      Text(
        '$step of $steps',
        style: CrisisText.caption.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      TextButton(
        onPressed: () => context.push(AppRouter.crisisHub),
        child: const Text('Help'),
      ),
    ],
  );
}

class CrisisText {
  static TextStyle get h1 => AppTextStyles.heading1.copyWith(
    color: AppColors.crisisText,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.18,
  );

  static TextStyle get h2 => AppTextStyles.heading2.copyWith(
    color: AppColors.crisisText,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.22,
  );

  static TextStyle get body => AppTextStyles.body1.copyWith(
    color: AppColors.crisisText,
    fontSize: 18,
    height: 1.45,
  );

  static TextStyle get bodyMuted => body.copyWith(
    color: AppColors.crisisTextMuted,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get caption => AppTextStyles.body2.copyWith(
    color: AppColors.crisisTextMuted,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  static TextStyle get button => AppTextStyles.buttonText.copyWith(
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );
}

class CrisisButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final bool textOnly;
  final Color color;

  const CrisisButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.textOnly = false,
    this.color = AppColors.crisisPrimary,
  });

  @override
  Widget build(BuildContext context) {
    if (textOnly) {
      return SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(minimumSize: const Size(48, 52)),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: CrisisText.body.copyWith(
              color: wellnessAccentInk(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    final filledInk = AppColors.white;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 64),
      child: outlined
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color.withValues(alpha: 0.55)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                label,
                style: CrisisText.button.copyWith(color: color),
              ),
            )
          : ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: color,
                foregroundColor: filledInk,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                label,
                style: CrisisText.button.copyWith(color: filledInk),
              ),
            ),
    );
  }
}

class CrisisActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String action;
  final VoidCallback onTap;
  final bool primary;
  final bool danger;

  const CrisisActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onTap,
    this.primary = false,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = primary
        ? AppColors.crisisPrimary
        : danger
        ? AppSurface.tint(
            context,
            AppColors.crisisDanger.withValues(alpha: 0.1),
          )
        : Theme.of(context).colorScheme.surface;
    final fg = primary
        ? AppColors.white
        : Theme.of(context).colorScheme.onSurface;
    final border = primary
        ? Colors.transparent
        : danger
        ? AppColors.crisisDanger.withValues(alpha: 0.3)
        : Theme.of(context).colorScheme.outline;

    return Semantics(
      button: true,
      label: '$title. $subtitle. $action.',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          AppHaptics.medium();
          onTap();
        },
        child: Container(
          constraints: BoxConstraints(minHeight: primary ? 88 : 76),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.fromBorderSide(
              AppSurface.side(context, color: border),
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: primary ? AppColors.white : AppColors.crisisPrimary,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: CrisisText.body.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: CrisisText.caption.copyWith(
                        color: primary
                            ? fg
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                Icons.chevron_right,
                color: primary ? AppColors.white : AppColors.crisisPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CrisisResourcesHubScreen extends StatelessWidget {
  const CrisisResourcesHubScreen({super.key});

  // Public help must remain available when a private account session ends.
  @override
  Widget build(BuildContext context) => _buildProtected(context);

  Widget _buildProtected(BuildContext context) {
    return CrisisShell(
      title: "You're not alone",
      subtitle: 'Here are people who can help right now.',
      showBack: false,
      onClose: () => context.go(AppRouter.home),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            'If you are in immediate danger, contact your local emergency services.',
            style: CrisisText.body.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const AddTrustedContact(),
        CrisisActionCard(
          icon: Icons.person_outline,
          title: 'Reach someone you trust',
          subtitle: 'Contact someone for support',
          action: 'Open',
          primary: true,
          onTap: () => NextOfKinPanel.reachSomeone(context),
        ),
        const SizedBox(height: 20),
        _DividerLabel(label: 'More support'),
        const SizedBox(height: 10),
        _SupportRow(
          icon: Icons.assignment_outlined,
          title: 'My safety plan',
          subtitle: 'View or create your plan',
          onTap: () => context.push(AppRouter.safetyPlan),
        ),
        _SupportRow(
          icon: Icons.spa_outlined,
          title: 'Grounding exercise',
          subtitle: '5-4-3-2-1',
          onTap: () => context.push(AppRouter.grounding),
        ),
        _SupportRow(
          icon: Icons.air,
          title: 'Breathing exercise',
          subtitle: '4-7-8',
          onTap: () => context.push(AppRouter.breathing),
        ),
        _SupportRow(
          icon: Icons.local_hospital_outlined,
          title: 'Find professional help',
          subtitle: 'Licensed support options',
          onTap: () => context.push(AppRouter.professionalHelp),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Cozy is not an emergency service.',
            textAlign: TextAlign.center,
            style: CrisisText.caption.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            "Contacting your next of kin does not dispatch emergency assistance. This app is not a substitute for professional care.",
            textAlign: TextAlign.center,
            style: CrisisText.caption.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _SupportRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SupportRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        label: '$title. $subtitle.',
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            AppHaptics.medium();
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 66),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.fromBorderSide(
                AppSurface.side(context, color: colors.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _crisisSubtle(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 22, color: AppColors.crisisPrimary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: CrisisText.body.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: CrisisText.caption.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DividerLabel extends StatelessWidget {
  final String label;

  const _DividerLabel({required this.label});

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: CrisisText.caption.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    ),
  );
}

void showCrisisCallSheet(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String number,
  bool danger = false,
}) {
  final parentContext = context;
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(),
    builder: (context) {
      return Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        decoration: BoxDecoration(
          border: AppSurface.border(context),
          color: Theme.of(context).bottomSheetTheme.backgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: CrisisText.h2.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: CrisisText.bodyMuted.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              CrisisButton(
                label: 'Call',
                color: danger
                    ? AppColors.crisisDanger
                    : AppColors.crisisPrimary,
                onPressed: () async {
                  Navigator.pop(context);
                  final result = await _crisisLauncher.callPhone(number);
                  if (result != LaunchResult.success && parentContext.mounted) {
                    showLaunchFailureSheet(
                      parentContext,
                      result: result,
                      value: number,
                      retry: () => _crisisLauncher.callPhone(number),
                    );
                  }
                },
              ),
              const SizedBox(height: 12),
              CrisisButton(
                label: 'Cancel',
                textOnly: true,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      );
    },
  );
}

void showLaunchFailureSheet(
  BuildContext context, {
  required LaunchResult result,
  required String value,
  required Future<LaunchResult> Function() retry,
}) {
  final headline = switch (result) {
    LaunchResult.noApp => "We couldn't open your dialer.",
    LaunchResult.invalidNumber => "That number doesn't look right.",
    LaunchResult.unknown => 'Something went wrong.',
    LaunchResult.success => 'Opened.',
  };
  final subtext = switch (result) {
    LaunchResult.invalidNumber => 'Try updating it in settings.',
    LaunchResult.unknown => 'Here is the number. You can also copy it:',
    _ => "Here's the number:",
  };

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(),
    builder: (sheetContext) {
      return Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        decoration: BoxDecoration(
          border: AppSurface.border(context),
          color: Theme.of(context).bottomSheetTheme.backgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                headline,
                textAlign: TextAlign.center,
                style: CrisisText.h2.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                subtext,
                textAlign: TextAlign.center,
                style: CrisisText.bodyMuted.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              SelectableText(
                value,
                textAlign: TextAlign.center,
                style: CrisisText.h1
                    .copyWith(color: Theme.of(context).colorScheme.onSurface)
                    .copyWith(color: AppColors.crisisPrimary),
              ),
              const SizedBox(height: 24),
              CrisisButton(
                label: 'Copy number',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: value));
                  AppHaptics.medium();
                  Navigator.pop(sheetContext);
                  _showSupportSnack(context, 'Copied');
                },
              ),
              const SizedBox(height: 12),
              CrisisButton(
                label: 'Try again',
                outlined: true,
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  final retryResult = await retry();
                  if (retryResult != LaunchResult.success && context.mounted) {
                    showLaunchFailureSheet(
                      context,
                      result: retryResult,
                      value: value,
                      retry: retry,
                    );
                  }
                },
              ),
              const SizedBox(height: 12),
              CrisisButton(
                label: 'Close',
                textOnly: true,
                onPressed: () => Navigator.pop(sheetContext),
              ),
            ],
          ),
        ),
      );
    },
  );
}

void _showSupportSnack(BuildContext context, String message) {
  AppSnackbar.show(
    context,
    AppSnackbar.fromLegacy(
      content: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.onInverseSurface),
      ),
      behavior: SnackBarBehavior.floating,
      backgroundColor: Theme.of(context).colorScheme.inverseSurface,
    ),
  );
}

class CrisisDetectionOverlayScreen extends StatelessWidget {
  const CrisisDetectionOverlayScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      SecurityBlur(child: _buildProtected(context));

  Widget _buildProtected(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(
        context,
      ).colorScheme.scrim.withValues(alpha: 0.45),
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            decoration: BoxDecoration(
              border: AppSurface.border(context),
              color: _crisisSurface(context),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: AppScrollBody(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: EdgeInsets.zero,
                          child: Text(
                            textAlign: TextAlign.center,
                            "It sounds like you're going through a lot",
                            style: CrisisText.h2.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "You don't have to carry this alone. We're here with you.",
                          textAlign: TextAlign.center,
                          style: CrisisText.bodyMuted.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),
                        const AddTrustedContact(),
                        CrisisButton(
                          label: 'Reach someone you trust',
                          onPressed: () => NextOfKinPanel.reachSomeone(context),
                        ),
                        const SizedBox(height: 12),
                        CrisisButton(
                          label: 'Try a grounding exercise',
                          outlined: true,
                          onPressed: () => context.push(AppRouter.grounding),
                        ),
                        const SizedBox(height: 12),
                        _CrisisDismissButton(
                          label: "I'm okay right now",
                          onPressed: () => context.pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showCrisisSupportOverlay(
  BuildContext context, {
  CrisisSignal signal = CrisisSignal.hard,
}) {
  final isSoft = signal == CrisisSignal.soft;

  return CrashReporting.privateOverlay(
    () => showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          shape: const RoundedRectangleBorder(),
          insetPadding: EdgeInsets.zero,
          alignment: Alignment.bottomCenter,
          child: Container(
            decoration: BoxDecoration(
              border: AppSurface.border(context),
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: EdgeInsets.zero,
                        child: Text(
                          textAlign: TextAlign.center,
                          isSoft
                              ? 'That sounds heavy.'
                              : "It sounds like you're going through a lot",
                          style: CrisisText.h2.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isSoft
                            ? 'Want to talk to someone, or try a grounding exercise?'
                            : "You don't have to carry this alone. We're here with you.",
                        textAlign: TextAlign.center,
                        style: CrisisText.bodyMuted.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      AddTrustedContact(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          context.push('${AppRouter.crisisContact}?add=true');
                        },
                      ),
                      CrisisButton(
                        label: 'Reach someone you trust',
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          NextOfKinPanel.reachSomeone(context);
                        },
                      ),
                      const SizedBox(height: 12),
                      CrisisButton(
                        label: isSoft
                            ? 'Try grounding'
                            : 'Try a grounding exercise',
                        outlined: true,
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          context.push(AppRouter.grounding);
                        },
                      ),
                      const SizedBox(height: 12),
                      _CrisisDismissButton(
                        label: isSoft ? "I'm okay" : "I'm okay right now",
                        onPressed: () => Navigator.pop(dialogContext),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _CrisisDismissButton extends StatelessWidget {
  const _CrisisDismissButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: TextButton(
        onPressed: onPressed,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class EmergencyContactScreen extends StatelessWidget {
  const EmergencyContactScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const SecurityBlur(child: NextOfKinPanel());
}

class SafetyPlanScreen extends StatefulWidget {
  const SafetyPlanScreen({super.key});

  @override
  State<SafetyPlanScreen> createState() => _SafetyPlanScreenState();
}

class _SafetyPlanScreenState extends State<SafetyPlanScreen>
    with WidgetsBindingObserver {
  final SafetyPlanStorage _storage = SafetyPlanStorage();
  int _step = 0;
  final Set<String> _selected = {};
  bool _done = false;
  bool _loaded = false;
  SafetyPlan _plan = SafetyPlan.empty();
  Map<String, String>? _nextOfKin;
  List<Map<String, String>> _existingPeople = [];
  List<Map<String, String>> _existingProfessionals = [];

  static const _titles = [
    'What tells you\na hard moment\nis coming?',
    'What helps you\nfeel a little\nsteadier?',
    'What can take\nyour mind off\nthings?',
    'Who can you\nreach out to?',
    'Who supports\nyour care?',
    'How can your\nspace feel safer?',
  ];
  static const _subtitles = [
    'These are your early warning signs. Knowing them helps you prepare.',
    'Choose things that have helped before, even a little.',
    'Small distractions can give your mind room to breathe.',
    'These are people who care about you.',
    'Add professional support if you have it. This step is optional.',
    'Choose ways to reduce risk around you.',
  ];
  static const _options = [
    [
      'Feeling isolated',
      "Can't sleep",
      'Racing thoughts',
      'Withdrawing from people',
      'Feeling hopeless',
    ],
    [
      'Deep breathing',
      'Going for a walk',
      'Listening to music',
      'Taking a shower',
      'Journaling',
      'Calling a friend',
      'Making tea',
    ],
    [
      'Watching a comfort show',
      'Reading',
      'Cleaning',
      'Cooking',
      'Drawing',
      'Playing a game',
      'Going outside',
    ],
    ['My next of kin'],
    [
      'Therapist',
      'Psychiatrist',
      'Primary care doctor',
      'Other professional support',
    ],
    [
      'Remove or lock away medications',
      'Remove or lock away sharp objects',
      'Ask someone to hold onto items',
      'Avoid alcohol and drugs',
      'Stay with someone',
    ],
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadDraft();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _storage.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _loaded && !_done) {
      _saveCurrentStep();
    }
  }

  Future<void> _loadDraft() async {
    final contact = await NextOfKinRepository().load().catchError(
      (Object _) => null,
    );
    _nextOfKin = contact == null
        ? null
        : {
            'name': contact.name,
            'phone': contact.phone,
            'relation': contact.relationship,
          };
    final saved = await _storage.load();
    if (!mounted) return;
    if (saved == null) {
      setState(() => _loaded = true);
      return;
    }

    setState(() {
      _plan = saved;
      _existingPeople = saved.peopleToCall ?? [];
      _existingProfessionals = saved.professionals ?? [];
      _step = saved.isComplete ? 0 : saved.currentStep.clamp(0, 5);
      _selected
        ..clear()
        ..addAll(_keysForStep(0, saved.warningSigns ?? []))
        ..addAll(_keysForStep(1, saved.copingStrategies ?? []))
        ..addAll(_keysForStep(2, saved.distractions ?? []))
        ..addAll(
          _keysForStep(
            3,
            (saved.peopleToCall ?? []).map((item) => item['name']!),
          ),
        )
        ..addAll(
          _keysForStep(
            4,
            (saved.professionals ?? []).map((item) => item['name']!),
          ),
        )
        ..addAll(_keysForStep(5, saved.environmentSteps ?? []));
      if (_nextOfKin != null &&
          _existingPeople.any(
            (person) => person['phone'] == _nextOfKin!['phone'],
          )) {
        _selected.add('3:My next of kin');
      }
      _loaded = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !saved.isComplete) {
        _showResumeDraftSheet(saved.currentStep);
      }
    });
  }

  Iterable<String> _keysForStep(int step, Iterable<String> values) {
    return values.map((value) => '$step:$value');
  }

  Future<void> _saveCurrentStep({bool complete = false}) async {
    final values = _options.asMap().map((index, options) {
      return MapEntry(
        index,
        options
            .where((option) => _selected.contains('$index:$option'))
            .toList(),
      );
    });

    final nextPlan = _plan.copyWith(
      warningSigns: values[0],
      copingStrategies: values[1],
      distractions: values[2],
      peopleToCall: [
        ..._existingPeople.where(
          (person) =>
              _nextOfKin == null || person['phone'] != _nextOfKin!['phone'],
        ),
        if ((values[3] ?? []).contains('My next of kin') &&
            _nextOfKin != null &&
            _nextOfKin!['phone']!.isNotEmpty)
          _nextOfKin!,
      ],
      professionals: [
        ..._existingProfessionals.where(
          (person) => !_options[4].contains(person['name']),
        ),
        ...(values[4] ?? const []).map(
          (name) => _existingProfessionals.firstWhere(
            (person) => person['name'] == name,
            orElse: () => {'name': name, 'role': name, 'phone': ''},
          ),
        ),
      ],
      environmentSteps: values[5],
      currentStep: complete ? 5 : (_step + 1).clamp(0, 5),
      isComplete: complete,
      lastUpdatedAt: DateTime.now(),
    );
    setState(() => _plan = nextPlan);
    await _storage.save(nextPlan);
  }

  void _showResumeDraftSheet(int currentStep) {
    showWellnessDialog<bool>(
      context: context,
      builder: (context) => WellnessSheet(
        title: 'Continue your safety plan?',
        showClose: false,
        children: [
          Text('You left off at Step ${currentStep + 1} of 6.'),
          const SizedBox(height: 20),
          AppButton(text: 'Continue', onPressed: () => Navigator.pop(context)),
          const SizedBox(height: 10),
          AppButton(
            text: 'Start over',
            role: AppButtonRole.secondary,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    ).then((restart) {
      if (restart == true && mounted) _confirmStartOver();
    });
  }

  Future<void> _confirmStartOver() async {
    final restart = await showWellnessDialog<bool>(
      context: context,
      builder: (context) => WellnessSheet(
        title: 'Start over?',
        showClose: false,
        children: [
          const Text('This will clear your current safety plan draft.'),
          const SizedBox(height: 20),
          AppButton(
            text: 'Start over',
            role: AppButtonRole.destructive,
            onPressed: () => Navigator.pop(context, true),
          ),
          const SizedBox(height: 8),
          WellnessAction(
            label: 'Cancel',
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
    if (restart != true || !mounted) return;
    await _storage.clear();
    if (!mounted) return;
    setState(() {
      _plan = SafetyPlan.empty();
      _existingPeople = [];
      _existingProfessionals = [];
      _selected.clear();
      _step = 0;
    });
  }

  @override
  Widget build(BuildContext context) =>
      SecurityBlur(child: _buildProtected(context));

  Widget _buildProtected(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        backgroundColor: _crisisBg(context),
        body: const Center(child: ScreenSkeleton()),
      );
    }

    if (_done) {
      return CrisisShell(
        title: 'Your safety\nplan is ready.',
        subtitle: 'You can view it anytime from the home screen or settings.',
        children: [
          const Center(
            child: Icon(
              Icons.check_circle,
              color: AppColors.crisisSafe,
              size: 88,
            ),
          ),
          const SizedBox(height: 40),
          CrisisButton(
            label: 'View My Plan',
            onPressed: () => context.push(AppRouter.safetyPlanView),
          ),
          const SizedBox(height: 12),
          CrisisButton(
            label: 'Back to Home',
            outlined: true,
            onPressed: () => context.go(AppRouter.home),
          ),
        ],
      );
    }

    return CrisisShell(
      title: _titles[_step],
      subtitle: _subtitles[_step],
      step: _step,
      steps: 6,
      trailing: _StepHelp(step: _step + 1, steps: 6),
      children: [
        if (_step == 3 && _nextOfKin == null)
          TextButton(
            onPressed: () async {
              await context.push(AppRouter.crisisContact);
              final contact = await NextOfKinRepository().load();
              if (!mounted) return;
              setState(() {
                _nextOfKin = contact == null
                    ? null
                    : {
                        'name': contact.name,
                        'phone': contact.phone,
                        'relation': contact.relationship,
                      };
              });
            },
            child: const Text('Set up next of kin'),
          ),
        if (_step == 3 && _nextOfKin != null)
          Text('${_nextOfKin!['name']} · ${_nextOfKin!['phone']}'),
        ...(_step == 3 && _nextOfKin == null ? <String>[] : _options[_step])
            .map((option) {
              final selected = _selected.contains('$_step:$option');
              return Padding(
                padding: EdgeInsets.zero,
                child: _PlanChip(
                  label: option,
                  selected: selected,
                  onTap: () => setState(() {
                    final key = '$_step:$option';
                    selected ? _selected.remove(key) : _selected.add(key);
                  }),
                ),
              );
            }),
        AppButton(
          text: _step == 5 ? 'Finish plan' : 'Continue',
          onPressed: () async {
            await _saveCurrentStep(complete: _step == 5);
            if (!mounted) return;
            setState(() {
              if (_step == 5) {
                _done = true;
              } else {
                _step++;
              }
            });
          },
        ),
        const SizedBox(height: 12),
        Center(
          child: WellnessAction(
            label: 'Save and finish later',
            onPressed: () async {
              await _saveCurrentStep();
              if (!context.mounted) return;
              _showSupportSnack(context, 'Safety plan draft saved.');
              context.pop();
            },
          ),
        ),
        CrisisButton(
          label: 'Reach someone you trust',
          textOnly: true,
          onPressed: () => NextOfKinPanel.reachSomeone(context),
        ),
        if (_step != 3) const AddTrustedContact(),
      ],
    );
  }
}

class _PlanChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PlanChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.single = false,
  });

  /// One choice only: a round mark and a taller card.
  final bool single;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? _crisisSubtle(context) : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? AppColors.crisisPrimary : colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: single
            ? Semantics(
                inMutuallyExclusiveGroup: true,
                checked: selected,
                child: ListTile(
                  minTileHeight: 82,
                  onTap: onTap,
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? colors.primary : colors.outline,
                  ),
                  title: Text(label),
                ),
              )
            : CheckboxListTile(
                value: selected,
                onChanged: (_) => onTap(),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(label),
              ),
      ),
    );
  }
}

class SafetyPlanViewScreen extends StatelessWidget {
  const SafetyPlanViewScreen({super.key});
  @override
  Widget build(BuildContext context) => const PersistedSafetyPlanViewScreen();
}

class PersistedSafetyPlanViewScreen extends StatelessWidget {
  const PersistedSafetyPlanViewScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      SecurityBlur(child: _buildProtected(context));

  Widget _buildProtected(BuildContext context) {
    return FutureBuilder<SafetyPlan?>(
      future: SafetyPlanStorage().load(),
      builder: (context, snapshot) {
        final plan = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            backgroundColor: _crisisBg(context),
            body: const Center(child: ScreenSkeleton()),
          );
        }

        if (plan == null) {
          return CrisisShell(
            title: 'Safety plan',
            children: [
              EmptyState(
                title: "Create a safety plan that's just for you.",
                primaryCtaLabel: 'Create my plan',
                onPrimaryCta: () => context.push(AppRouter.safetyPlan),
              ),
            ],
          );
        }
        final sections = {
          'My warning signs': plan.warningSigns,
          'What helps me': plan.copingStrategies,
          'Distractions': plan.distractions,
          'People I can call': (plan.peopleToCall ?? [])
              .map((item) => '${item['name']} (${item['relation']})')
              .toList(),
          'Professionals': (plan.professionals ?? [])
              .map((item) => '${item['name']} (${item['role']})')
              .toList(),
          'Making my space safe': plan.environmentSteps,
        };

        return CrisisShell(
          title: 'My safety plan',
          subtitle: 'Last updated ${_formatPlanDate(plan.lastUpdatedAt)}',
          trailing: TextButton(
            onPressed: () => context.push(AppRouter.safetyPlan),
            child: Text(
              'Edit',
              style: CrisisText.caption.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          children: [
            ...sections.entries.map(
              (entry) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      style: CrisisText.body
                          .copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          )
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    if (entry.value == null || entry.value!.isEmpty)
                      Text(
                        'Nothing added yet.',
                        style: CrisisText.bodyMuted.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      )
                    else
                      ...entry.value!.map(
                        (item) => Text(
                          '- $item',
                          style: CrisisText.bodyMuted.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const AddTrustedContact(),
            CrisisButton(
              label: 'Reach someone you trust',
              onPressed: () => NextOfKinPanel.reachSomeone(context),
            ),
          ],
        );
      },
    );
  }
}

String _formatPlanDate(DateTime date) {
  final now = DateTime.now();
  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    return 'today';
  }
  return '${date.month}/${date.day}/${date.year}';
}

class GroundingExerciseScreen extends StatefulWidget {
  const GroundingExerciseScreen({super.key});

  @override
  State<GroundingExerciseScreen> createState() =>
      _GroundingExerciseScreenState();
}

class _GroundingExerciseScreenState extends State<GroundingExerciseScreen> {
  int _step = 0;
  bool _done = false;

  static const _counts = [5, 4, 3, 2, 1];
  static const _senses = [
    'things you\ncan see',
    'things you\ncan touch',
    'things you\ncan hear',
    'things you\ncan smell',
    'thing you\ncan taste',
  ];
  static const _copy = [
    'Look around you. Name them slowly. There is no rush.',
    'Notice textures near you. Keep breathing.',
    'Listen gently. Let sounds come to you.',
    'Notice any scent, even a small one.',
    'Notice one taste or the feeling in your mouth.',
  ];

  @override
  Widget build(BuildContext context) {
    if (_done) {
      return CrisisShell(
        title: 'You did it.',
        subtitle: "You're here. You're present. That's enough.",
        children: [
          const Center(
            child: Icon(
              Icons.check_circle,
              color: AppColors.crisisSafe,
              size: 88,
            ),
          ),
          const SizedBox(height: 40),
          CrisisButton(
            label: 'Back to Home',
            onPressed: () => context.go(AppRouter.home),
          ),
          const SizedBox(height: 12),
          const AddTrustedContact(),
          CrisisButton(
            label: 'Reach someone you trust',
            outlined: true,
            onPressed: () => NextOfKinPanel.reachSomeone(context),
          ),
        ],
      );
    }

    final count = _counts[_step];
    return CrisisShell(
      title: _step == 0 ? 'Name 5 things you can see' : _senses[_step],
      subtitle: _copy[_step],
      step: _step,
      steps: 5,
      trailing: _StepHelp(step: _step + 1, steps: 5),
      children: [
        Center(
          child: Container(
            width: 104,
            height: 104,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _crisisSubtle(context),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$count',
              style: CrisisText.h1.copyWith(
                fontSize: 48,
                color: AppColors.crisisPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        ...List.generate(
          count,
          (index) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              decoration: InputDecoration(
                hintText: '${index + 1}.',
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        CrisisButton(
          label: _step == 4 ? 'Finish' : 'Continue',
          onPressed: () => setState(() {
            if (_step == 4) {
              _done = true;
            } else {
              _step++;
            }
          }),
        ),
        CrisisButton(
          label: 'Skip typing, just notice them',
          textOnly: true,
          onPressed: () => setState(() {
            if (_step == 4) {
              _done = true;
            } else {
              _step++;
            }
          }),
        ),
      ],
    );
  }
}

class BreathingExerciseScreen extends StatefulWidget {
  const BreathingExerciseScreen({
    super.key,
    this.elapsed,
    this.twoMinuteChallenge = false,
  });
  final Duration Function()? elapsed;
  final bool twoMinuteChallenge;

  @override
  State<BreathingExerciseScreen> createState() =>
      _BreathingExerciseScreenState();
}

class _BreathingExerciseScreenState extends State<BreathingExerciseScreen>
    with WidgetsBindingObserver {
  int _phase = 0;
  int _cycle = 0;
  bool _paused = true, _started = false;
  Timer? _timer;
  final _watch = Stopwatch();
  Duration _elapsed = Duration.zero, _lastTick = Duration.zero;
  int _phaseElapsed = 0;

  static const _labels = ['Breathe in', 'Hold', 'Breathe out', 'Pause'];
  static const _subtitles = ['through your nose', '', 'through your mouth', ''];
  static const _durations = [4, 7, 8, 1];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _watch.start();
  }

  Duration get _now => widget.elapsed?.call() ?? _watch.elapsed;
  int get _cycleCount => widget.twoMinuteChallenge ? 6 : 4;
  int get _totalMilliseconds => _cycleCount * 20000;
  int get _secondsLeft =>
      ((_totalMilliseconds - _elapsed.inMilliseconds).clamp(
            0,
            _totalMilliseconds,
          ) +
          999) ~/
      1000;
  int get _phaseSecondsLeft =>
      (_durations[_phase] * 1000 - _phaseElapsed + 999) ~/ 1000;

  void _tick() {
    if (_paused || !mounted) return;
    final now = _now;
    final difference = now - _lastTick;
    _lastTick = now;
    final previousPhase = _phase;
    setState(() {
      if (!difference.isNegative) _elapsed += difference;
      final milliseconds = _elapsed.inMilliseconds.clamp(0, _totalMilliseconds);
      _cycle = milliseconds ~/ 20000;
      _phase = 0;
      var phaseElapsed = milliseconds % 20000;
      while (_phase < 3 && phaseElapsed >= _durations[_phase] * 1000) {
        phaseElapsed -= _durations[_phase] * 1000;
        _phase++;
      }
      _phaseElapsed = phaseElapsed;
    });
    if (_cycle >= _cycleCount) {
      _timer?.cancel();
    } else if (_phase != previousPhase) {
      AppHaptics.light();
    }
  }

  void _toggle() {
    if (!_paused) _tick();
    _timer?.cancel();
    setState(() {
      _paused = !_paused;
      _started = true;
    });
    _lastTick = _now;
    if (!_paused && _cycle < _cycleCount) {
      _timer = Timer.periodic(const Duration(milliseconds: 50), (_) => _tick());
    }
  }

  void _restart() {
    _timer?.cancel();
    setState(() {
      _elapsed = Duration.zero;
      _phaseElapsed = _phase = _cycle = 0;
      _paused = true;
      _started = false;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed &&
        !_paused &&
        _cycle < _cycleCount) {
      _toggle();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _watch.stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cycle >= _cycleCount) {
      if (widget.twoMinuteChallenge) {
        return CrisisShell(
          title: 'Breathing break complete',
          children: [
            WellnessAction(
              label: 'Save progress',
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        );
      }
      return CrisisShell(
        title: 'You did it.',
        subtitle: 'How do you feel?',
        children: [
          const Center(
            child: Icon(
              Icons.check_circle,
              color: AppColors.crisisSafe,
              size: 88,
            ),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: WellnessAction(
                  label: 'Better',
                  outlined: true,
                  onPressed: () => context.go(AppRouter.home),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: WellnessAction(
                  label: 'Same',
                  outlined: true,
                  onPressed: () => context.push(AppRouter.crisisFollowUp),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: WellnessAction(
                  label: 'Worse',
                  outlined: true,
                  onPressed: () => context.push(AppRouter.crisisHub),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          WellnessAction(
            label: 'Back to Home',
            onPressed: () => context.go(AppRouter.home),
          ),
          WellnessAction(label: 'Restart', onPressed: _restart),
        ],
      );
    }

    final progress = _phaseElapsed / (_durations[_phase] * 1000);
    // Short screens (a closed or sideways Duo) still need Start in view.
    final short = MediaQuery.sizeOf(context).height < 720;
    final gap = short ? 16.0 : 40.0, ring = short ? 160.0 : 200.0;
    final scale = MediaQuery.disableAnimationsOf(context)
        ? 1.0
        : switch (_phase) {
            0 => 1.0 + .35 * progress,
            1 => 1.35,
            2 => 1.35 - .35 * progress,
            _ => 1.0,
          };
    return CrisisShell(
      title: 'Breathe',
      duoNavigation: true,
      subtitle: 'Follow the rhythm at your own pace.',
      children: [
        Center(
          child: Text(
            '${_secondsLeft ~/ 60}:${(_secondsLeft % 60).toString().padLeft(2, '0')} remaining',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        Center(child: Text('Cycle ${_cycle + 1} of $_cycleCount')),
        LinearProgressIndicator(
          value:
              _elapsed.inMilliseconds.clamp(0, _totalMilliseconds) /
              _totalMilliseconds,
          backgroundColor: Theme.of(context).colorScheme.outlineVariant,
          semanticsLabel: 'Breathing session progress',
        ),
        if (_started && _paused) const Center(child: Text('Paused')),
        SizedBox(height: gap),
        Center(
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: ring,
              constraints: BoxConstraints(minHeight: ring),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _crisisSubtle(context),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.crisisPrimary, width: 2),
              ),
              child: Padding(
                padding: EdgeInsets.all(context.cozyColors.wellness.gap),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _started ? _labels[_phase] : 'Ready to breathe?',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '$_phaseSecondsLeft seconds',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    if (_subtitles[_phase].isNotEmpty)
                      Text(_subtitles[_phase], textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: gap),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            4,
            (index) => Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: index <= _cycle
                    ? AppColors.crisisPrimary
                    : _crisisSubtle(context),
              ),
            ),
          ),
        ),
        SizedBox(height: gap),
        SizedBox(
          key: const ValueKey('breathing-primary-control'),
          width: double.infinity,
          child: WellnessAction(
            label: !_started
                ? 'Start'
                : _paused
                ? 'Resume'
                : 'Pause',
            icon: _started && !_paused
                ? Icons.pause_rounded
                : Icons.play_arrow_rounded,
            filled: true,
            onPressed: _toggle,
          ),
        ),
        SizedBox(height: context.cozyColors.wellness.contentGap),
        Row(
          children: [
            Expanded(
              child: WellnessAction(
                label: 'Restart',
                outlined: true,
                onPressed: _restart,
              ),
            ),
            SizedBox(width: context.cozyColors.wellness.contentGap),
            Expanded(
              child: WellnessAction(
                label: 'Stop',
                outlined: true,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRouter.crisisHub),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ProfessionalHelpScreen extends StatelessWidget {
  const ProfessionalHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget step(int number, String title, String detail) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: context.cozyColors.wellness.accentPanel(
          theme.colorScheme,
        ),
        child: Text(
          '$number',
          style: theme.textTheme.titleSmall?.copyWith(
            color: wellnessAccentInk(context),
          ),
        ),
      ),
      title: Text(title),
      subtitle: Text(detail),
    );
    return CrisisShell(
      title: 'Professional support',
      subtitle:
          'Connect with your provider to send messages and share the records you choose.',
      children: [
        Text('How connecting works', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        WellnessPanel(
          child: Column(
            children: [
              step(
                1,
                "Add your therapist's email",
                'We send them an invitation.',
              ),
              step(
                2,
                'Enter the verification code',
                'This confirms the connection.',
              ),
              step(
                3,
                'Choose what to share',
                'Mood entries, journal entries, assessment results.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        WellnessPanel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.lock_outline,
              color: wellnessAccentInk(context),
            ),
            title: const Text('You choose what to share'),
            subtitle: const Text(
              'Connecting a provider does not automatically share your mood records or journal entries.',
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (SubscriptionConfig.enabled)
          Center(
            child: Text(
              'Connecting a provider is part of Premium.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 10),
        AppButton(
          text: 'Open Provider',
          onPressed: () => context.push(AppRouter.provider),
        ),
      ],
    );
  }
}

class CrisisFollowUpScreen extends StatefulWidget {
  const CrisisFollowUpScreen({super.key});

  @override
  State<CrisisFollowUpScreen> createState() => _CrisisFollowUpScreenState();
}

class _CrisisFollowUpScreenState extends State<CrisisFollowUpScreen> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    return CrisisShell(
      title: 'Just checking in.',
      subtitle: 'How are you doing today?',
      trailing: const SafetyHelpAction(),
      children: [
        ...['Better than yesterday', 'About the same', 'Still struggling'].map(
          (option) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _PlanChip(
              label: option,
              single: true,
              selected: _selected == option,
              onTap: () => setState(() => _selected = option),
            ),
          ),
        ),
        const SizedBox(height: 24),
        AppButton(
          text: 'Continue',
          disabledHint: 'Pick one to continue',
          onPressed: _selected == null
              ? null
              : () {
                  if (_selected == 'Still struggling') {
                    context.push(AppRouter.crisisContact);
                  } else {
                    _showSupportSnack(
                      context,
                      "Thanks for checking in. We're here.",
                    );
                    context.go(AppRouter.home);
                  }
                },
        ),
        CrisisButton(
          label: 'Skip',
          textOnly: true,
          onPressed: () => context.go(AppRouter.home),
        ),
      ],
    );
  }
}

void showQuickCalmSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(),
    builder: (context) {
      return Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        decoration: BoxDecoration(
          border: AppSurface.border(context),
          color: Theme.of(context).bottomSheetTheme.backgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'I need a moment.',
                style: CrisisText.h2.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'What would help right now?',
                style: CrisisText.bodyMuted.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),

              _SupportRow(
                icon: Icons.air,
                title: 'Breathe',
                subtitle: '4-7-8',
                onTap: () {
                  Navigator.pop(context);
                  context.push(AppRouter.breathing);
                },
              ),
              _SupportRow(
                icon: Icons.spa,
                title: 'Ground',
                subtitle: '5-4-3-2-1',
                onTap: () {
                  Navigator.pop(context);
                  context.push(AppRouter.grounding);
                },
              ),
              _SupportRow(
                icon: Icons.call,
                title: 'Call someone',
                subtitle: 'People who can help right now',
                onTap: () {
                  Navigator.pop(context);
                  context.push(AppRouter.crisisContact);
                },
              ),
              CrisisButton(
                label: 'Close',
                textOnly: true,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      );
    },
  );
}
