import '../theme/cozy_colors.dart';
import 'app_scroll_body.dart';
import 'state_art.dart';
import 'blocking_layout.dart';
import 'cozy_dialog.dart';
import 'wellness_panel.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../routing/app_router.dart';
import '../services/legal_documents.dart';
import '../services/consent_service.dart';
import '../services/consent_refresh_signal.dart';
import '../services/feature_flags_service.dart';
import '../services/legal_notice_preferences.dart';
import '../storage/token_storage.dart';
import 'skeleton_loader.dart';
import 'startup_cover.dart';
import '../../features/auth/data/auth_service.dart';

class ConsentGate extends StatefulWidget {
  const ConsentGate({
    super.key,
    required this.child,
    this.service,
    this.observeRoutes = true,
    this.forceBlocking = false,
    this.flags,
  });
  final Widget child;
  final ConsentService? service;
  final bool observeRoutes;
  final bool forceBlocking;
  final FeatureFlagsService? flags;
  @override
  State<ConsentGate> createState() => _ConsentGateState();
}

class _ConsentGateState extends State<ConsentGate> with WidgetsBindingObserver {
  late final ConsentService _service;
  ConsentState? _state;
  String? _session;
  bool _loading = false, _busy = false;
  bool _verified = false;
  bool _requiredByServer = false;
  FeatureFlagsService? _flags;
  int _request = 0;
  StreamSubscription<void>? _clearing, _sessions;
  String? _loadError;
  String? _error;
  String? _noticeError;
  final _noticePreferences = const LegalNoticePreferences();
  final Set<String> _dismissed = {};
  final Set<String> _healthChoices = {};
  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ConsentService();
    _flags =
        widget.flags ??
        (widget.service == null ? FeatureFlagsService.instance : null);
    _verified = !widget.forceBlocking && _flags?.consentEnforcement == false;
    _flags?.addListener(_configurationChanged);
    consentRefreshSignal.addListener(_consentRequired);
    _clearing = TokenStorage.sessionClearing.listen((_) => _invalidate());
    _sessions = TokenStorage.sessionChanges.listen((_) {
      _invalidate();
      _refresh();
    });
    WidgetsBinding.instance.addObserver(this);
    if (widget.observeRoutes) {
      AppRouter.router.routeInformationProvider.addListener(_routeChanged);
    }
    _refresh();
  }

  Future<void> _routeChanged() async {
    if (mounted) {
      setState(() {}); // Rebuild to expose crisis routes immediately.
    }
    final token = await TokenStorage().getToken();
    if (token != _session && mounted) {
      setState(() {
        _state = null;
        _healthChoices.clear();
        _dismissed.clear();
      });
    }
    if (token == null && mounted) {
      setState(() {
        _state = null;
        _session = null;
        _dismissed.clear();
      });
    }
    if (token != null && token != _session) await _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (_loading) return;
    final request = ++_request;
    final generation = TokenStorage.generation;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final result = await _service
          .load(
            onPolicy: (blocking) {
              if (blocking &&
                  mounted &&
                  _loading &&
                  request == _request &&
                  generation == TokenStorage.generation &&
                  (_state == null || !_state!.enforceBlocking)) {
                setState(() => _verified = false);
              }
              if (!blocking &&
                  !widget.forceBlocking &&
                  !_requiredByServer &&
                  mounted &&
                  _loading &&
                  request == _request &&
                  generation == TokenStorage.generation) {
                setState(() => _verified = true);
              }
            },
          )
          .timeout(const Duration(seconds: 15));
      Set<String> dismissed = {};
      if (result != null) {
        try {
          dismissed = await _noticePreferences.dismissed(result);
        } catch (_) {
          // Optional preferences must never prevent a required consent review.
        }
      }
      final token = await TokenStorage().getToken();
      if (mounted &&
          request == _request &&
          generation == TokenStorage.generation) {
        setState(() {
          _state = result;
          _dismissed.addAll(dismissed);
          _session = token;
          final unavailable =
              result != null &&
              (result.enforceBlocking ||
                  widget.forceBlocking ||
                  _requiredByServer) &&
              !result.requiredDocumentsAvailable;
          _verified = !unavailable;
          if (unavailable) {
            _loadError =
                'Required consent documents are unavailable. Please try again.';
          }
        });
      }
    } catch (_) {
      if (mounted &&
          request == _request &&
          generation == TokenStorage.generation) {
        setState(() {
          if (!_verified) _state = null;
          _loadError =
              'Could not check your consent. Check your connection and retry.';
        });
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  void _invalidate() {
    if (!mounted) return;
    setState(() {
      _request++;
      _loading = false;
      _requiredByServer = false;
      _verified = !widget.forceBlocking && _flags?.consentEnforcement == false;
      _state = null;
      _session = null;
      _busy = false;
      _error = null;
      _noticeError = null;
      _loadError = null;
      _dismissed.clear();
      _healthChoices.clear();
    });
  }

  void _consentRequired() {
    _invalidate();
    _requiredByServer = true;
    _verified = false;
    _refresh();
  }

  void _configurationChanged() {
    if (!mounted) return;
    if (_flags?.consentEnforcement == true &&
        (_state == null || !_state!.enforceBlocking)) {
      setState(() {
        _request++;
        _loading = false;
        _verified = false;
      });
    }
    if (_flags?.consentEnforcement == false &&
        !widget.forceBlocking &&
        !_requiredByServer) {
      setState(() => _verified = true);
    }
    _refresh();
  }

  Future<void> _review(ConsentDocument doc) async {
    final state = _state;
    final generation = TokenStorage.generation;
    await showDialog<void>(
      context: context,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => CozyDialog(
        scrollable: true,
        title: Text(doc.title),
        content: SingleChildScrollView(
          child: Text(
            doc.reviewable
                ? doc.content!
                : 'This document is still a draft. We will notify you when the approved text is published.',
          ),
        ),
        actions: [
          if (doc.url != null)
            TextButton(
              onPressed: () => LegalDocuments.open(doc.url),
              child: const Text('Read online'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (doc.reviewable)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                if (identical(state, _state) &&
                    generation == TokenStorage.generation) {
                  _accept(doc);
                }
              },
              child: const Text('Accept'),
            ),
        ],
      ),
    );
  }

  Future<void> _accept(ConsentDocument doc) async {
    if (_busy || _state == null) return;
    final generation = TokenStorage.generation;
    final state = _state!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _service.accept(state, doc);
      if (mounted && generation == TokenStorage.generation) setState(() {});
    } catch (_) {
      if (mounted && generation == TokenStorage.generation) {
        setState(() => _error = 'Could not save your choice. Please retry.');
      }
    } finally {
      if (mounted && generation == TokenStorage.generation) {
        setState(() => _busy = false);
      }
    }
  }

  /// Saves each document's own consent, one after the other.
  Future<void> _acceptAll(List<ConsentDocument> documents) async {
    for (final doc in documents) {
      await _accept(doc);
      if (!mounted || _error != null) return;
    }
  }

  Future<void> _dismissNotice(ConsentDocument document) async {
    final state = _state;
    if (state == null || _busy) return;
    final generation = TokenStorage.generation;
    setState(() {
      _busy = true;
      _noticeError = null;
    });
    try {
      await _noticePreferences.dismiss(state.ownerId, document);
      if (mounted &&
          identical(state, _state) &&
          generation == TokenStorage.generation) {
        setState(
          () => _dismissed.add(LegalNoticePreferences.noticeId(document)),
        );
      }
    } catch (_) {
      if (mounted &&
          identical(state, _state) &&
          generation == TokenStorage.generation) {
        setState(
          () => _noticeError =
              'Could not remember this dismissal. Please try again.',
        );
      }
    } finally {
      if (mounted && generation == TokenStorage.generation) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    _flags?.removeListener(_configurationChanged);
    consentRefreshSignal.removeListener(_consentRequired);
    _clearing?.cancel();
    _sessions?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (widget.observeRoutes) {
      AppRouter.router.routeInformationProvider.removeListener(_routeChanged);
    }
    super.dispose();
  }

  Future<void> _logOut() async {
    await AuthService().logout();
    if (mounted) AppRouter.router.go(AppRouter.login);
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.observeRoutes
        ? AppRouter.router.routeInformationProvider.value.uri.path
        : '';
    if ({
          AppRouter.crisisHub,
          AppRouter.crisisOverlay,
          AppRouter.crisisFollowUp,
        }.contains(path) ||
        {
          AppRouter.ageAuthorization,
          AppRouter.accountDeletion,
          AppRouter.helpSupport,
          AppRouter.supportInbox,
          AppRouter.privacyRequests,
          AppRouter.reportProblem,
          AppRouter.feedback,
          AppRouter.legalHub,
          AppRouter.termsPolicies,
          AppRouter.about,
          AppRouter.emailSettings,
          AppRouter.login,
          AppRouter.welcome,
          AppRouter.createAccount,
          AppRouter.forgotPassword,
        }.contains(path) ||
        path == AppRouter.breathing ||
        path == AppRouter.grounding) {
      return widget.child;
    }
    if (!_verified) {
      StartupCover.retryWith(context, _refresh);
      if (_loading) return const Scaffold(body: ScreenSkeleton());
      StartupCover.ready(context);
      return Scaffold(
        body: BlockingLayout(
          title: "We couldn't load this",
          message: _loadError ?? 'Check your connection and try again.',
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: _refresh,
              child: const Text('Try again'),
            ),
            if (widget.observeRoutes) ...[
              TextButton(
                onPressed: () => AppRouter.router.go(AppRouter.crisisHub),
                child: const Text('Get urgent support'),
              ),
              TextButton(onPressed: _logOut, child: const Text('Log out')),
            ],
          ],
        ),
      );
    }
    final pending = _state?.pending ?? [];
    final required = pending
        .where(
          (doc) =>
              _state!.blocking(doc) ||
              ((widget.forceBlocking || _requiredByServer) &&
                  doc.required &&
                  doc.reviewable),
        )
        .toList();
    if (required.isNotEmpty) {
      StartupCover.ready(context);
      final doc = required.first;
      final together = required.length > 1;
      // The health consent box is needed whenever that document is on screen.
      final health = (together ? required : [doc])
          .where((item) => item.type == 'health_data')
          .firstOrNull;
      final theme = Theme.of(context);
      final updated = _state!.records.any(
        (record) =>
            record['document_type'] == doc.type &&
            record['version'] != doc.version,
      );
      final w = context.cozyColors.wellness;
      return Scaffold(
        backgroundColor: w.canvas(
          theme.brightness,
          MediaQuery.highContrastOf(context),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: w.onboardingContentWidth),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: AppScrollBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.observeRoutes)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: _busy ? null : _logOut,
                            child: const Text('Log out'),
                          ),
                        ),
                      const Spacer(),
                      const Center(
                        child: StateArt(icon: Icons.description_outlined),
                      ),
                      SizedBox(height: w.contentGap),
                      Text(
                        updated
                            ? 'Our terms have changed'
                            : together
                            ? 'Before you continue'
                            : doc.title,
                        textAlign: TextAlign.center,
                        style: w.entryHeading(context),
                      ),
                      SizedBox(height: w.small),
                      Text(
                        updated
                            ? 'Review what changed, then accept to continue.'
                            : together
                            ? 'Read these, then accept to continue.'
                            : 'Read this, then accept to continue.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      SizedBox(height: w.section),
                      const Spacer(),
                      if (together)
                        for (final item in required)
                          Card(
                            child: ListTile(
                              leading: const Icon(Icons.description_outlined),
                              title: Text(item.title),
                              subtitle: const Text('Tap to read'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: _busy ? null : () => _review(item),
                            ),
                          ),
                      if (!together)
                        WellnessPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (updated)
                                Text(
                                  doc.title,
                                  style: theme.textTheme.titleMedium,
                                ),
                              SizedBox(height: w.small),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight:
                                      MediaQuery.sizeOf(context).height * .25,
                                ),
                                child: SingleChildScrollView(
                                  child: Text(
                                    doc.content!,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: w.primaryText(context),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      if (!together && doc.url != null)
                        TextButton(
                          onPressed: () => LegalDocuments.open(doc.url),
                          child: const Text('Read online'),
                        ),
                      if (health != null)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: _healthChoices.contains(health.version),
                          title: const Text(
                            'I explicitly consent to the health-data processing described above.',
                          ),
                          onChanged: _busy
                              ? null
                              : (value) => setState(() {
                                  if (value == true) {
                                    _healthChoices.add(health.version);
                                  } else {
                                    _healthChoices.remove(health.version);
                                  }
                                }),
                        ),
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: Size.fromHeight(w.buttonHeight),
                        ),
                        onPressed:
                            _busy ||
                                (health != null &&
                                    !_healthChoices.contains(health.version))
                            ? null
                            : () => together
                                  ? _acceptAll(required)
                                  : _accept(doc),
                        child: Text(_busy ? 'Saving…' : 'Accept'),
                      ),
                      TextButton(
                        onPressed: () =>
                            AppRouter.router.go(AppRouter.crisisHub),
                        child: const Text('Get urgent support'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    final notices = (_state?.updates ?? <ConsentDocument>[])
        .where((doc) => !_dismissed.contains('${doc.type}:${doc.version}'))
        .toList();
    if (notices.isEmpty) return widget.child;
    final doc = notices.first;
    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: MaterialBanner(
            content: Text(
              _noticeError ??
                  '${doc.title} has a new version. Review what changed.',
            ),
            actions: [
              TextButton(
                onPressed: () => _review(doc),
                child: const Text('Review'),
              ),
              TextButton(
                onPressed: _busy ? null : () => _dismissNotice(doc),
                child: const Text('Dismiss'),
              ),
            ],
          ),
        ),
        Expanded(child: widget.child),
      ],
    );
  }
}
