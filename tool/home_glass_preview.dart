import 'dart:async';
import 'dart:io';

import 'package:cozy_health/core/data/demo_mode.dart';
import 'package:cozy_health/core/models/user_profile.dart';
import 'package:cozy_health/core/routing/app_router.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/widgets/wellness_panel.dart';
import 'package:cozy_health/features/crisis/presentation/widgets/crisis_fab.dart';
import 'package:cozy_health/features/home/presentation/screens/home_screen.dart';
import 'package:cozy_health/features/home/presentation/widgets/quick_actions_sheet.dart';
import 'package:cozy_health/utils/screen_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

const _channel = MethodChannel('cozy_health/home_glass_preview');
const _previewPath = '/iphone-home-glass-preview';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = LocalDbService();
  await database.init();
  DemoMode.instance.enabled = true;
  await database.userProfileBox.put(
    'preview',
    UserProfile(
      id: 'preview',
      name: 'Amara Okafor',
      email: 'preview@example.invalid',
      updatedAt: DateTime.now(),
    ),
  );
  final router = GoRouter(
    initialLocation: _previewPath,
    routes: [
      GoRoute(path: _previewPath, builder: (_, _) => const _HomePreview()),
      ...AppRouter.router.configuration.routes,
    ],
  );
  runApp(
    MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: router,
      builder: (context, child) {
        ScreenUtil.init(context);
        return child!;
      },
    ),
  );
}

class _HomePreview extends StatefulWidget {
  const _HomePreview();

  @override
  State<_HomePreview> createState() => _HomePreviewState();
}

class _HomePreviewState extends State<_HomePreview> {
  final _scroll = ScrollController();
  late final Directory _capture = Directory(
    '${Directory.systemTemp.path}/cozy-home-glass',
  );

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler(_handleShortcut);
    unawaited(_recordScroll());
  }

  Future<void> _handleShortcut(MethodCall call) async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    void open(String path) => unawaited(context.push<void>(path));
    switch (call.method) {
      case 'actions':
        await showQuickActionsSheet(
          context,
          onMood: () => open(AppRouter.moodFeeling),
          onJournal: () => open(AppRouter.journal),
          onProvider: () => open(AppRouter.provider),
          onBreathe: () => open(AppRouter.breathing),
          onContact: () => open(AppRouter.crisisContact),
        );
      case 'contact':
        open(AppRouter.crisisContact);
      case 'quickCalm':
        showQuickCalm(context);
    }
  }

  Future<void> _recordScroll() async {
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    await _capture.create(recursive: true);
    if (await _channel.invokeMethod<bool>('active') != true ||
        !_scroll.hasClients ||
        _scroll.position.maxScrollExtent < 100) {
      await File('${_capture.path}/error').writeAsString(
        'The active UIKit controller or Home scroll position could not be verified.',
      );
      return;
    }
    await File('${_capture.path}/ready').create();
    final request = File('${_capture.path}/scroll');
    for (var attempt = 0; mounted && attempt < 120; attempt++) {
      if (await request.exists()) {
        await _scroll.animateTo(
          _scroll.position.maxScrollExtent * .62,
          duration: const Duration(milliseconds: 2600),
          curve: Curves.easeInOutCubic,
        );
        if (mounted && _scroll.offset > 100) {
          await File('${_capture.path}/scrolled').create();
        }
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrimaryScrollController(
    controller: _scroll,
    child: const WellnessFloatingNavigation(enabled: true, child: HomeScreen()),
  );
}
