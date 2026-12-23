import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/motion_widgets.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/services/local_db_service.dart';
import '../../data/session_repository.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/theme/cozy_colors.dart';

class ActiveSessionsScreen extends StatefulWidget {
  const ActiveSessionsScreen({super.key, this.repository});
  final SessionRepository? repository;
  @override
  State<ActiveSessionsScreen> createState() => _ActiveSessionsScreenState();
}

class _ActiveSessionsScreenState extends State<ActiveSessionsScreen> {
  late final _repository = widget.repository ?? SessionRepository();
  List<Map<String, dynamic>> _sessions = [];
  bool _loading = true;
  bool _busy = false;
  bool _confirming = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await _repository.list();
      if (mounted) {
        setState(() {
          _sessions = rows;
          _loading = false;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Unable to load sessions. Try again.';
        });
      }
    }
  }

  Future<void> _signOutLocally() async {
    await TokenStorage().clearToken();
    await LocalDbService.instance.activateGuest();
    if (mounted) context.go(AppRouter.login);
  }

  Future<bool> _revoke(Map<String, dynamic> row) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      await _repository.revoke(row['id'].toString());
      if (row['is_current'] == true) {
        await _signOutLocally();
        return false;
      }
      if (mounted) await _load();
      return false;
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          const SnackBar(content: Text('Could not revoke session. Try again.')),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _all() async {
    if (_busy || _confirming) return;
    setState(() => _confirming = true);
    final confirmed = await confirmWellnessAction(
      context,
      title: 'Log out all devices?',
      message: 'This includes this device. You will need to sign in again.',
      action: 'Log out all',
    );
    if (mounted) setState(() => _confirming = false);
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repository.revokeAll();
      await _signOutLocally();
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          const SnackBar(
            content: Text('Could not sign out all devices. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your devices')),
    body: FadeIn(
      loading: _loading,
      child: _loading
          ? const ScreenSkeleton()
          : _error != null
          ? Center(
              child: TextButton(onPressed: _load, child: Text(_error!)),
            )
          : RefreshIndicator.adaptive(
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.all(context.cozyColors.wellness.page),
                children: [
                  for (final row in _sessions) ...[
                    Dismissible(
                      key: ValueKey(row['id']),
                      direction: _busy || row['signed_in'] == false
                          ? DismissDirection.none
                          : DismissDirection.endToStart,
                      confirmDismiss: (_) => _revoke(row),
                      background: ColoredBox(
                        color: Theme.of(context).colorScheme.error,
                        child: const Align(
                          alignment: Alignment.centerRight,
                          child: Icon(Icons.logout),
                        ),
                      ),
                      child: _DeviceCard(
                        row: row,
                        onSignOut: _busy ? null : () => _revoke(row),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_sessions.isEmpty)
                    const ListTile(title: Text('No active sessions.')),
                  WellnessPanel(
                    tinted: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.surface,
                            child: Icon(
                              Icons.shield_outlined,
                              size: 36,
                              color: wellnessAccentInk(context),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'See a device you don’t know?',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Sign it out, then change your password.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    key: const ValueKey('logout-all-devices'),
                    onPressed: _busy || _confirming ? null : _all,
                    role: AppButtonRole.destructive,
                    text: 'Log out all devices',
                  ),
                ],
              ),
            ),
    ),
  );
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.row, required this.onSignOut});
  final Map<String, dynamic> row;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final current = row['is_current'] == true;
    final signedIn = row['signed_in'] != false;
    return WellnessPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 28,
              backgroundColor: context.cozyColors.wellness.accentPanel(
                Theme.of(context).colorScheme,
              ),
              child: Icon(
                Icons.smartphone_rounded,
                color: wellnessAccentInk(context),
              ),
            ),
            title: Text(row['device']?.toString() ?? 'Device'),
            subtitle: Text(
              current
                  ? 'This device · You are here'
                  : '${signedIn ? 'Signed in' : 'Signed out'} · Last used: ${row['last_used'] ?? 'Unknown'}',
            ),
          ),
          if (!current && signedIn) ...[
            const SizedBox(height: 8),
            AppButton(
              text: 'Sign out this device',
              role: AppButtonRole.secondary,
              onPressed: onSignOut,
            ),
          ],
        ],
      ),
    );
  }
}
