import '../../../../core/widgets/state_art.dart';
import '../../../../core/widgets/blocking_layout.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/motion_widgets.dart';
import 'dart:async';
import '../../../../core/storage/token_storage.dart';
import 'emergency_email_panel.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/theme/cozy_colors.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/routing/app_router.dart';

import '../../../../core/models/next_of_kin_contact.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/theme/app_surface.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../data/next_of_kin_repository.dart';
import '../../services/crisis_launcher.dart';

class NextOfKinPanel extends StatefulWidget {
  const NextOfKinPanel({
    super.key,
    this.repository,
    this.launcher = const CrisisLauncher(),
    this.share,
    this.setup = false,
    this.afterMood = false,
    this.startAdding = false,
  });
  final NextOfKinRepository? repository;
  final CrisisLauncher launcher;
  final Future<void> Function(ShareParams)? share;
  final bool setup;
  final bool afterMood;
  final bool startAdding;

  static const helpMessage =
      'I need support right now. Please call me or check on me as soon as you can.';

  static Future<void> reachSomeone(BuildContext context) async {
    final owner = LocalDbService().activeUserId;
    NextOfKinContact? contact;
    if (owner?.startsWith('guest_') != true) {
      try {
        contact = await NextOfKinRepository().load();
      } catch (_) {
        // Sharing can still open when saved contact details are unavailable.
      }
    }
    if (!context.mounted || owner != LocalDbService().activeUserId) return;
    if (contact != null) {
      await context.push(AppRouter.crisisContact);
    } else {
      await shareHelpMessage(context);
    }
  }

  static Future<void> shareHelpMessage(
    BuildContext context, {
    Future<void> Function(ShareParams)? share,
  }) async {
    final anchor = context.findRenderObject();
    final params = ShareParams(
      text: helpMessage,
      sharePositionOrigin: anchor is RenderBox && anchor.hasSize
          ? anchor.localToGlobal(Offset.zero) & anchor.size
          : null,
    );
    try {
      if (share != null) {
        await share(params);
      } else {
        await SharePlus.instance.share(params);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open sharing. Try again.')),
        );
      }
    }
  }

  @override
  State<NextOfKinPanel> createState() => _NextOfKinPanelState();
}

