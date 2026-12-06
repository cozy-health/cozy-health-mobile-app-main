import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/utils/screen_util.dart';
import 'package:cozy_health/features/settings/presentation/screens/subscription_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cozy_health/core/api/api_client.dart';
import 'package:cozy_health/core/models/mood_entry.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/core/storage/token_storage.dart';
import 'package:cozy_health/features/settings/data/native_billing_service.dart';
import '../../support/repository_fixture.dart';
import '../../support/mobile_sync_contract.dart';
import 'billing_product_fixtures.dart';

class FakeStore extends InAppPurchasePlatform {
  final events = StreamController<List<PurchaseDetails>>.broadcast();
  Completer<ProductDetailsResponse>? query;
  final queried = StreamController<void>.broadcast();
  final bought = <PurchaseParam>[];
  bool restoreFails = false;
  bool available = true;
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => events.stream;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) {
    queried.add(null);
    return query?.future ??
        Future.value(
          ProductDetailsResponse(
            productDetails: billingProducts(),
            notFoundIDs: const [],
          ),
        );
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    bought.add(purchaseParam);
    return true;
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    if (restoreFails) throw StateError('synthetic store failure');
  }
}

class BillingTransport implements HttpClientAdapter {
  Completer<void>? check;
  final checked = StreamController<void>.broadcast();
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/store/purchase-check') {
      checked.add(null);
      await check?.future;
    }
    return ResponseBody.fromString(
      jsonEncode(
        options.path == '/subscription'
            ? {'data': null}
            : {
                'enabled': true,
                'platform_ready': {'google': true},
                'account_token': 'synthetic-account-binding',
                'student_eligible': false,
                'products': {
                  'cozy_premium': {'platform': 'google', 'tier': 'premium'},
                },
              },
      ),
      200,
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
  final fixture = RepositoryFixture<MoodEntry>(
    LocalDbService.moodBoxName,
    MoodEntryAdapter(),
  );
  final local = LocalDbService();
  final billing = NativeBillingService.instance;
  final store = FakeStore();
  final transport = BillingTransport();
  late HttpClientAdapter original;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await fixture.open();
    registerSyncAdapters();
    // Create the generic facade before selecting Android, then install a no-network native adapter.
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    InAppPurchase.instance;
    InAppPurchasePlatform.instance = store;
    debugDefaultTargetPlatformOverride = null;
    original = ApiClient().transportForTesting;
  });
  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    billing.busy = false;
    store.query = null;
    store.restoreFails = false;
    store.available = true;
    store.bought.clear();
    transport.check = null;
    ApiClient().transportForTesting = transport;
    await local.activateAccount('synthetic-buyer-a');
    await TokenStorage().saveToken('synthetic-token-a');
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    billing.busy = false;
  });
  tearDownAll(() async {
    ApiClient().transportForTesting = original;
    await store.events.close();
    await store.queried.close();
    await transport.checked.close();
    await fixture.close();
  });
  test(
    'native checkout uses the selected yearly token and account binding, preventing repeated taps',
    () async {
      await billing.load();
      await billing.purchase(billing.products.last);
      await billing.purchase(billing.products.first);
      expect(store.bought, hasLength(1));
      final param = store.bought.single as GooglePlayPurchaseParam;
      expect(param.offerToken, 'synthetic-year-token');
      expect(param.applicationUserName, 'synthetic-account-binding');
    },
  );
  test(
    'a delayed store query cannot restore products from the previous account',
    () async {
      store.query = Completer<ProductDetailsResponse>();
      final queried = store.queried.stream.first;
      final loading = billing.load();
      await queried;
      await local.activateAccount('synthetic-buyer-b');
      await TokenStorage().saveToken('synthetic-token-b');
      store.query!.complete(
        ProductDetailsResponse(
          productDetails: billingProducts(),
          notFoundIDs: const [],
        ),
      );
      await loading;
      expect(billing.products, isEmpty);
      expect(billing.enabled, false);
      expect(billing.loading, false);
    },
  );
  test(
    'switching accounts during purchase-check prevents launching the old checkout',
    () async {
      await billing.load();
      final product = billing.products.last;
      transport.check = Completer<void>();
      final checked = transport.checked.stream.first;
      final checkout = billing.purchase(product);
      await checked;
      await local.activateAccount('synthetic-buyer-b');
      await TokenStorage().saveToken('synthetic-token-b');
      transport.check!.complete();
      await checkout;
      expect(store.bought, isEmpty);
    },
  );
  test(
    'restore transport failure is recoverable and does not claim paid access',
    () async {
      store.available = false;
      await billing.restore();
      expect(billing.message, contains('Could not check previous purchases'));

      store.available = true;
      store.restoreFails = true;
      await billing.restore();
      expect(billing.message, contains('could not be restored'));
      expect(store.bought, isEmpty);
    },
  );
  testWidgets(
    'opening plans loads prices automatically and retries a failed store lookup',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      store.available = false;
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) {
              ScreenUtil.init(context);
              return child!;
            },
            home: const SubscriptionScreen(),
          ),
        );
        await tester.pumpAndSettle();
        final retry = find.byKey(const ValueKey('refresh-store-options'));
        expect(billing.catalogLoadFailed, true);
        await tester.ensureVisible(retry);
        store.available = true;
        await tester.tap(retry);
        await tester.pumpAndSettle();
        expect(retry, findsNothing);
        expect(billing.catalogLoadFailed, false);
        expect(billing.products, hasLength(2));
        expect(billing.enabled, true);
        expect(billing.loading, false);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
}
