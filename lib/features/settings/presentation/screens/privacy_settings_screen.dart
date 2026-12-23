import '../../../../core/theme/app_spacing.dart';
import '../widgets/settings_reference_scaffold.dart';
import '../../../../core/services/usage_analytics.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import '../../../../core/security_gate.dart';
import '../../../../core/services/security_service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/services/local_db_service.dart';
import '../../data/profile_repository.dart';
import '../widgets/marketing_consent_toggle.dart';
import '../../../../core/widgets/wellness_panel.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  bool _appLock = false;
  bool _journalPin = false;
  bool _securityBusy = false;
  bool _securityReady = false;
  bool _showUsername = true;
  bool _showStats = true;
  bool _referenceMood = true;
  bool _referenceJournal = false;
  bool _improveAi = false;
  bool _shareAnalytics = false;
  bool _shareCrashReports = false;
  final _owner = LocalDbService().activeUserId;
  Future<void> _loadPrivacy() async {
    final box = await LocalDbService().settingsBox();
    final value = box.get('privacy_preferences');
    if (!mounted || _owner != LocalDbService().activeUserId || value is! Map) {
      return;
    }
    setState(() {
      _referenceMood = value['reference_mood'] == true;
      _referenceJournal = value['reference_journal'] == true;
      _improveAi = value['improve_ai'] == true;
      _shareAnalytics = value['analytics'] == true;
      _shareCrashReports = value['crash_reports'] == true;
    });
  }

  Future<void> _savePrivacy() async {
    final box = await LocalDbService().settingsBox();
    if (_owner != LocalDbService().activeUserId) return;
    await box.put('privacy_preferences', {
      'reference_mood': _referenceMood,
      'reference_journal': _referenceJournal,
      'improve_ai': _improveAi,
      'analytics': _shareAnalytics,
      'crash_reports': _shareCrashReports,
    });
    final assistant = box.get('assistant_preferences');
    await box.put('assistant_preferences', {
      ...(assistant is Map ? assistant : {}),
      'reference_mood': _referenceMood,
      'reference_journal': _referenceJournal,
    });
  }

  @override
  void initState() {
    super.initState();
    _loadPrivacy();
    _loadSecurity();
    final profile = LocalDbService().getUserProfile();
    if (profile != null) {
      _showUsername = profile.showUsername;
      _showStats = profile.showStats;
    }
  }

  Future<void> _loadSecurity() async {
    try {
      final lock = await SecurityService.instance.appLockEnabled();
      final pin = await SecurityService.instance.hasPin();
      if (mounted) {
        setState(() {
          _appLock = lock;
          _journalPin = pin;
          _securityReady = true;
        });
      }
    } catch (_) {
      _showSecurityError();
    }
  }

  void _showSecurityError() {
    if (!mounted) return;
    AppSnackbar.show(
      context,
      AppSnackbar.fromLegacy(
        content: Text('Unable to update security settings. Try again.'),
      ),
    );
  }

  Future<void> _toggleLock(bool value) async {
    if (_securityBusy || !_securityReady) return;
    setState(() => _securityBusy = true);
    try {
      if (!await SecurityService.instance.authenticate()) {
        if (mounted) {
          AppSnackbar.show(
            context,
            AppSnackbar.fromLegacy(
              content: Text(
                'Biometric verification is required. Set up Face ID or fingerprint in device settings.',
              ),
            ),
          );
        }
        return;
      }
      await SecurityService.instance.setAppLock(value);
      await _loadSecurity();
    } catch (_) {
      _showSecurityError();
    } finally {
      if (mounted) setState(() => _securityBusy = false);
    }
  }

  Future<void> _togglePin(bool value) async {
    if (_securityBusy || !_securityReady) return;
    setState(() => _securityBusy = true);
    try {
      await journalPinDialog(context, setup: value);
      await _loadSecurity();
    } catch (_) {
      _showSecurityError();
    } finally {
      if (mounted) setState(() => _securityBusy = false);
    }
  }

  void _updateShowUsername(bool value) {
    setState(() => _showUsername = value);
    ProfileRepository().updateField('showUsername', value);
  }

  void _updateShowStats(bool value) {
    setState(() => _showStats = value);
    ProfileRepository().updateField('showStats', value);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsReferenceScaffold(
      appBar: AppBar(
        elevation: 0,
        leading: BackButton(onPressed: () => context.pop()),
        title: Text(
          'Privacy',
          style: AppTextStyles.heading2.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: pageGutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              const _Heading('Lock'),
              _card(
                context,
                _SettingsToggleRow(
                  label: 'App lock',
                  subtitle: 'Face ID or fingerprint',
                  value: _appLock,
                  onChanged: _toggleLock,
                ),
              ),
              _card(
                context,
                _SettingsToggleRow(
                  label: 'Journal PIN',
                  subtitle: '4 to 6 digits',
                  value: _journalPin,
                  onChanged: _togglePin,
                ),
              ),
              const _Heading('Sharing and analytics'),
              _card(
                context,
                _SettingsToggleRow(
                  label: 'Show my username',
                  value: _showUsername,
                  onChanged: _updateShowUsername,
                ),
              ),
              _card(
                context,
                _SettingsToggleRow(
                  label: 'Show my stats',
                  value: _showStats,
                  onChanged: _updateShowStats,
                ),
              ),
              _card(
                context,
                _SettingsToggleRow(
                  label: 'Help improve Cozy Health',
                  value: _shareAnalytics,
                  onChanged: (v) {
                    setState(() => _shareAnalytics = v);
                    _savePrivacy().then(
                      (_) => UsageAnalytics.instance.preferenceChanged(v),
                    );
                  },
                ),
              ),
              _card(
                context,
                _SettingsToggleRow(
                  label: 'Share crash reports',
                  value: _shareCrashReports,
                  onChanged: (v) {
                    setState(() => _shareCrashReports = v);
                    _savePrivacy();
                  },
                ),
              ),
              _card(context, const MarketingConsentToggle()),
              _link(
                context,
                Icons.visibility_outlined,
                'Provider access log',
                AppRouter.providerAccessLog,
              ),
              _link(
                context,
                Icons.shield_outlined,
                'Blocked users',
                AppRouter.blockedUsers,
              ),
              _link(
                context,
                Icons.privacy_tip_outlined,
                'Privacy requests',
                AppRouter.privacyRequests,
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: AppSurface.shape(context, BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );

  Widget _link(
    BuildContext context,
    IconData icon,
    String label,
    String route,
  ) => _card(
    context,
    ListTile(
      minTileHeight: 60,
      leading: Icon(icon, color: wellnessAccentInk(context)),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(route),
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _SettingsToggleRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsToggleRow({
    this.subtitle,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.body1.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle case final text?)
                      Text(
                        text,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(width: 16),
              CupertinoSwitch(
                value: value,
                onChanged: onChanged,
                activeTrackColor: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
