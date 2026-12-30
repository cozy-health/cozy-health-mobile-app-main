// Draws the lock, terms, restore, device warning and notification screens.
// Not part of the test run.
//   flutter test --no-pub --dart-define=COZY_ENVIRONMENT=development test/previews/phase7_gates.dart
// Output: build/mood-selection-review/p7g-*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/security_gate.dart';
import 'package:cozy_health/core/services/consent_service.dart';
import 'package:cozy_health/core/services/device_integrity_service.dart';
import 'package:cozy_health/core/services/feature_flags_service.dart';
import 'package:cozy_health/core/services/restore_service.dart';
import 'package:cozy_health/core/services/security_service.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/widgets/consent_gate.dart';
import 'package:cozy_health/core/widgets/device_integrity_notice.dart';
import 'package:cozy_health/core/widgets/wellness_sheet.dart';

import 'package:cozy_health/features/auth/presentation/screens/restore_screen.dart';
import 'package:cozy_health/features/notifications/presentation/widgets/notification_permission_sheet.dart';
import 'package:cozy_health/utils/screen_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import '../support/local_fonts.dart';

class _Restore extends RestoreController {
  _Restore(this.state) : super(userId: '1') {
    busy = state == 'busy';
    if (state == 'failed') failed.add('Mood entries');
  }
  final String state;
  @override
  int get restored => 22;
  @override
  bool isDone(String step) => step == 'Mood entries' || step == 'Journal entries';
  @override
  double get progress => .65;
  @override
  Future<void> run({bool retryOnly = false}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temporary;
  setUpAll(() async {
    await installLocalTestFonts(
      visualFontPath: 'test/golden_assets/Outfit.ttf',
      useRealFonts: true,
    );
    FlutterSecureStorage.setMockInitialValues({});
    temporary = await Directory.systemTemp.createTemp('cozy_preview_');
    Hive.init(temporary.path);
  });

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';

    Future<void> open(WidgetTester tester, Widget home) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('capture'),
          child: MaterialApp(
            key: UniqueKey(),
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark : AppTheme.light,
            builder: (context, child) {
              ScreenUtil.init(context);
              return child!;
            },
            home: home,
          ),
        ),
      );
    }

    Future<void> shot(WidgetTester tester, String name) async {
      for (var i = 0; i < 25; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('capture')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'build/mood-selection-review/p7g-$name-$mode.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    testWidgets('locks $mode', (tester) async {
      for (final journal in [false, true]) {
        final security = SecurityService(userScope: () => 'preview-$journal');
        await tester.runAsync(() async {
          if (journal) {
            await security.setPin('1234');
          } else {
            await security.setAppLock(true);
          }
        });
        await open(
          tester,
          SecurityGate(
            journal: journal,
            security: security,
            child: const Scaffold(),
          ),
        );
        await shot(tester, journal ? 'pin' : 'lock');
        await tester.pumpWidget(const SizedBox());
        security.dispose();
      }
    });

    testWidgets('terms $mode', (tester) async {
      final flags = FeatureFlagsService(
        fetch: () async => {
          'flags': <String, bool>{},
          'consent': {'enforce_blocking': true},
        },
      );
      addTearDown(flags.dispose);
      await flags.refresh();
      final consent = ConsentService(
        token: () async => 'preview-session',
        get: (path) async => path == '/config'
            ? {
                'consent': {
                  'enforce_blocking': true,
                  'documents': {
                    for (final (id, title) in [
                      ('terms_of_service', 'Terms of Service'),
                      ('privacy_policy', 'Privacy Policy'),
                    ])
                      id: {
                        'title': title,
                        'version': '1.0',
                        'published': true,
                        'required': true,
                        'content': 'Sample text for this preview.',
                      },
                  },
                },
              }
            : {'owner_id': 1, 'data': <Map<String, dynamic>>[]},
        post: (body) async => {'owner_id': 1, 'data': body},
      );
      await open(
        tester,
        ConsentGate(
          service: consent,
          flags: flags,
          observeRoutes: false,
          child: const Scaffold(),
        ),
      );
      await shot(tester, 'terms');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('restore $mode', (tester) async {
      await tester.runAsync(() => LocalDbService().settingsBox());
      for (final state in ['busy', 'failed', 'done']) {
        await open(tester, RestoreScreen(controller: _Restore(state)));
        await shot(tester, 'restore-$state');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('notices $mode', (tester) async {
      await open(
        tester,
        DeviceIntegrityNotice(
          service: DeviceIntegrityService(
            detect: () async => true,
            report: () async {},
          ),
          child: const Scaffold(),
        ),
      );
      await shot(tester, 'device');
      await tester.pumpWidget(const SizedBox());
      await open(tester, const Scaffold());
      showWellnessSheet<bool>(
        context: tester.element(find.byType(Scaffold)),
        builder: (_) => const NotificationPermissionSheet(),
      );
      await shot(tester, 'notify');
    });
  }
}
