import '../support/local_fonts.dart';
import '../support/widget_io.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cozy_health/core/routing/app_router.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/widgets/plan_feature_gate.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cozy_health/core/api/api_client.dart';
import 'package:cozy_health/core/api/api_exceptions.dart';
import 'package:cozy_health/core/models/journal_entry.dart';
import 'package:cozy_health/core/repositories/journal_repository.dart';
import 'package:cozy_health/core/services/feature_flags_service.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/services/plan_access_service.dart';
import 'package:cozy_health/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../support/repository_fixture.dart';
import '../support/mobile_sync_contract.dart';

class PlanAdapter implements HttpClientAdapter {
  bool enabled = true, offline = false, denied = false;
  Duration responseDelay = Duration.zero;
  List<String> features = ['written_journal', 'mood_checkin', 'community_read'];
  String? expiry = DateTime.now()
      .add(const Duration(days: 1))
      .toUtc()
      .toIso8601String();
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    if (responseDelay > Duration.zero) {
      await Future<void>.delayed(responseDelay);
    }
    if (options.path == '/config') {
      return ResponseBody.fromString(
        jsonEncode({
          'flags': {'plan_access': enabled},
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return ResponseBody.fromString(
      jsonEncode(
        denied
            ? {
                'code': 'plan_required',
                'message': 'Student or Premium is needed.',
              }
            : {
                'data': {
                  'enforcement_enabled': true,
                  'plan': 'standard',
                  'features': features,
                  'expires_at': expiry,
                },
              },
      ),
      denied ? 403 : 200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final local = LocalDbService();
  final fixture = RepositoryFixture<JournalEntry>(
    LocalDbService.journalBoxName,
    JournalEntryAdapter(),
  );
  late PlanAdapter adapter;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await fixture.open();
    await installLocalTestFonts();
    registerSyncAdapters();
  });
  setUp(() async {
    await local.waitForSyncIdle();
    await local.activateAccount('plan-owner');
    await local.clearAllUserData();
    local.syncPaused = true;
    await TokenStorage().saveToken('fixture-only');
    adapter = PlanAdapter();
    ApiClient().transportForTesting = adapter;
    await FeatureFlagsService.instance.refresh();
  });
  tearDownAll(() async {
    adapter.enabled = false;
    adapter.offline = false;
    adapter.denied = false;
    await FeatureFlagsService.instance.refresh();
    await local.waitForSyncIdle();
    await fixture.close();
    resetLocalTestFonts();
  });
  test(
    'Standard allows written journals and denies voice before local persistence',
    () async {
      await PlanAccessService.instance.require('written_journal');
      await expectLater(
        PlanAccessService.instance.require('voice'),
        throwsA(isA<PlanAccessException>()),
      );
      final voice = JournalEntry(
        id: 'voice-fixture',
        type: 'voice',
        body: '',
        tags: [],
        wordCount: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await expectLater(
        JournalRepository(usePlaceholderData: false).save(voice),
        throwsA(isA<PlanAccessException>()),
      );
      expect(local.getAllJournalEntries(), isEmpty);
      expect(local.pendingItems, isEmpty);
    },
  );
  test(
    'Student/Premium permissions allow voice but expiry still denies it',
    () async {
      adapter.features = ['voice', 'assessments', 'provider_chat'];
      await PlanAccessService.instance.require('voice');
      adapter.expiry = '2000-01-01T00:00:00Z';
      await expectLater(
        PlanAccessService.instance.require('voice'),
        throwsA(isA<PlanAccessException>()),
      );
    },
  );
  test(
    'offline permission cache expires and never follows another account',
    () async {
      await PlanAccessService.instance.require('mood_checkin');
      adapter.offline = true;
      await PlanAccessService.instance.require('mood_checkin');
      final settings = await local.settingsBox();
      final saved = Map<String, dynamic>.from(
        settings.get('plan_access_v1') as Map,
      );
      saved['checked_at'] = DateTime.now()
          .subtract(const Duration(minutes: 6))
          .toUtc()
          .toIso8601String();
      await settings.put('plan_access_v1', saved);
      await PlanAccessService.instance.require('mood_checkin');
      saved['data'] = {
        ...Map<String, dynamic>.from(saved['data'] as Map),
        'expires_at': '2000-01-01T00:00:00Z',
      };
      await settings.put('plan_access_v1', saved);
      await expectLater(
        PlanAccessService.instance.require('mood_checkin'),
        throwsA(isA<PlanAccessException>()),
      );
      await local.activateAccount('another-plan-owner');
      await expectLater(
        PlanAccessService.instance.require('mood_checkin'),
        throwsA(isA<PlanAccessException>()),
      );
      expect((await local.settingsBox()).get('plan_access_v1'), isNull);
    },
  );
  test('plan denial is not treated as an expired sign-in session', () async {
    adapter.denied = true;
    await expectLater(
      ApiClient().get('/plan-fixture'),
      throwsA(
        isA<ApiValidationException>().having(
          (error) => error.message,
          'explanation',
          contains('Premium'),
        ),
      ),
    );
    expect(await TokenStorage().getToken(), 'fixture-only');
  });

  for (final path in [
    AppRouter.insights,
    AppRouter.insightsMoodTrend,
    AppRouter.insightsTriggers,
    AppRouter.insightsSleepMood,
    AppRouter.insightsActivityMood,
    AppRouter.insightsMonthlyReport,
  ]) {
    testWidgets(
      'Standard direct link $path shows plans before private insights',
      (tester) async {
        final router = GoRouter(
          initialLocation: path,
          routes: AppRouter.router.configuration.routes,
        );
        await tester.runAsync(() async {
          await tester.pumpWidget(
            MaterialApp.router(theme: AppTheme.light, routerConfig: router),
          );
        });
        await pumpUntilVisible(
          tester,
          find.text('Included with Premium and verified Student'),
        );
        expect(
          find.text('Included with Premium and verified Student'),
          findsOneWidget,
        );
        // The store answers after the page opens; wait for it before leaving.
        await pumpUntilVisible(
          tester,
          find.text('Plans cannot be bought in the app right now.'),
        );
        expect(find.text('View plans'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
      },
    );
  }

  test(
    'offline trends require a finite unexpired permission and do not follow another account',
    () async {
      adapter.features = ['trends_dashboard'];
      final expiry = await PlanAccessService.instance.requireUntil(
        'trends_dashboard',
      );
      expect(expiry, isNotNull);
      adapter.offline = true;
      await PlanAccessService.instance.require('trends_dashboard');
      await local.activateAccount('other-trends-owner');
      await expectLater(
        PlanAccessService.instance.require('trends_dashboard'),
        throwsA(isA<PlanAccessException>()),
      );
      await local.activateAccount('plan-owner');
      final settings = await local.settingsBox();
      final cached = Map<String, dynamic>.from(
        settings.get('plan_access_v1') as Map,
      );
      cached['data'] = {
        ...Map<String, dynamic>.from(cached['data'] as Map),
        'expires_at': '2000-01-01T00:00:00Z',
      };
      await settings.put('plan_access_v1', cached);
      await expectLater(
        PlanAccessService.instance.require('trends_dashboard'),
        throwsA(isA<PlanAccessException>()),
      );
    },
  );

  testWidgets(
    'Standard plan gate stays readable in dark mode at 320px and 200% text',
    (tester) async {
      adapter.responseDelay = const Duration(milliseconds: 100);
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: const PlanFeatureGate(
              feature: 'trends_dashboard',
              child: Text('Private trend content'),
            ),
          ),
        );
      });
      await tester.pump();
      expect(find.text('Private trend content'), findsNothing);
      await pumpUntilVisible(
        tester,
        find.text('Included with Premium and verified Student'),
      );
      expect(find.text('Private trend content'), findsNothing);
      expect(
        find.text('Included with Premium and verified Student'),
        findsOneWidget,
      );
      // The store answers after the page opens; wait for it before leaving.
      await pumpUntilVisible(
        tester,
        find.text('Plans cannot be bought in the app right now.'),
      );
      await tester.scrollUntilVisible(find.text('View plans'), 150);
      expect(find.text('View plans'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('mounted premium content closes at expiry and on logout', (
    tester,
  ) async {
    adapter.features = ['trends_dashboard'];
    adapter.expiry = DateTime.now()
        .add(const Duration(seconds: 10))
        .toUtc()
        .toIso8601String();
    Widget screen() => MaterialApp(
      theme: AppTheme.light,
      home: const PlanFeatureGate(
        feature: 'trends_dashboard',
        child: Scaffold(body: Text('Private trend content')),
      ),
    );
    await tester.runAsync(() async {
      await tester.pumpWidget(screen());
    });
    await pumpUntilVisible(tester, find.text('Private trend content'));
    expect(find.text('Private trend content'), findsOneWidget);
    adapter.expiry = '2000-01-01T00:00:00Z';
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 11)),
    );
    await tester.pump();
    await pumpUntilVisible(tester, find.text('View plans'));
    expect(find.text('Private trend content'), findsNothing);
    expect(find.text('View plans'), findsOneWidget);
    adapter.expiry = DateTime.now()
        .add(const Duration(days: 1))
        .toUtc()
        .toIso8601String();
    await tester.runAsync(() async {
      await tester.tap(find.text('Try again'));
    });
    await pumpUntilVisible(tester, find.text('Private trend content'));
    expect(find.text('Private trend content'), findsOneWidget);
    await tester.runAsync(() => TokenStorage().clearToken());
    await tester.pump();
    expect(find.text('Private trend content'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