class AddTrustedContact extends StatefulWidget {
  const AddTrustedContact({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  State<AddTrustedContact> createState() => _AddTrustedContactState();
}

class _AddTrustedContactState extends State<AddTrustedContact> {
  late final _owner = LocalDbService().activeUserId;
  late final _missingContact = _checkContact();

  Future<bool> _checkContact() async {
    if (_owner == null || _owner.startsWith('guest_')) return true;
    try {
      return await NextOfKinRepository().load() == null;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _missingContact,
    builder: (context, snapshot) {
      if (snapshot.data != true || _owner != LocalDbService().activeUserId) {
        return const SizedBox.shrink();
      }
      return AppButton(
        text: 'Add someone you trust',
        role: AppButtonRole.tertiary,
        onPressed:
            widget.onPressed ??
            () => context.push('${AppRouter.crisisContact}?add=true'),
      );
    },
  );
}

class _NextOfKinPanelState extends State<NextOfKinPanel> {
  static const helpMessage = NextOfKinPanel.helpMessage;
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _relationship = TextEditingController();
  final _message = TextEditingController(text: helpMessage);
  late final _repository = widget.repository ?? NextOfKinRepository();
  late final _scope = LocalDbService().boxName(
    LocalDbService.userSettingsBoxName,
  );
  NextOfKinContact? _contact;
  bool _loading = true, _editing = false, _review = false, _busy = false;
  String? _error;
  bool? _failedSms;
  bool _loadFailed = false;
  bool _showEmail = false;
  StreamSubscription<void>? _clearing, _accounts;
  bool _sessionEnded = false;
  bool get _guest => _repository.isGuestSession;
  bool get _active =>
      mounted &&
      !_sessionEnded &&
      _scope == LocalDbService().boxName(LocalDbService.userSettingsBoxName);

  @override
  void initState() {
    super.initState();
    _clearing = TokenStorage.sessionClearing.listen((_) => _endSession());
    _accounts = LocalDbService().accountChanges.listen((_) {
      if (!_active) {
        _endSession();
      }
    });
    _load();
    _editing = widget.setup || widget.startAdding;
  }

  void _endSession() {
    if (!mounted || _sessionEnded) return;
    setState(() {
      _sessionEnded = true;
      _contact = null;
      _name.clear();
      _phone.clear();
      _relationship.clear();
      _message.clear();
      _review = false;
      _editing = false;
    });
  }

  Future<void> _load() async {
    if (_guest) {
      setState(() => _loading = false);
      return;
    }
    bool loaded = false;
    try {
      final contact = await _repository.load();
      if (!mounted || !_active) return;
      setState(() {
        _contact = contact;
        _loading = false;
        _loadFailed = false;
      });
      loaded = true;
      await _repository.refresh();
      final refreshed = await _repository.load();
      if (_active && !_editing && !_review && !_busy) {
        setState(() => _contact = refreshed);
      }
    } catch (_) {
      if (_active) {
        setState(() {
          _loading = false;
          _loadFailed = !loaded;
        });
      }
    }
  }

  @override
  void dispose() {
    unawaited(_clearing?.cancel());
    unawaited(_accounts?.cancel());
    for (final controller in [_name, _phone, _relationship, _message]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _edit() {
    _name.text = _contact?.name ?? '';
    _phone.text = _contact?.phone ?? '';
    _relationship.text = _contact?.relationship ?? '';
    setState(() {
      _editing = true;
      _error = null;
      _failedSms = null;
    });
  }

  Future<void> _save() async {
    if (_busy || !_active) return;
    if (_guest) {
      final signIn = await confirmWellnessAction(
        context,
        title: 'Sign in to save a contact',
        message: 'You can still share a help message as a guest.',
        action: 'Sign in',
        destructive: false,
        cancel: 'Not now',
      );
      if (signIn && mounted && _active) context.push(AppRouter.login);
      return;
    }
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final contact = NextOfKinContact(
      name: _name.text.trim(),
      phone: NextOfKinContact.normalizePhone(_phone.text),
      relationship: _relationship.text.trim(),
    );
    try {
      await _repository.save(contact);
      if (mounted && widget.setup && _active) {
        context.go(AppRouter.home);
        return;
      }
      if (_active) {
        setState(() {
          _contact = contact;
          _editing = false;
          _message.text = helpMessage;
        });
      }
    } catch (_) {
      if (_active) {
        setState(
          () => _error = 'Could not save your contact. Please try again.',
        );
      }
    } finally {
      if (_active) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String action) async =>
      await showWellnessSheet<bool>(
        context: context,
        builder: (context) => WellnessSheet(
          title: '',
          showClose: false,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            WellnessPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _contact!.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(_contact!.phone),
                ],
              ),
            ),
            const SizedBox(height: 16),
            WellnessAction(
              label: action,
              filled: true,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: 8),
            WellnessAction(
              label: 'Cancel',
              onPressed: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _remove() async {
    if (_busy || !_active) return;
    setState(() => _busy = true);
    try {
      if (!await _confirm('Remove next of kin?', 'Remove') || !_active) return;
      await _repository.save(null);
      if (_active) {
        setState(() {
          _contact = null;
          _editing = false;
          _error = null;
          _failedSms = null;
          _message.text = helpMessage;
        });
      }
    } catch (_) {
      if (_active) {
        setState(
          () => _error = 'Could not remove your contact. Please try again.',
        );
      }
    } finally {
      if (_active) setState(() => _busy = false);
    }
  }

  Future<void> _replace() async {
    if (_busy || !_active) return;
    if (await _confirm('Replace next of kin?', 'Replace') && _active) {
      _edit();
    }
  }

  Future<void> _launch(bool sms) async {
    if (_busy || !_active || _contact == null) return;
    if (sms && _message.text.trim().isEmpty) {
      setState(() => _error = 'Enter a message before opening Messages.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _failedSms = null;
    });
    try {
      if (!sms &&
          (!await _confirm('Call your next of kin?', 'Call') || !_active)) {
        return;
      }
      final result = sms
          ? await widget.launcher.sendSms(
              _contact!.phone,
              body: _message.text.trim(),
            )
          : await widget.launcher.callPhone(_contact!.phone);
      if (!mounted || !_active) return;
      setState(() {
        if (result != LaunchResult.success) {
          _failedSms = sms;
          _error = sms
              ? 'Could not open Messages. Your message is still here. Retry or copy the details below.'
              : 'Could not open your phone app. Retry or copy the number below.';
        }
      });
      if (result == LaunchResult.success) {
        AppSnackbar.show(
          context,
          SnackBar(
            content: Text(
              sms
                  ? 'Messages opened. Press Send there to send your request. Delivery cannot be confirmed here.'
                  : 'Phone app opened. Complete the call there.',
            ),
          ),
        );
      }
    } catch (_) {
      if (_active) {
        setState(() {
          _failedSms = sms;
          _error = 'Could not open the app. Retry or copy the details below.';
        });
      }
    } finally {
      if (_active) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_active) {
      return Scaffold(
        appBar: AppBar(title: const Text('Next of kin')),
        body: BlockingLayout(
          art: const StateArt(icon: Icons.person_outline),
          title: 'Account changed',
          message: 'Reopen this page to continue with your current account.',
          actions: [
            AppButton(
              text: 'Go back',
              onPressed: () => Navigator.maybePop(context),
            ),
          ],
        ),
      );
    }
    final contact = _contact;
    final theme = Theme.of(context);
    final wellness = context.cozyColors.wellness;
    final outfit = AppTextStyles.heading2.fontFamily;
    final contactCard = wellness.accentPanel(theme.colorScheme);
    final phoneInk = context.cozyColors.recording.controlColor(
      theme.colorScheme.onSurface,
      contactCard,
      theme.colorScheme.onSurface,
    );
    final emailOptions = AppButton(
      key: const ValueKey('emergency-email-options'),
      text: 'Email contact options',
      isOutlined: true,
      onPressed: () => setState(() => _showEmail = !_showEmail),
    );
    final empty = contact == null && !_editing && !_loading && !_loadFailed;
    // A short or large-text screen has no room to pin three buttons, so they
    // scroll with the page there.
    final pinned =
        MediaQuery.sizeOf(context).height >= 600 &&
        MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    final emptyActions = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        AppButton(text: 'Add someone you trust', onPressed: _edit),
        AppButton(
          text: 'Reach someone you trust',
          role: AppButtonRole.secondary,
          onPressed: () =>
              NextOfKinPanel.shareHelpMessage(context, share: widget.share),
        ),
        if (!_guest)
          AppButton(
            key: const ValueKey('emergency-email-options'),
            text: 'Email contact options',
            role: AppButtonRole.tertiary,
            onPressed: () => setState(() => _showEmail = !_showEmail),
          ),
      ],
    );
    return Scaffold(
      bottomNavigationBar: empty && pinned
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: emptyActions,
            )
          : null,
      appBar: AppBar(
        title: const Text('Next of kin'),
        automaticallyImplyLeading: !widget.setup,
        titleSpacing: widget.setup ? context.cozyColors.wellness.page : null,
      ),
      body: SafeArea(
        child: FadeIn(
          loading: _loading,
          child: _loading
              ? const ScreenSkeleton()
              : _loadFailed
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Could not load your next of kin. Your saved data has not been changed.',
                        ),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Retry loading'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.all(context.cozyColors.wellness.page),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.setup && !widget.afterMood)
                        Text(
                          'Step 2 of 2',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      if (!widget.setup)
                        Text(
                          'Reach someone you trust',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      const SizedBox(height: 12),
                      Text(
                        'You choose who to contact. This does not dispatch emergency assistance.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 24),
                      if (_editing)
                        const Text(
                          'Only add someone who is okay being contacted.',
                        ),
                      const SizedBox(height: 12),
                      if (_editing) ...[
                        if (!widget.setup)
                          Text(
                            contact == null
                                ? 'Add your next of kin'
                                : 'Edit next of kin',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        const SizedBox(height: 16),
                        Form(
                          key: _form,
                          onChanged: () => _editing = true,
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _name,
                                maxLength: 100,
                                decoration: const InputDecoration(
                                  labelText: 'Name',
                                  counterText: '',
                                ),
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                    ? 'Enter their name'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _relationship,
                                maxLength: 100,
                                decoration: const InputDecoration(
                                  labelText: 'Relationship (optional)',
                                  counterText: '',
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _phone,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  labelText: 'International phone number',
                                  helperText: 'Include + and the country code',
                                  helperMaxLines: 2,
                                ),
                                validator: (value) =>
                                    NextOfKinContact.validPhone(value ?? '')
                                    ? null
                                    : 'Enter a number with + and its country code',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        AppButton(
                          onPressed: _busy ? null : _save,
                          text: _busy ? 'Saving…' : 'Save next of kin',
                        ),
                        if (contact != null)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() => _editing = false),
                            child: const Text('Cancel'),
                          ),
                      ] else if (contact != null) ...[
                        Material(
                          shape: AppSurface.shape(
                            context,
                            BorderRadius.circular(16),
                          ),
                          color: contactCard,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  contact.name,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontFamily: outfit,
                                  ),
                                ),
                                if (contact.relationship.isNotEmpty)
                                  Text(contact.relationship),
                                SelectableText(
                                  contact.phone,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontFamily: outfit,
                                    color: phoneInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_review) ...[
                          const Text('Review your help request'),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _message,
                            maxLines: null,
                            minLines: 3,
                            maxLength: 1000,
                            decoration: const InputDecoration(
                              labelText: 'Message',
                            ),
                          ),
                          const Text(
                            'This opens your messaging app. You must press Send there. Cozy Health cannot confirm sending or delivery.',
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            onPressed: _busy ? null : () => _launch(true),
                            text: 'Open Messages',
                          ),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _review = false;
                                    _error = null;
                                    _failedSms = null;
                                  }),
                            child: const Text('Cancel'),
                          ),
                        ] else ...[
                          AppButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _review = true;
                                    _error = null;
                                    _failedSms = null;
                                  }),
                            text: 'Prepare help message',
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            isOutlined: true,
                            onPressed: _busy ? null : () => _launch(false),
                            text: 'Call next of kin',
                          ),
                          SizedBox(height: wellness.small),
                          emailOptions,
                          if (_showEmail) const EmergencyEmailPanel(),
                          SizedBox(height: wellness.section),
                          const Divider(),
                          Text(
                            'Manage contact',
                            style: theme.textTheme.titleMedium,
                          ),
                          SizedBox(height: wellness.small),
                          AppButton(
                            role: AppButtonRole.secondary,
                            onPressed: _busy ? null : _edit,
                            text: 'Edit next of kin',
                          ),
                          SizedBox(height: wellness.small),
                          WellnessDestructiveAction(
                            onPressed: _busy
                                ? null
                                : NextOfKinRepository.hardRequired
                                ? _replace
                                : _remove,
                            label: NextOfKinRepository.hardRequired
                                ? 'Replace next of kin'
                                : 'Remove next of kin',
                          ),
                        ],
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Semantics(liveRegion: true, child: Text(_error!)),
                        if (_failedSms != null) ...[
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _launch(_failedSms!),
                            child: const Text('Try again'),
                          ),
                          TextButton(
                            onPressed: () => Clipboard.setData(
                              ClipboardData(text: contact!.phone),
                            ),
                            child: const Text('Copy number'),
                          ),
                          if (_failedSms == true)
                            TextButton(
                              onPressed: () => Clipboard.setData(
                                ClipboardData(text: _message.text),
                              ),
                              child: const Text('Copy message'),
                            ),
                        ],
                      ],
                      // Guests and first-time setup need these too.
                      if (empty && !pinned) ...[
                        SizedBox(height: wellness.section),
                        emptyActions,
                      ],
                      if (!_guest &&
                          !widget.setup &&
                          (_editing || contact == null || _review)) ...[
                        SizedBox(height: wellness.section),
                        if (!empty) emailOptions,
                        if (_showEmail) const EmergencyEmailPanel(),
                      ],
                      if (widget.setup &&
                          !NextOfKinRepository.hardRequired) ...[
                        SizedBox(height: wellness.small),
                        Text(
                          'You can add a contact later in Settings.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          text: 'Skip for now',
                          role: AppButtonRole.tertiary,
                          onPressed: () async {
                            await _repository.skipSetup(
                              afterMood: widget.afterMood,
                            );
                            if (context.mounted && _active) {
                              context.go(AppRouter.home);
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
