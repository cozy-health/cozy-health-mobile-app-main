import 'package:cozy_health/core/widgets/sync_queue_badge.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cozy_health/core/api/api_client.dart';
import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/core/services/guest_session_service.dart';
import 'package:cozy_health/core/services/personalization_service.dart';
import 'package:cozy_health/core/models/user_preferences.dart';
import 'package:cozy_health/core/services/home_suggestions.dart';
import 'package:cozy_health/core/services/push_notification_service.dart';
import 'package:cozy_health/features/mood_check_in/presentation/mood_recording_controller.dart';
import 'package:cozy_health/features/crisis/data/next_of_kin_repository.dart';
import 'package:cozy_health/core/models/safety_plan.dart';
import 'package:cozy_health/core/services/user_data_merge.dart';
import 'package:cozy_health/features/crisis/data/safety_plan_repository.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/storage/token_storage.dart';
import 'package:cozy_health/features/auth/data/auth_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../support/mobile_sync_contract.dart';
import '../support/repository_fixture.dart';

class LifecycleAdapter implements HttpClientAdapter {
  bool expire = false;
  Completer<void>? hold;
  final uploads = <Map>[];
  final paths = <String>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.path);
    dynamic body;
    var status = 200;
    if (options.path == '/sync/batch') {
      uploads.add(options.data as Map);
      if (hold != null) await hold!.future;
      status = expire ? 401 : 200;
      body = {
        'data': {
          'results': [
            for (final op in options.data['operations'] as List)
              {
                'client_operation_id': op['client_operation_id'],
                'success': true,
              },
          ],
        },
      };
    } else if (options.path == '/auth/login' ||
        options.path == '/auth/register') {
      body = {
        'data': {
          'token': 'synthetic-token',
          'user': {
            'id': 42,
            'name': 'Synthetic user',
            'email': 'synthetic@example.test',
          },
        },
      };
    } else if (options.path == '/auth/me' || options.path == '/user/profile') {
      body = {
        'data': {
          'id': 'server-profile',
          'user_id': 42,
          'name': 'Synthetic user',
          'email': 'synthetic@example.test',
          'text_size': '1.00',
        },
      };
    } else {
      body = {
        'data': {'data': [], 'last_page': 1},
      };
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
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
  final fixture = RepositoryFixture<MoodEntry>(
    LocalDbService.moodBoxName,
    MoodEntryAdapter(),
  );
  late LifecycleAdapter adapter;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await fixture.open();
    registerSyncAdapters();
  });
  setUp(() async {
    await local.waitForSyncIdle();
    await local.activateAccount('42', email: 'synthetic@example.test');
    await local.clearAllUserData();
    local.syncPaused = false;
    await TokenStorage().saveToken('synthetic-token');
    await TokenStorage().saveRefreshToken(
      null,
      expectedGeneration: TokenStorage.generation,
    );
    adapter = LifecycleAdapter();
    ApiClient().transportForTesting = adapter;
  });
  tearDownAll(() async {
    await local.waitForSyncIdle();
    await fixture.close();
  });
  const transitionTimeout = Duration(seconds: 20);

  Future<void> queue() async {
    final data = mobileSyncOperations().first['data'] as Map<String, dynamic>;
    await local.saveMoodEntry(MoodEntry.fromJson(data));
    await local.enqueueSync(
      type: 'mood_entry',
      action: 'upsert',
      recordId: data['id'] as String,
      payload: data,
    );
  }

  UserPreferences choices() => UserPreferences(
    focusAreas: ['Sleep'],
    currentChallenges: ['Work'],
    checkInFrequency: 'A few times a week',
    completedAt: DateTime.utc(2026),
    skipped: false,
  );

  Future<void> startGuest() async {
    await TokenStorage().clearToken();
    await GuestSessionService().enterGuestSession();
    await local.clearAllUserData();
  }

  Future<void> registerNewAccount() async {
    await AuthService().register(
      firstname: 'Synthetic',
      lastname: 'user',
      email: 'synthetic@example.test',
      password: 'FixturePassword123',
      confirmPassword: 'FixturePassword123',
    );
    await local.waitForSyncIdle();
  }

  test(
    'guest preferences guide Home and are retained on registration',
    () async {
      await startGuest();
      expect(await PersonalizationService().needsSetup(), isTrue);
      await local.saveUserPreferences(choices());
      await PersonalizationService().markComplete();
      expect(await PersonalizationService().needsSetup(), isFalse);
      expect(
        homeSuggestions(await local.getUserPreferences()).single.id,
        'onboarding_challenge_work',
      );
      expect(adapter.uploads, isEmpty);
      await registerNewAccount();
      expect(local.activeUserId, '42');
      expect(await PersonalizationService().needsSetup(), isFalse);
      expect((await local.getUserPreferences())!.currentChallenges, ['Work']);
      expect(
        homeSuggestions(await local.getUserPreferences()).single.id,
        'onboarding_challenge_work',
      );
    },
  );

  test(
    'new signed-in account offers preferences once, returning account is not blocked',
    () async {
      expect(await PersonalizationService().needsSetup(), isFalse);
      await startGuest();
      await registerNewAccount();
      expect(local.activeUserId, '42');
      expect(await PersonalizationService().needsSetup(), isTrue);
      expect(
        (await local.settingsBox()).get(PersonalizationService.pendingKey),
        isTrue,
      );
      await local.saveUserPreferences(choices());
      // An unfinished write is still eligible until the setup completes.
      expect(await PersonalizationService().needsSetup(), isTrue);
      await PersonalizationService().markComplete();
      expect(await PersonalizationService().needsSetup(), isFalse);
      expect((await local.getUserPreferences())!.currentChallenges, ['Work']);
      await local.waitForSyncIdle();
    },
  );

  test('reminder dismissal is scoped to a signed-in account', () async {
    final signedIn = local.activeUserId;
    await PushNotificationService.instance.decline(owner: signedIn);
    final signedInBox = await local.settingsBox();
    expect(signedInBox.get('push_declined_at'), isNotNull);
    await TokenStorage().clearToken();
    await GuestSessionService().enterGuestSession();
    final guest = local.activeUserId;
    final guestBox = await local.settingsBox();
    await PushNotificationService.instance.decline(owner: guest);
    await PushNotificationService.instance.decline(owner: signedIn);
    expect(guestBox.get('push_declined_at'), isNull);
    expect(signedInBox.get('push_declined_at'), isNotNull);
  });

  testWidgets('guest changes stay queued without showing a cloud-sync badge', (
    tester,
  ) async {
    final item = await tester.runAsync(() async {
      await startGuest();
      await local.enqueueSync(
        type: 'mood_entry',
        action: 'upsert',
        recordId: 'local-mood',
        payload: const {'id': 'local-mood'},
      );
      return local.pendingItems.single;
    });
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SyncQueueBadge())),
    );
    expect(find.text('1 pending'), findsNothing);
    expect(local.pendingItems.single.id, item!.id);
  });

  test('guest check-in stays local from entry through saved result', () async {
    await TokenStorage().clearToken();
    await GuestSessionService().enterGuestSession();
    final owner = local.activeUserId;
    final generation = TokenStorage.generation;
    expect(owner, startsWith('guest_'));
    expect(await GuestSessionService().isGuestSession(), isTrue);
    expect(await NextOfKinRepository().needsSetup(), isFalse);
    expect(await NextOfKinRepository().needsSetup(afterMood: true), isFalse);
    expect(await PushNotificationService.instance.shouldPrompt(), isFalse);
    final flow = MoodRecordingController();
    try {
      await flow.initialize();
      expect(flow.active, isTrue);
      flow.selectFeeling('angry', 'angry-resentful');
      for (var i = 0; i < 4; i++) {
        flow.next();
      }
      expect(flow.state.step, MoodRecordingStep.review);
      final saved = await flow.save();
      expect(saved, isNotNull);
      expect(local.getAllMoodEntries().single.id, saved!.id);
      expect(local.activeUserId, owner);
      expect(TokenStorage.generation, generation);
      expect(adapter.paths, isNot(contains('/wellness/catalog')));
      expect(adapter.paths, isNot(contains('/me/plan-access')));
      expect(adapter.uploads, isEmpty);
      expect(await NextOfKinRepository().needsSetup(afterMood: true), isFalse);
    } finally {
      flow.dispose();
    }
  });

  test(
    'logout cancels a stalled upload and preserves both owner records',
    () async {
      await queue();
      await local.enqueueSync(
        type: 'journal_entry',
        action: 'upsert',
        recordId: 'second-record',
        payload: {'id': 'second-record', 'content': 'private'},
      );
      final ownerQueue = local.syncQueueBox;
      final ownerMoods = local.moodBox;
      adapter.hold = Completer<void>();
      final cleanup = Completer<void>();
      TokenStorage.beforeClear = () => cleanup.future;
      final upload = local.processSyncQueue();
      while (adapter.uploads.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      try {
        await AuthService().logout().timeout(const Duration(seconds: 3));
        await upload;
        expect(await TokenStorage().getToken(), isNull);
        expect(local.activeUserId, startsWith('guest_'));
        expect(local.pendingItems, isEmpty);
        expect(ownerQueue.length, 2);
        expect(ownerMoods.length, 1);
        await local.activateAccount('different-user');
        expect(local.pendingItems, isEmpty);
        expect(local.getAllMoodEntries(), isEmpty);
        await local.activateAccount('42');
        expect(local.pendingItems.length, 2);
      } finally {
        adapter.hold!.complete();
        cleanup.complete();
        TokenStorage.beforeClear = null;
      }
    },
  );

  test(
    'expired upload exits without deadlock and relogin uploads the preserved account draft',
    () async {
      await queue();
      final accountQueue = local.syncQueueBox;
      final accountScope = local.boxName(LocalDbService.syncQueueBoxName);
      final guestActivated = local.accountChanges
          .where((_) => local.activeUserId?.startsWith('guest_') == true)
          .timeout(transitionTimeout)
          .first;
      adapter.expire = true;
      final summary = await local.processSyncQueue().timeout(transitionTimeout);
      expect(summary.errorCode, 'session_expired');
      await guestActivated;
      expect(
        local.boxName(LocalDbService.syncQueueBoxName),
        isNot(accountScope),
      );
      expect(accountQueue.length, 1);
      expect(local.pendingItems, isEmpty);
      adapter.expire = false;
      final uploaded = local.syncResults
          .where((result) => result.synced > 0)
          .timeout(transitionTimeout)
          .first;
      await AuthService().login(
        email: 'synthetic@example.test',
        password: 'synthetic-password',
      );
      await uploaded;
      await local.waitForSyncIdle();
      expect(accountQueue, isEmpty);
      expect(local.boxName(LocalDbService.syncQueueBoxName), accountScope);
      expect(local.getAllMoodEntries().length, 1);
      final moodUploads = adapter.uploads
          .expand((body) => body['operations'] as List)
          .where((op) => op['type'] == 'mood_entry')
          .toList();
      expect(
        moodUploads.length,
        2,
      ); // Expired attempt, then authenticated retry.
    },
  );

  test(
    'resuming a stored account immediately retries a backed-off draft',
    () async {
      await queue();
      final item = local.pendingItems.single;
      await local.syncQueueBox.put(
        item.id,
        item
            .copyWith(
              retryCount: 4,
              nextRetryAt: DateTime.now().add(const Duration(hours: 1)),
            )
            .toJson(),
      );
      final uploaded = local.syncResults
          .where((result) => result.synced > 0)
          .timeout(transitionTimeout)
          .first;
      await AuthService().resumeStoredSession();
      await uploaded;
      await local.waitForSyncIdle();
      expect(local.pendingItems, isEmpty);
      expect(adapter.uploads.length, 1);
      expect(local.getAllMoodEntries().length, 1);
    },
  );

  test(
    'a canonical safety plan replaces its local alias in the cache',
    () async {
      await local.saveSafetyPlan(
        SafetyPlan(
          id: 'local-plan',
          isComplete: false,
          lastUpdatedAt: DateTime.utc(2026, 10, 9),
        ),
      );
      await UserDataMerge().apply('safety_plan', {
        'id': 'server-plan',
        'user_id': 42,
        'is_complete': true,
        'last_updated_at': '2026-10-10T12:00:00Z',
      });
      expect(local.safetyPlanBox.length, 1);
      expect(local.getSafetyPlan()!.id, 'server-plan');
      expect(local.getSafetyPlan()!.isComplete, isTrue);
    },
  );

  test(
    'resetting a safety plan queues its removal instead of clearing only the device',
    () async {
      await local.saveSafetyPlan(
        SafetyPlan(
          id: 'local-plan',
          isComplete: false,
          lastUpdatedAt: DateTime.utc(2026, 10, 9),
        ),
      );
      local.syncPaused = true;
      await SafetyPlanRepository().clearSafetyPlan();
      expect(local.getSafetyPlan(), isNull);
      expect(local.pendingItems.single.type, 'safety_plan');
      expect(local.pendingItems.single.action, 'delete');
      local.syncPaused = false;
      await local.processSyncQueue();
      expect(local.pendingItems, isEmpty);
    },
  );
}
