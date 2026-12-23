import '../../../../core/theme/app_spacing.dart';
import '../widgets/settings_reference_scaffold.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../gen/assets.gen.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import '../../../../core/constants/api_constants.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class InstalledBuildLabel extends StatefulWidget {
  const InstalledBuildLabel({super.key});

  @override
  State<InstalledBuildLabel> createState() => InstalledBuildLabelState();
}

class InstalledBuildLabelState extends State<InstalledBuildLabel> {
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();
  static const _sha = String.fromEnvironment('BUILD_SHA');
  static const _run = String.fromEnvironment('BUILD_RUN_ID');

  @override
  Widget build(BuildContext context) => FutureBuilder<PackageInfo>(
    future: _info,
    builder: (context, snapshot) {
      final info = snapshot.data;
      final identity = [
        if (info != null) 'Version ${info.version} (build ${info.buildNumber})',
        if (ApiConstants.internalTesting && _sha.isNotEmpty) 'Commit $_sha',
        if (ApiConstants.internalTesting && _run.isNotEmpty) 'CI run $_run',
      ];
      return SelectableText(
        identity.isNotEmpty
            ? identity.join('\n')
            : snapshot.hasError
            ? 'Build information unavailable'
            : 'Loading build information…',
        textAlign: TextAlign.center,
        style: AppTextStyles.body2.copyWith(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.textMutedDark
              : AppColors.textMutedLight,
        ),
      );
    },
  );
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsReferenceScaffold(
      appBar: AppBar(
        elevation: 0,
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text('About'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: pageGutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 16),
              Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: .14),
                        blurRadius: 40,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: SvgPicture.asset(
                      Assets.svg.logo,
                      key: const ValueKey('about-cozy-logo'),
                      fit: BoxFit.contain,
                      semanticsLabel: 'Cozy Health logo',
                    ),
                  ),
                ),
              ),
              SizedBox(height: 24),
              Text(
                'Cozy Health',
                textAlign: TextAlign.center,
                style: AppTextStyles.heading1.copyWith(
                  fontSize: 22,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 8),
              Center(
                child: SizedBox(
                  width: 300,
                  child: Text(
                    'A warm, private space for mental wellbeing.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body1.copyWith(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.textMutedDark
                          : AppColors.textMutedLight,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16),

              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: AppSurface.border(context),
                ),
                child: Column(
                  children: [
                    _AboutRow(
                      label: 'Our mission',
                      onTap: () => _showContentModal(
                        context,
                        'Our mission',
                        _missionText,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 16, right: 16),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: Theme.of(
                          context,
                        ).dividerColor.withValues(alpha: 0.4),
                      ),
                    ),
                    _AboutRow(
                      label: 'How we\'re different',
                      onTap: () => _showContentModal(
                        context,
                        'How we\'re different',
                        _differentText,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 16, right: 16),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: Theme.of(
                          context,
                        ).dividerColor.withValues(alpha: 0.4),
                      ),
                    ),
                    _AboutRow(
                      label: 'Team',
                      onTap: () =>
                          _showContentModal(context, 'Team', _teamText),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 16, right: 16),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: Theme.of(
                          context,
                        ).dividerColor.withValues(alpha: 0.4),
                      ),
                    ),
                    _AboutRow(
                      label: 'Open source licenses',
                      onTap: () async {
                        final info = await PackageInfo.fromPlatform();
                        if (!context.mounted) return;
                        // Normally this would push to the LicensePage native to Flutter
                        showLicensePage(
                          context: context,
                          applicationName: 'Cozy Health',
                          applicationVersion: info.version,
                          applicationIcon: SvgPicture.asset(
                            Assets.svg.logo,
                            width: 60,
                            height: 60,
                            fit: BoxFit.contain,
                            semanticsLabel: 'Cozy Health logo',
                          ),
                        );
                      },
                    ),
                    ...[
                      Padding(
                        padding: const EdgeInsets.only(left: 16, right: 16),
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: Theme.of(
                            context,
                          ).dividerColor.withValues(alpha: 0.4),
                        ),
                      ),
                      _AboutRow(
                        label: 'Rate Cozy Health',
                        onTap: () {
                          AppSnackbar.show(
                            context,
                            AppSnackbar.fromLegacy(
                              content: Text(
                                'Store ratings are not available in this build yet.',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 12),
              const InstalledBuildLabel(),
              SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }

  void _showContentModal(BuildContext context, String title, String content) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 32,
              bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppTextStyles.heading2.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.textMutedDark
                            : AppColors.textMutedLight,
                      ),
                      onPressed: () => context.pop(),
                    ),
                  ],
                ),
                SizedBox(height: 24),
                Text(
                  content,
                  style: AppTextStyles.body1.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    height: 1.6,
                  ),
                ),
                SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  static const String _missionText =
      "Mental health tools shouldn't feel like productivity apps. They should feel like a quiet room, a warm cup of tea, someone who listens. Cozy Health exists to make daily reflection feel gentle — not another thing to optimize. We're not here to gamify your feelings. We're here to help you notice them.";

  static const String _differentText =
      "No ads. Streaks come with rest days, so one missed day doesn't undo your progress. Your journal is private by default. Your data is yours. We'll never sell it or train AI on it without your explicit permission. Cozy is not an emergency service. If you are in danger, call your local emergency number.";

  static const String _teamText =
      "Small team. Based in Lagos. Building for people who need this.";
}

class _AboutRow extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _AboutRow({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.body1.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.textMutedDark
                    : AppColors.textMutedLight,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
