import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../api/api_exceptions.dart';
import '../services/plan_access_service.dart';
import '../services/local_db_service.dart';
import '../services/feature_flags_service.dart';
import '../storage/token_storage.dart';
import '../../features/settings/presentation/widgets/feature_paywall.dart';
import 'app_button.dart';
import 'blocking_layout.dart';
import 'state_art.dart';
import 'wellness_sheet.dart';

class PlanFeatureGate extends StatefulWidget {
  const PlanFeatureGate({
    super.key,
    required this.feature,
    required this.child,
  });
  final String feature;
  final Widget child;
  @override
  State<PlanFeatureGate> createState() => _PlanFeatureGateState();
}

class _PlanFeatureGateState extends State<PlanFeatureGate>
    with WidgetsBindingObserver {
  final _owner = LocalDbService().activeUserId;
  late Future<Object?> _check;
  Timer? _expiry;
  StreamSubscription<void>? _clearing, _changes;
  int _attempt = 0;
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FeatureFlagsService.instance.addListener(_refresh);
    _clearing = TokenStorage.sessionClearing.listen((_) {
      _expiry?.cancel();
      if (mounted) setState(() => _ended = true);
    });
    _changes = TokenStorage.sessionChanges.listen((_) => _refresh());
    _check = _startCheck();
  }

  Future<Object?> _startCheck() {
    _expiry?.cancel();
    final attempt = ++_attempt;
    return PlanAccessService.instance.requireUntil(widget.feature).then((
      expiry,
    ) {
      if (mounted &&
          !_ended &&
          attempt == _attempt &&
          _owner == LocalDbService().activeUserId &&
          expiry != null) {
        final remaining = expiry.difference(DateTime.now());
        _expiry = Timer(
          remaining.isNegative ? Duration.zero : remaining,
          _refresh,
        );
      }
      return null;
    }, onError: (Object error, StackTrace stack) => error);
  }

  void _refresh() {
    if (!mounted || _ended) return;
    setState(() {
      _check = _startCheck();
    });
  }

  @override
  void didUpdateWidget(covariant PlanFeatureGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feature != widget.feature) _check = _startCheck();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _clearing?.cancel();
    _changes?.cancel();
    FeatureFlagsService.instance.removeListener(_refresh);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Object?>(
    future: _check,
    builder: (context, snapshot) {
      final error = snapshot.error ?? snapshot.data;
      if (_ended || _owner != LocalDbService().activeUserId) {
        return const SizedBox.shrink();
      }
      if (snapshot.connectionState == ConnectionState.done && error == null) {
        return widget.child;
      }
      void close() => context.canPop() ? context.pop() : context.go('/home');
      if (snapshot.connectionState == ConnectionState.done &&
          error is PlanAccessException &&
          error.upgrade) {
        return Scaffold(
          body: SafeArea(
            child: FeaturePitch.of(widget.feature).sheet
                ? SingleChildScrollView(
                    child: WellnessSheet(
                      title: FeaturePitch.of(widget.feature).title,
                      onClose: close,
                      children: [
                        FeaturePaywall(
                          feature: widget.feature,
                          onUnlocked: _refresh,
                        ),
                      ],
                    ),
                  )
                : FeaturePaywall(
                    feature: widget.feature,
                    onClose: close,
                    onUnlocked: _refresh,
                  ),
          ),
        );
      }
      return Scaffold(
        appBar: AppBar(
          title: Text(FeaturePitch.of(widget.feature).title),
          leading: IconButton.outlined(
            key: const ValueKey('plan-gate-back'),
            tooltip: 'Back',
            onPressed: close,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: snapshot.connectionState != ConnectionState.done
            ? const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Checking plan access',
                ),
              )
            : BlockingLayout(
                art: const StateArt(icon: Icons.wifi_rounded),
                title: 'Your plan could not be checked',
                message: error is ApiException
                    ? error.message
                    : 'Connect to the internet and try again.',
                actions: [
                  AppButton(
                    key: const ValueKey('plan-gate-retry'),
                    text: 'Try again',
                    onPressed: _refresh,
                  ),
                ],
              ),
      );
    },
  );
}
