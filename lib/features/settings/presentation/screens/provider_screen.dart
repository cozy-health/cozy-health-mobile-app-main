import '../../../../core/widgets/motion_widgets.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/plan_access_prompt.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/widgets/security_blur.dart';
import '../../../../core/services/network_status.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cozy_health/core/widgets/friendly_error.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exceptions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../utils/responsive_extensions.dart';
import '../../data/settings_service.dart';
import '../widgets/provider_replacement_panel.dart';
import 'provider_access_log_screen.dart';

class ProviderScreen extends StatefulWidget {
  const ProviderScreen({super.key, this.settingsService});

  final SettingsService? settingsService;

  @override
  State<ProviderScreen> createState() => _ProviderScreenState();
}

class _ProviderScreenState extends State<ProviderScreen>
    with WidgetsBindingObserver {
  late final SettingsService _settingsService;
  final _owner = LocalDbService().activeUserId;
  bool get _current => mounted && _owner == LocalDbService().activeUserId;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController codeController = TextEditingController();

  final Map<String, bool> _invitationFlags = {
    'moods': false,
    'journals': false,
    'quizzes': false,
    'notes': false,
  };
  Timer? _resendTimer;
  Timer? _invitationExpiryTimer;
  bool _invitationExpired = true;
  int _resendSeconds = 0;
  bool get _offline => networkOffline.value == true;
  void _connectionChanged() {
    if (!mounted || !_current) return;
    setState(() {});
    if (!_offline) _loadProvider();
  }

  bool _loading = true;
  bool _sending = false;
  bool _verifying = false;
  bool _removing = false;
  String? _updatingConsent;

  String? _error;
  int _failures = 0;
  VoidCallback? _retry;
  Map<String, dynamic>? _provider;
  Map<String, dynamic>? _replacement;
  bool _hasProvider = false;
  String? _correctionEmail;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    networkOffline.addListener(_connectionChanged);
    _settingsService = widget.settingsService ?? SettingsService();
    _loadProvider();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    networkOffline.removeListener(_connectionChanged);
    _resendTimer?.cancel();
    emailController.dispose();
    _invitationExpiryTimer?.cancel();
    nameController.dispose();
    codeController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !_sending &&
        !_removing &&
        !_verifying) {
      _loadProvider();
    }
  }

  void _startResendCooldown(int seconds) {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = seconds);
    if (seconds <= 0) return;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _resendSeconds--);
      if (_resendSeconds <= 0) timer.cancel();
    });
  }

  Future<void> _loadProvider() async {
    if (!mounted || !_current) return;
    _retry = _loadProvider;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _settingsService.getProvider();

      if (!mounted || !_current) return;
      _failures = 0;
      final provider = response['provider'];
      if (provider is Map &&
          provider['verification_actor'] == 'provider' &&
          response['has_provider'] != true) {
        final sentAt = DateTime.tryParse(
          provider['invitation_sent_at']?.toString() ?? '',
        );
        final remaining = sentAt == null
            ? 0
            : 60 - DateTime.now().difference(sentAt).inSeconds;
        _startResendCooldown(remaining.clamp(0, 60));
      }

      setState(() {
        _provider = provider is Map<String, dynamic> ? provider : null;
        final replacement = response['replacement'];
        _replacement = replacement is Map<String, dynamic> ? replacement : null;
        _scheduleInvitationExpiry();
        _hasProvider = response['has_provider'] == true;
        if (_provider?['verification_actor'] == 'provider' && !_hasProvider) {
          final flags = _provider?['consent_flags'] as Map? ?? {};
          for (final type in _invitationFlags.keys) {
            _invitationFlags[type] = flags[type] == true;
          }
        }
      });
    } on ApiException catch (e) {
      if (!mounted || !_current) return;
      _failures++;
      setState(() {
        _error = AppSnackbar.friendly(e.message);
      });
    } catch (_) {
      if (!mounted || !_current) return;
      _failures++;
      setState(() {
        _error = 'Unable to load provider details.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _requestProvider() async {
    if (!mounted || !_current) return;
    if (!await ensurePlanAccess(context, 'provider_connect') ||
        !mounted ||
        !_current) {
      return;
    }
    if (_sending || _removing) return;
    _retry = _requestProvider;
    final email = emailController.text.trim().isNotEmpty
        ? emailController.text.trim()
        : _provider?['provider_email']?.toString() ?? '';
    final name = nameController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _error = 'Please enter a valid therapist email.';
      });
      return;
    }

    setState(() {
      _sending = true;
      _provider?['invitation_code'] = null;
      _error = null;
    });

    try {
      final response = await _settingsService.requestProvider(
        providerEmail: email,
        providerName: name.isEmpty ? null : name,
        consentFlags: Map<String, bool>.from(_invitationFlags),
      );

      if (!mounted || !_current) return;
      _failures = 0;
      final provider = response['provider'];

      setState(() {
        _provider = provider is Map<String, dynamic> ? provider : null;
        _scheduleInvitationExpiry();
        _hasProvider = response['has_provider'] == true;
      });

      if (!mounted || !_current) return;
      if (!_hasProvider) {
        _startResendCooldown(60);
      }

      AppSnackbar.show(
        context,
        AppSnackbar.fromLegacy(
          content: Text(
            _hasProvider
                ? 'Your provider is already connected.'
                : 'Invitation email queued for your provider.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted || !_current) return;
      if (e.statusCode == 503) {
        await _loadProvider();
        if (!mounted || !_current) return;
        _retry = _requestProvider;
      }
      _failures++;
      setState(() {
        _error = AppSnackbar.friendly(e.message);
      });
    } catch (_) {
      if (!mounted || !_current) return;
      _failures++;
      setState(() {
        _error = 'Unable to send provider request.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  Future<void> _verifyProvider() async {
    if (!mounted || !_current) return;
    if (!await ensurePlanAccess(context, 'provider_connect') ||
        !mounted ||
        !_current) {
      return;
    }
    _retry = _verifyProvider;
    final code = codeController.text.trim();

    if (code.isEmpty) {
      setState(() {
        _error = 'Please enter the verification code.';
      });
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    try {
      final response = await _settingsService.verifyProvider(code: code);

      if (!mounted || !_current) return;
      _failures = 0;
      final provider = response['provider'];

      setState(() {
        _provider = provider is Map<String, dynamic> ? provider : null;
        _scheduleInvitationExpiry();
        _hasProvider = true;
      });

      if (!mounted || !_current) return;

      AppSnackbar.show(
        context,
        AppSnackbar.fromLegacy(
          content: Text('Provider verified successfully.'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted || !_current) return;
      _failures++;
      setState(() {
        _error = AppSnackbar.friendly(e.message);
      });
    } catch (_) {
      if (!mounted || !_current) return;
      _failures++;
      setState(() {
        _error = 'Unable to verify provider.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _verifying = false;
        });
      }
    }
  }

  Future<void> _removeProvider() async {
    if (!mounted || !_current) return;
    _retry = _removeProvider;
    setState(() {
      _removing = true;
      _error = null;
    });

    try {
      await _settingsService.removeProvider();
      _resendTimer?.cancel();
      _resendSeconds = 0;
      if (!mounted || !_current) return;
      _failures = 0;

      setState(() {
        _provider = null;
        _hasProvider = false;
        emailController.clear();
        nameController.clear();
        codeController.clear();
        for (final type in _invitationFlags.keys) {
          _invitationFlags[type] = false;
        }
      });

      if (!mounted || !_current) return;

      AppSnackbar.show(
        context,
        AppSnackbar.fromLegacy(content: Text('Provider removed successfully.')),
      );
    } on ApiException catch (e) {
      if (!mounted || !_current) return;
      _failures++;
      setState(() {
        _error = AppSnackbar.friendly(e.message);
      });
    } catch (_) {
      if (!mounted || !_current) return;
      _failures++;
      setState(() {
        _error = 'Unable to remove provider.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _removing = false;
        });
      }
    }
  }

  bool get _hasPendingProvider {
    final status = _provider?['status']?.toString();
    return _provider != null && status == 'pending';
  }

  Future<void> _updateConsent(String type, bool value) async {
    if (!mounted || !_current) return;
    if (value &&
        (!await ensurePlanAccess(context, 'provider_connect') || !mounted)) {
      return;
    }
    final linkId = _provider?['link_id'] ?? _provider?['id'];
    if (linkId == null || _updatingConsent != null || _removing) return;
    _retry = () => _updateConsent(type, value);
    setState(() {
      _updatingConsent = type;
      _error = null;
    });
    try {
      await _settingsService.updateConsent(
        linkId: linkId.toString(),
        consentType: type,
        value: value,
      );
      if (!mounted || !_current) return;
      setState(() {
        final flags = Map<String, dynamic>.from(
          _provider?['consent_flags'] as Map? ?? {},
        );
        flags[type] = value;
        _provider = {...?_provider, 'consent_flags': flags};
        _failures = 0;
      });
    } catch (_) {
      if (!mounted || !_current) return;
      setState(() {
        _error =
            'Unable to save consent. Your sharing setting has not changed.';
        _failures++;
      });
    } finally {
      if (mounted) setState(() => _updatingConsent = null);
    }
  }

  Future<void> _confirmRevoke() async {
    if (!mounted || !_current) return;
    final owner = LocalDbService().activeUserId;
    final linkId = _provider?['link_id'] ?? _provider?['id'];
    final confirmed = await confirmWellnessAction(
      context,
      title: 'Revoke provider access?',
      message:
          'Your provider will lose access to your shared data and cannot add notes. You can reconnect later; all sharing choices will start off.',
      action: 'Revoke access',
    );
    if (owner != LocalDbService().activeUserId ||
        linkId != (_provider?['link_id'] ?? _provider?['id'])) {
      return;
    }
    if (confirmed == true && mounted) await _revokeAccess();
  }

  Future<void> _revokeAccess() async {
    if (!mounted || !_current) return;
    final linkId = _provider?['link_id'] ?? _provider?['id'];
    if (linkId == null || _removing || _updatingConsent != null) return;
    _retry = _confirmRevoke;
    setState(() {
      _removing = true;
      _error = null;
    });
    try {
      await _settingsService.revokeProviderAccess(linkId.toString());
      if (!mounted || !_current) return;
      setState(() {
        _provider = null;
        _hasProvider = false;
      });
      context.pop();
    } catch (_) {
      if (!mounted || !_current) return;
      setState(() {
        _error = 'Unable to revoke access. Please try again.';
        _failures++;
      });
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  static const _sharingChoices = {
    'moods': ('Mood check-ins', 'With triggers and coping choices'),
    'journals': (
      'Journal entries',
      'Title, type, word count and date. Your writing is shared only when you review and send a copy. Recordings and transcripts stay private.',
    ),
    'quizzes': ('Assessment results', 'Scores and what they mean'),
    'notes': ('Provider notes', 'Let them add notes'),
  };

  Widget _choiceCard(Widget child) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );

  Widget _consentToggles() {
    final flags = _provider?['consent_flags'] as Map? ?? {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choose what this provider can access until you revoke access. Turn off a switch to stop sharing that data type.',
          style: AppTextStyles.body2.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        for (final entry in _sharingChoices.entries)
          _choiceCard(
            SwitchListTile.adaptive(
              key: ValueKey('consent-${entry.key}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text(entry.value.$1),
              subtitle: Text(entry.value.$2),
              value: flags[entry.key] == true,
              onChanged: _offline || _updatingConsent != null || _removing
                  ? null
                  : (value) => _updateConsent(entry.key, value),
            ),
          ),
        if (_updatingConsent != null) const LinearProgressIndicator(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) =>
      SecurityBlur(child: _buildProvider(context));

  Widget _buildProvider(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          _hasProvider
              ? 'Connection settings'
              : _hasPendingProvider
              ? 'Your provider'
              : 'Connect a provider',
        ),
        actions: [
          if (_hasPendingProvider &&
              !_hasProvider &&
              _provider?['verification_actor'] == 'provider')
            IconButton(
              tooltip: 'Invitation options',
              onPressed: _offline || _sending || _removing
                  ? null
                  : _showInvitationOptions,
              icon: const Icon(Icons.more_horiz),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 5.w),
          child: FadeIn(
            loading: _loading,
            child: _loading
                ? ScreenSkeleton()
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        2.sh,
                        if (!_hasProvider && !_hasPendingProvider) ...[
                          Text(
                            'Invite your provider',
                            style: Theme.of(
                              context,
                            ).textTheme.headlineSmall?.copyWith(fontSize: 24),
                          ),
                          1.sh,
                          Text(
                            'We email them an invitation. Nothing is shared until you choose.',
                            style: AppTextStyles.body1.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ],

                        3.sh,

                        if (_error != null) ...[
                          FriendlyError(
                            title: 'Something needs another look.',
                            message: _error!,
                            onRetry: _retry,
                            failureCount: _failures,
                          ),
                          3.sh,
                        ],
                        if (_hasProvider)
                          _therapistCard()
                        else if (_hasPendingProvider)
                          _pendingVerification()
                        else
                          _addTherapistForm(),

                        if (_hasProvider &&
                            _replacement != null &&
                            _provider?['link_id'] is int)
                          ProviderReplacementPanel(
                            key: ValueKey(
                              'provider-replacement-${_provider!['link_id']}',
                            ),
                            originalLinkId: _provider!['link_id'] as int,
                            state: _replacement!,
                            service: _settingsService,
                            onChanged: _loadProvider,
                          ),

                        4.sh,
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _addTherapistForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Name'),
        _inputField(controller: nameController, hintText: 'Their name'),

        2.sh,

        _label('Email'),
        _inputField(
          controller: emailController,
          hintText: 'name@clinic.com',
          keyboardType: TextInputType.emailAddress,
        ),

        2.sh,

        _invitationChoices(),
        2.sh,
        const SizedBox(height: 12),
        AppButton(
          isLoading: _sending,
          text: _sending ? 'Sending...' : 'Send invitation',
          onPressed: _offline || _sending ? null : _requestProvider,
        ),
      ],
    );
  }

  Widget _invitationChoices() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your sharing choices',
          style: AppTextStyles.heading3.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const Text(
          'All choices start off. You can connect without sharing wellness information and change your choices later.',
        ),
        for (final entry in _sharingChoices.entries)
          _choiceCard(
            SwitchListTile.adaptive(
              key: ValueKey('invitation-${entry.key}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text(entry.value.$1),
              subtitle: Text(entry.value.$2),
              value: _invitationFlags[entry.key]!,
              onChanged: _offline || _sending
                  ? null
                  : (value) =>
                        setState(() => _invitationFlags[entry.key] = value),
            ),
          ),
      ],
    );
  }

  Future<void> _editProviderEmail() async {
    if (!mounted || !_current) return;
    final original = _provider?['provider_email']?.toString() ?? '';
    var corrected = _correctionEmail ?? original;
    final formKey = GlobalKey<FormState>();
    final owner = LocalDbService().activeUserId,
        linkId = _provider?['link_id'] ?? _provider?['id'];
    final email = await showWellnessSheet<String>(
      context: context,
      builder: (dialogContext) => WellnessSheet(
        title: 'Correct provider email',
        children: [
          const Text(
            'Sending to the corrected address cancels the old invitation and replaces its code. Your sharing choices will stay the same.',
          ),
          SizedBox(height: dialogContext.cozyColors.wellness.gap),
          Form(
            key: formKey,
            child: TextFormField(
              initialValue: corrected,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Correct provider email',
              ),
              onChanged: (value) => corrected = value,
              validator: (value) {
                final email = (value ?? '').trim();
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
                    email.length > 190) {
                  return 'Enter a valid email address.';
                }
                if (email.toLowerCase() == original.toLowerCase()) {
                  return 'Enter a different email address.';
                }
                return null;
              },
            ),
          ),
          SizedBox(height: dialogContext.cozyColors.wellness.gap),
          WellnessAction(
            label: 'Send corrected invitation',
            filled: true,
            onPressed: () {
              if (formKey.currentState?.validate() == true) {
                Navigator.pop(dialogContext, corrected.trim());
              }
            },
          ),
          SizedBox(height: dialogContext.cozyColors.wellness.small),
          WellnessAction(
            label: 'Keep current invitation',
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
    if (owner != LocalDbService().activeUserId ||
        linkId != (_provider?['link_id'] ?? _provider?['id'])) {
      return;
    }
    if (email != null && mounted) {
      await _correctProviderEmail(email);
    }
  }

  Future<void> _correctProviderEmail(String email) async {
    if (!mounted || !_current) return;
    if (_sending || _removing || _hasProvider || _provider == null) return;
    final owner = LocalDbService().activeUserId;
    final linkId = (_provider!['link_id'] ?? _provider!['id']).toString();
    final name = _provider!['provider_name']?.toString() ?? '';
    final flags = Map<String, bool>.from(_invitationFlags);
    _correctionEmail = email;
    _retry = () => _correctProviderEmail(email);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await _settingsService.cancelProviderInvitation(linkId);
      if (!mounted || owner != LocalDbService().activeUserId) return;
    } on ApiException catch (e) {
      if (!mounted || owner != LocalDbService().activeUserId) return;
      if (e.statusCode == 409) {
        await _loadProvider();
        if (!mounted || !_current) return;
      }
      setState(() {
        _sending = false;
        _error = e.statusCode == 409
            ? 'Your provider already accepted. The connection has been refreshed.'
            : 'Unable to cancel the original invitation. Please retry.';
      });
      return;
    } catch (_) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = 'Unable to cancel the original invitation. Please retry.';
        });
      }
      return;
    }
    if (!mounted || owner != LocalDbService().activeUserId) return;
    _resendTimer?.cancel();
    _invitationExpiryTimer?.cancel();
    setState(() {
      _provider = null;
      _hasProvider = false;
      _resendSeconds = 0;
      emailController.text = email;
      nameController.text = name;
      _invitationFlags.addAll(flags);
      _sending = false;
      _correctionEmail = null;
    });
    await _requestProvider();
  }

  DateTime? get _invitationExpiresAt =>
      DateTime.tryParse(_provider?['invitation_expires_at']?.toString() ?? '');

  bool get _canShareInvitation =>
      !_hasProvider &&
      !_invitationExpired &&
      _provider?['verification_actor'] == 'provider' &&
      _provider?['invitation_code'] != null &&
      _invitationExpiresAt?.isAfter(DateTime.now()) == true;

  void _scheduleInvitationExpiry() {
    _invitationExpiryTimer?.cancel();
    final expires = _invitationExpiresAt;
    _invitationExpired = expires == null || !expires.isAfter(DateTime.now());
    if (expires != null && expires.isAfter(DateTime.now())) {
      _invitationExpiryTimer = Timer(expires.difference(DateTime.now()), () {
        if (mounted) setState(() => _invitationExpired = true);
      });
    }
  }

  Future<void> _copyInvitationCode() async {
    if (!mounted || !_current) return;
    if (!_canShareInvitation || _sending) return;
    await Clipboard.setData(
      ClipboardData(text: _provider!['invitation_code'].toString()),
    );
    if (mounted) {
      AppSnackbar.show(
        context,
        AppSnackbar.fromLegacy(content: const Text('Connection code copied.')),
      );
    }
  }

  Future<void> _shareInvitation() async {
    if (!mounted || !_current) return;
    if (!_canShareInvitation || _sending) return;
    final box = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text:
              'I invited you to connect as my provider on Cozy Health. '
              'Sign in or register using ${_provider!['provider_email']}, then choose Accept patient invitation.\n'
              'Connection code: ${_provider!['invitation_code']}\n'
              'Expires: ${_invitationExpiresAt!.toUtc()}\n'
              '${_provider!['invitation_portal_url']}',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          AppSnackbar.fromLegacy(
            content: const Text(
              'Unable to open sharing. You can copy the code instead.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _showInvitationOptions() => showWellnessSheet<void>(
    context: context,
    builder: (sheet) {
      void run(Future<void> Function() action) {
        Navigator.pop(sheet);
        action();
      }

      return WellnessSheet(
        title: 'Your invitation',
        showClose: false,
        children: [
          if (_canShareInvitation)
            WellnessSheetOption(
              icon: Icons.arrow_upward,
              label: _resendSeconds > 0
                  ? 'Resend in ${_resendSeconds}s'
                  : 'Resend invitation',
              subtitle: 'Sends a new code.',
              onPressed: _resendSeconds > 0
                  ? null
                  : () => run(_requestProvider),
            ),
          WellnessSheetOption(
            icon: Icons.person_outline,
            label: 'Wrong provider email?',
            subtitle: 'Cancels the old invitation.',
            onPressed: () => run(_editProviderEmail),
          ),
          WellnessSheetOption(
            icon: Icons.lock_outline,
            label: 'Cancel request',
            onPressed: () => run(_removeProvider),
          ),
          WellnessAction(label: 'Close', onPressed: () => Navigator.pop(sheet)),
        ],
      );
    },
  );

  Widget _pendingInvitation() {
    final email = _provider?['provider_email']?.toString() ?? '';
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final chosen = [
      for (final entry in _sharingChoices.entries)
        if (_invitationFlags[entry.key] == true) entry.value.$1,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Waiting for your provider',
          style: text.headlineSmall?.copyWith(fontSize: 24),
        ),
        const SizedBox(height: 8),
        Text(
          _provider?['invitation_sent_at'] == null
              ? 'The invitation email could not be queued. Resend it to $email or cancel this request.'
              : 'They sign in with $email and enter this code in their dashboard to connect.',
          style: text.bodyMedium?.copyWith(color: muted),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            border: AppSurface.border(context),
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: _canShareInvitation
                ? [
                    const Text('Your connection code'),
                    const SizedBox(height: 8),
                    SelectableText(
                      _provider!['invitation_code'].toString(),
                      key: const ValueKey('provider-invitation-code'),
                      style: text.headlineLarge?.copyWith(
                        color: wellnessAccentInk(context),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Expires ${DateFormat('d MMMM, HH:mm').format(_invitationExpiresAt!.toLocal())}',
                      style: text.bodySmall,
                    ),
                    TextButton(
                      onPressed: _sending ? null : _copyInvitationCode,
                      child: const Text('Copy code'),
                    ),
                  ]
                : [
                    Text(
                      _invitationExpiresAt != null && _invitationExpired
                          ? 'This connection code has expired. Resend the invitation to get a new code.'
                          : 'Resend the invitation to get a code you can copy or share.',
                      textAlign: TextAlign.center,
                    ),
                  ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          chosen.isEmpty
              ? 'You have not chosen to share anything.'
              : 'Shared once they connect: ${chosen.join(', ')}.',
          textAlign: TextAlign.center,
          style: text.bodySmall,
        ),
        const SizedBox(height: 24),
        if (_canShareInvitation && _provider?['invitation_sent_at'] != null)
          AppButton(
            text: 'Share invitation',
            isLoading: _sending,
            onPressed: _sending ? null : _shareInvitation,
          )
        else
          AppButton(
            text: _resendSeconds > 0
                ? 'Resend in ${_resendSeconds}s'
                : 'Resend invitation',
            isLoading: _sending,
            onPressed: _offline || _sending || _removing || _resendSeconds > 0
                ? null
                : _requestProvider,
          ),
        TextButton(
          onPressed: _sending || _removing ? null : _loadProvider,
          child: const Text('Check connection status'),
        ),
      ],
    );
  }

  Widget _pendingVerification() {
    if (_provider?['verification_actor'] == 'provider') {
      return _pendingInvitation();
    }
    final email = _provider?['provider_email']?.toString() ?? '';
    final name = _provider?['provider_name']?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(4.w),
          decoration: BoxDecoration(
            border: AppSurface.border(context),
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? 'Pending Therapist' : name,
                style: AppTextStyles.body1.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              1.sh,
              Text(
                email,
                style: AppTextStyles.body2.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              1.sh,
              Text(
                'Pending verification',
                style: AppTextStyles.body2.copyWith(
                  color: AppColors.warmOrange,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        3.sh,

        _label('Verification Code'),
        _inputField(controller: codeController, hintText: 'Enter code'),

        4.sh,

        AppButton(
          isLoading: _verifying,
          text: _verifying ? 'Verifying...' : 'Verify Provider',
          onPressed: _offline || _verifying ? null : _verifyProvider,
        ),

        2.sh,

        AppButton(
          isLoading: _removing,
          text: _removing ? 'Removing...' : 'Cancel Request',
          onPressed: _offline || _removing ? null : _removeProvider,
          isOutlined: true,
        ),
      ],
    );
  }

  Widget _therapistCard() {
    final name = _provider?['provider_name']?.toString() ?? 'Therapist';
    final email = _provider?['provider_email']?.toString() ?? '';
    final phone = _provider?['provider_phone']?.toString() ?? '';

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(4.w),
          decoration: BoxDecoration(
            border: AppSurface.border(context),
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.12),
                child: Text(
                  name
                      .replaceFirst(RegExp(r'^Dr\.?\s+'), '')
                      .characters
                      .take(1)
                      .toString()
                      .toUpperCase(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: wellnessAccentInk(context),
                  ),
                ),
              ),

              4.sw,

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTextStyles.body1.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    0.8.sh,
                    Text(
                      email,
                      style: AppTextStyles.body2.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (phone.isNotEmpty) ...[
                      0.8.sh,
                      Text(
                        phone,
                        style: AppTextStyles.body2.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    0.8.sh,
                    Text(
                      _provider?['provider_verified'] == true
                          ? 'Connected · verified'
                          : 'Connected · verification pending',
                      style: AppTextStyles.body2.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        3.sh,

        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            'What they can see',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        _consentToggles(),

        WellnessPanel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.format_list_bulleted_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Provider access log'),
            subtitle: const Text('See what they opened.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProviderAccessLogScreen(
                  settingsService: widget.settingsService,
                ),
              ),
            ),
          ),
        ),

        3.sh,

        Center(
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: _offline || _removing || _updatingConsent != null
                ? null
                : _confirmRevoke,
            child: Text(_removing ? 'Revoking access…' : 'Revoke access'),
          ),
        ),
      ],
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 1.h),
      child: Text(
        text,
        style: AppTextStyles.body2.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      readOnly: _offline,
      controller: controller,
      keyboardType: keyboardType,
      style: AppTextStyles.body1.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: AppTextStyles.body2.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.8.h),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }
}
