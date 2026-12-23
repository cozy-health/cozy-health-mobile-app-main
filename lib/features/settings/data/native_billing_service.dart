import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'store_package_option.dart';
import '../../../core/api/api_client.dart';
import '../../../core/services/local_db_service.dart';
import '../../../core/services/age_eligibility_service.dart';
import '../../../core/services/network_status.dart';
import '../../../core/storage/token_storage.dart';

enum PurchaseProblem { notStarted, notCompleted }

class NativeBillingService extends ChangeNotifier {
  NativeBillingService._();
  static final instance = NativeBillingService._();
  late final _store = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  StreamSubscription<void>? _accountChanges;
  String? _owner, _token, _accountToken;
  List<ProductDetails> products = [];
  Map<String, dynamic> catalog = {};
  bool enabled = false, studentEligible = false, busy = false;
  bool loading = false;
  bool catalogLoadFailed = false;
  int verificationRevision = 0;
  int _loadGeneration = 0;
  bool studentReverificationRequired = false;
  String? message;
  Future<void> load() async {
    if (busy) return;
    final generation = ++_loadGeneration;
    loading = true;
    catalogLoadFailed = false;
    message = null;
    notifyListeners();
    try {
      await _load(generation);
    } catch (_) {
      if (generation == _loadGeneration) {
        catalogLoadFailed = true;
      }
      rethrow;
    } finally {
      if (generation == _loadGeneration) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _load(int generation) async {
    _accountChanges ??= LocalDbService().accountChanges.listen((_) {
      _loadGeneration++;
      loading = false;
      catalogLoadFailed = false;
      _owner = null;
      _token = null;
      _accountToken = null;
      products = [];
      catalog = {};
      enabled = false;
      studentEligible = false;
      studentReverificationRequired = false;
      busy = false;
      message = null;
      problem = null;
      _attempt = null;
      notifyListeners();
    });
    if (kIsWeb ||
        !{
          TargetPlatform.android,
          TargetPlatform.iOS,
        }.contains(defaultTargetPlatform)) {
      return;
    }
    products = [];
    catalog = {};
    enabled = false;
    if (!await _ageAllowsStore()) return;
    final owner = LocalDbService().activeUserId;
    final token = await TokenStorage().getToken();
    if (owner != _owner || token != _token) {
      busy = false;
    }
    if (owner == null ||
        token == null ||
        kIsWeb ||
        !{
          TargetPlatform.android,
          TargetPlatform.iOS,
        }.contains(defaultTargetPlatform)) {
      return;
    }
    final response = await ApiClient().get('/store/config');
    if (generation != _loadGeneration ||
        owner != LocalDbService().activeUserId ||
        token != await TokenStorage().getToken()) {
      return;
    }
    final data = Map<String, dynamic>.from(response.data as Map);
    _owner = owner;
    _token = token;
    _accountToken = data['account_token'] as String?;
    final platformKey = defaultTargetPlatform == TargetPlatform.iOS
        ? 'apple'
        : 'google';
    final readiness = data['platform_ready'];
    enabled =
        data['enabled'] == true &&
        (readiness is! Map || readiness[platformKey] == true);
    studentEligible = data['student_eligible'] == true;
    final eligibility = data['student_eligibility'];
    studentReverificationRequired =
        eligibility is Map &&
        eligibility['status'] != 'none' &&
        eligibility['renewal_available'] == true;
    products = [];
    catalog = Map<String, dynamic>.from(data['products'] as Map? ?? {});
    final available = enabled && await _store.isAvailable();
    if (generation != _loadGeneration ||
        owner != LocalDbService().activeUserId ||
        token != await TokenStorage().getToken()) {
      return;
    }
    if (!available) {
      catalogLoadFailed = enabled;
      enabled = false;
      notifyListeners();
      return;
    }
    // Do not start a native store connection before both account and billing gates pass.
    _subscription ??= _store.purchaseStream.listen(
      _purchases,
      onError: (_) {
        message = 'The store is unavailable. Please retry.';
        notifyListeners();
      },
    );
    final platform = defaultTargetPlatform == TargetPlatform.iOS
        ? 'apple'
        : 'google';
    final ids = catalog.entries
        .where(
          (entry) =>
              entry.value is Map &&
              (entry.value as Map)['platform'] == platform,
        )
        .map((entry) => entry.key)
        .toSet();
    final result = await _store.queryProductDetails(ids);
    if (generation != _loadGeneration ||
        owner != LocalDbService().activeUserId ||
        token != await TokenStorage().getToken()) {
      return;
    }
    products = result.productDetails;
    catalogLoadFailed = result.error != null;
    notifyListeners();
  }

  ProductDetails? _attempt;

  /// Set when a purchase the person started did not go through.
  ({PurchaseProblem kind, ProductDetails product})? problem;

  void _fail(PurchaseProblem kind) {
    final product = _attempt;
    _attempt = null;
    if (product != null) problem = (kind: kind, product: product);
  }

  /// Hands the problem to one screen, so it is shown once.
  ({PurchaseProblem kind, ProductDetails product})? takeProblem() {
    final value = problem;
    problem = null;
    return value;
  }

  Future<void> purchase(ProductDetails product) async {
    if (!await _ageAllowsStore()) return;
    if (!enabled ||
        busy ||
        _owner != LocalDbService().activeUserId ||
        _token != await TokenStorage().getToken() ||
        _accountToken == null) {
      return;
    }
    if (!products.contains(product)) return;
    StorePackageOption? selected;
    if (defaultTargetPlatform == TargetPlatform.android) {
      for (final option in StorePackageOption.fromProducts(products, catalog)) {
        if (identical(option.product, product)) selected = option;
      }
      if (selected == null) {
        message =
            'This store option is unavailable. Refresh prices before trying again.';
        notifyListeners();
        return;
      }
    }
    _attempt = product;
    problem = null;
    final owner = _owner, token = _token, accountToken = _accountToken;
    if (accountToken == null) return;
    final info = catalog[product.id];
    if (info is Map && info['tier'] == 'student' && !studentEligible) {
      message = 'Verify your school email before purchasing Student.';
      notifyListeners();
      return;
    }
    busy = true;
    message = null;
    notifyListeners();
    try {
      await ApiClient().post(
        '/store/purchase-check',
        data: {
          'platform': defaultTargetPlatform == TargetPlatform.iOS
              ? 'apple'
              : 'google',
          'product_id': product.id,
        },
      );
      if (owner != _owner ||
          token != _token ||
          accountToken != _accountToken ||
          owner != LocalDbService().activeUserId ||
          token != await TokenStorage().getToken()) {
        return;
      }
      final started = await _store.buyNonConsumable(
        purchaseParam:
            selected?.purchaseParam(accountToken) ??
            PurchaseParam(
              productDetails: product,
              applicationUserName: accountToken,
            ),
      );
      if (!started && owner == _owner && token == _token) {
        busy = false;
        message = 'Purchase did not start. No paid access was granted.';
        _fail(PurchaseProblem.notStarted);
        notifyListeners();
      }
    } catch (_) {
      if (owner != _owner || token != _token) return;
      busy = false;
      message = 'Purchase could not start. No entitlement was granted.';
      _fail(PurchaseProblem.notStarted);
      notifyListeners();
    }
  }

  Future<bool> _ageAllowsStore() async {
    final eligibility = AgeEligibilityService.instance;
    if (!eligibility.enabled) return true;
    await eligibility.refresh();
    if (eligibility.blocked || networkOffline.value != false) {
      enabled = false;
      products = [];
      busy = false;
      message =
          'Connect and complete age, guardian and consent requirements before starting a purchase.';
      notifyListeners();
      return false;
    }
    return true;
  }

  Future<void> restore() async {
    if (busy) return;
    try {
      await load();
      if (busy) return;
      if (!enabled || _accountToken == null) {
        message ??= 'Could not check previous purchases with the store.';
        notifyListeners();
        return;
      }
      final owner = _owner, token = _token;
      message =
          'Checking purchases with the store. Access is restored only after verification.';
      notifyListeners();
      try {
        await _store.restorePurchases(applicationUserName: _accountToken);
      } catch (_) {
        if (owner != _owner || token != _token) return;
        message =
            'Purchases could not be restored. Try Restore purchases again; do not purchase again.';
        notifyListeners();
      }
    } catch (_) {
      message = 'Purchases could not be restored. Try Restore purchases again.';
      notifyListeners();
    }
  }

  Future<void> _purchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) {
        busy = true;
        notifyListeners();
        continue;
      }
      if (purchase.status == PurchaseStatus.canceled ||
          purchase.status == PurchaseStatus.error) {
        busy = false;
        message =
            'Purchase cancelled or unsuccessful. No paid access was granted.';
        _fail(PurchaseProblem.notCompleted);
        notifyListeners();
        continue;
      }
      if (purchase.status != PurchaseStatus.purchased &&
          purchase.status != PurchaseStatus.restored) {
        continue;
      }
      final owner = _owner, token = _token;
      if (owner == null ||
          owner != LocalDbService().activeUserId ||
          token != await TokenStorage().getToken()) {
        continue;
      }
      try {
        final platform = defaultTargetPlatform == TargetPlatform.iOS
            ? 'apple'
            : 'google';
        final reference = platform == 'apple'
            ? purchase.purchaseID
            : purchase.verificationData.serverVerificationData;
        if (reference == null || reference.isEmpty) {
          throw StateError('No purchase reference');
        }
        await ApiClient().post(
          '/subscription/verify-receipt',
          data: {'platform': platform, 'reference': reference},
        );
        if (owner != LocalDbService().activeUserId ||
            token != await TokenStorage().getToken()) {
          continue;
        }
        if (purchase.pendingCompletePurchase) {
          await _store.completePurchase(purchase);
        }
        verificationRevision++;
        message =
            'Purchase verified. Your subscription status has been updated.';
      } catch (_) {
        if (owner != _owner || token != _token) continue;
        message =
            'Verification could not finish. Retry Restore purchases; do not purchase again.';
      }
      busy = false;
      notifyListeners();
    }
  }
}
