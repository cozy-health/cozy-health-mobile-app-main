import 'widgets/blocking_layout.dart';
import 'widgets/cozy_dialog.dart';
import 'package:flutter/material.dart';
import 'widgets/startup_cover.dart';
import 'package:flutter/services.dart';
import 'services/security_service.dart';
import 'storage/token_storage.dart';
import 'routing/app_router.dart';
import 'widgets/wellness_panel.dart';

class SecurityGate extends StatefulWidget {
  const SecurityGate({
    super.key,
    required this.child,
    this.journal = false,
    this.journalRoot = false,
    this.security,
    this.onSessionExpired,
  });
  final Widget child;
  final bool journal;
  final bool journalRoot;
  final SecurityService? security;
  final VoidCallback? onSessionExpired;
  @override
  State<SecurityGate> createState() => _SecurityGateState();
}

class _SecurityGateState extends State<SecurityGate>
    with WidgetsBindingObserver {
  bool _locked = true;
  bool _busy = false;
  bool _backgrounded = false;
  bool _obscured = false;
  bool _ready = false;
  int _revision = 0;
  String? _error;
  final _pin = TextEditingController();
  late final SecurityService _security;

  @override
  void initState() {
    super.initState();
    _security = widget.security ?? SecurityService.instance;
    WidgetsBinding.instance.addObserver(this);
    _security.addListener(_securityChanged);
    _check();
  }

  void _securityChanged() {
    if (!mounted) return;
    if (widget.journal) {
      _check();
    } else if (!_busy &&
        !_security.authenticating &&
        _backgrounded &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _backgrounded = false;
      _resume();
    }
  }

  Future<void> _check() async {
    final revision = ++_revision;
    try {
      final enabled = widget.journal
          ? await _security.hasPin() && !_security.journalUnlocked
          : await TokenStorage().getToken() != null &&
                await _security.appLockEnabled();
      if (!mounted || revision != _revision) return;
      setState(() {
        _locked = enabled;
        _ready = true;
      });
      if (enabled && !widget.journal && !_backgrounded && !_obscured) {
        await _unlock();
      }
    } catch (_) {
      if (!mounted || revision != _revision) return;
      setState(() {
        _ready = true;
        _locked = true;
        _error = 'Unable to read security settings. Try again.';
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      setState(() => _obscured = true);
    }
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _backgrounded = true;
      ++_revision;
      setState(() {
        _locked = true;
        _obscured = true;
        _pin.clear();
      });
      _security.lockJournal();
    }
    if (state == AppLifecycleState.resumed) {
      setState(() => _obscured = false);
      if (_backgrounded && !_security.authenticating) {
        _backgrounded = false;
        _resume();
      }
    }
  }

  Future<void> _resume() async {
    final path = AppRouter.router.routeInformationProvider.value.uri.path;
    final sensitive = path.contains('crisis') || path.contains('safety-plan');
    final expired =
        !widget.journal &&
        await TokenStorage().getToken() != null &&
        await TokenStorage().inactivityExpired(sensitive: sensitive);
    if (!widget.journal && (TokenStorage().isSessionOnly || expired)) {
      await TokenStorage().clearToken();
      _security.lockJournal();
      if (!mounted) return;
      if (widget.onSessionExpired != null) {
        widget.onSessionExpired!();
      } else {
        AppRouter.router.go(AppRouter.login);
      }
    }
    await _check();
  }

  Future<void> _unlock() async {
    if (_busy) return;
    final revision = _revision;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ok = widget.journal
          ? await _security.verifyPin(_pin.text)
          : await _security.authenticate();
      if (!mounted) return;
      if (_backgrounded &&
          !widget.journal &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _backgrounded = false;
        if (TokenStorage().isSessionOnly) {
          await _resume();
          return;
        }
      } else if (revision != _revision || _backgrounded || _obscured) {
        return;
      }
      if (ok && widget.journal) _security.unlockJournal();
      if (!mounted) return;
      setState(() {
        _locked = !ok;
        _error = ok
            ? null
            : (widget.journal
                  ? 'Incorrect PIN.'
                  : 'Unable to unlock. Try again.');
        _pin.clear();
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to unlock. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _security.removeListener(_securityChanged);
    if (widget.journalRoot) _security.lockJournal();
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final covered = _locked || _obscured;
    if (_ready && _locked) StartupCover.ready(context);
    return Stack(
      children: [
        if (_ready)
          Offstage(
            offstage: covered,
            child: TickerMode(
              enabled: !covered,
              child: ExcludeFocus(excluding: covered, child: widget.child),
            ),
          ),
        if (covered) Positioned.fill(child: _buildLockScreen(context)),
      ],
    );
  }

  Widget _buildLockScreen(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Widget circle(IconData icon) => CircleAvatar(
      radius: 48,
      backgroundColor: colors.primary.withValues(alpha: .12),
      child: Icon(icon, size: 40, color: wellnessAccentInk(context)),
    );
    return Scaffold(
      appBar: widget.journal ? AppBar(title: const Text('Journal')) : null,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Column(
                      children: [
                        if (widget.journal)
                          circle(Icons.lock_outline)
                        else
                          const LogoTile(),
                        const SizedBox(height: 24),
                        Text(
                          widget.journal
                              ? 'Journal locked'
                              : 'Confirm your identity',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 24,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.journal
                              ? 'Enter your journal PIN'
                              : 'Cozy is locked to keep your records private.',
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: widget.journal ? 16 : 32),
                        if (widget.journal)
                          Center(
                            child: SizedBox(
                              width: 200,
                              height: 56,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  ValueListenableBuilder<TextEditingValue>(
                                    valueListenable: _pin,
                                    builder: (context, value, _) =>
                                        _PinDots(entered: value.text.length),
                                  ),
                                  // Tapping the dots brings up the number pad.
                                  Positioned.fill(
                                    child: Opacity(
                                      opacity: 0,
                                      alwaysIncludeSemantics: true,
                                      child: TextField(
                                        controller: _pin,
                                        autofocus: true,
                                        obscureText: true,
                                        showCursor: false,
                                        enableInteractiveSelection: false,
                                        maxLength: 6,
                                        decoration: const InputDecoration(
                                          counterText: '',
                                          labelText: 'Journal PIN',
                                        ),
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                        ],
                                        onSubmitted: (_) => _unlock(),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          circle(Icons.face_outlined),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(_error!, textAlign: TextAlign.center),
                        ],
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 60),
                        child: FilledButton(
                          onPressed: _busy || !_ready ? null : _unlock,
                          child: Text(
                            widget.journal
                                ? 'Open journal'
                                : 'Unlock with Face ID / biometrics',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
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
}

Future<bool> journalPinDialog(
  BuildContext context, {
  bool setup = false,
}) async {
  return await showDialog<bool>(
        context: context,
        animationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (_) => _PinDialog(setup: setup),
      ) ??
      false;
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({required this.setup});
  final bool setup;
  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;
  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!SecurityService.validPin(_pin.text) ||
        (widget.setup && _pin.text != _confirm.text)) {
      setState(() => _error = 'Use 4–6 digits and matching PINs.');
      return;
    }
    setState(() => _busy = true);
    try {
      if (widget.setup) {
        await SecurityService.instance.setPin(_pin.text);
      } else {
        if (!await SecurityService.instance.verifyPin(_pin.text)) {
          if (mounted) setState(() => _error = 'Incorrect PIN.');
          return;
        }
        await SecurityService.instance.removePin();
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to save PIN. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => CozyDialog(
    scrollable: true,
    title: Text(widget.setup ? 'Set journal PIN' : 'Enter current journal PIN'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _pin,
          obscureText: true,
          maxLength: 6,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: '4–6 digit PIN'),
        ),
        if (widget.setup)
          TextField(
            controller: _confirm,
            obscureText: true,
            maxLength: 6,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Confirm PIN'),
          ),
        if (_error != null) Text(_error!),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _busy ? null : _save, child: const Text('Save')),
    ],
  );
}

/// Four places for a PIN, growing to six if it is longer.
class _PinDots extends StatelessWidget {
  const _PinDots({required this.entered});
  final int entered;

  @override
  Widget build(BuildContext context) {
    final color = wellnessAccentInk(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < (entered > 4 ? entered : 4); i++)
            Container(
              width: 18,
              height: 18,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < entered ? color : null,
                border: Border.all(color: color, width: 2),
              ),
            ),
        ],
      ),
    );
  }
}
