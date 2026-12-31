import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/auth_config.dart';
import '../core/config/monetization_config.dart';
import 'purchase_verifier.dart';

/// Store subscription access plus one rewarded-ad download authorization.
class DownloadAccessService extends ChangeNotifier {
  DownloadAccessService({
    this.skipInitialization = false,
    this.skipPrefsInit = false,
    InAppPurchase? store,
    PurchaseVerifier? purchaseVerifier,
    http.Client? httpClient,
  }) : _providedStore = store,
       _purchaseVerifier = purchaseVerifier ?? FirebasePlayPurchaseVerifier(),
       _providedHttpClient = httpClient;

  static const _previewSubKey = 'noorify_preview_subscription_v1';
  static const _serverSubKey = 'sakinah_server_subscription_v1';
  static const subscriptionProductId = MonetizationConfig.monthlyProductId;
  static const yearlySubscriptionProductId = MonetizationConfig.yearlyProductId;

  final bool skipInitialization;
  final bool skipPrefsInit;
  final InAppPurchase? _providedStore;
  final PurchaseVerifier _purchaseVerifier;
  final http.Client? _providedHttpClient;
  InAppPurchase get _store => _providedStore ?? InAppPurchase.instance;

  SharedPreferences? _prefs;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  ProductDetails? _monthlyProduct;
  ProductDetails? _yearlyProduct;
  bool _storeAvailable = false;
  bool _hasStoreSubscription = false;
  bool _hasServerSubscription = false;
  String? _serverSubscriptionEmail;
  String? _serverProductId;
  String? _serverStoreLabel;
  String? _serverRenewsAt;
  bool _hasPreviewSubscription = false;
  bool _initialized = false;
  bool _busy = false;
  String? _statusMessage;

  bool get initialized => _initialized;
  bool get storeAvailable => _storeAvailable;
  bool get hasSubscription =>
      _hasStoreSubscription ||
      _hasServerSubscription ||
      (kDebugMode && _hasPreviewSubscription);
  bool get hasServerSubscription => _hasServerSubscription;
  String? get activePlanId => _serverProductId;
  String? get subscriptionSourceLabel => _serverStoreLabel;
  String? get subscriptionRenewsAt => _serverRenewsAt;
  bool get hasPreviewSubscription => kDebugMode && _hasPreviewSubscription;
  bool get storeProductReady =>
      _storeAvailable && (_monthlyProduct != null || _yearlyProduct != null);
  bool get purchaseReady => _purchaseVerifier.isReady;
  String get purchaseReadinessMessage => _purchaseVerifier.readinessMessage;
  bool get busy => _busy;
  String? get statusMessage => _statusMessage;
  ProductDetails? get monthlyProduct => _monthlyProduct;
  ProductDetails? get yearlyProduct => _yearlyProduct;
  ProductDetails? get subscriptionProduct => _monthlyProduct ?? _yearlyProduct;
  String get storeName =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'App Store' : 'Google Play';

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    if (!skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _hasPreviewSubscription =
            kDebugMode && (_prefs?.getBool(_previewSubKey) ?? false);
        _loadCachedServerSubscription();
      } catch (_) {}
    }
    if (skipInitialization || !_supportsNativeStore) {
      _statusMessage = _hasPreviewSubscription
          ? 'Sakinah Plus preview is active.'
          : 'Store billing requires Google Play / App Store.';
      notifyListeners();
      return;
    }

    _purchaseSubscription = _store.purchaseStream.listen(
      _handlePurchases,
      onError: (Object error) {
        _statusMessage = 'Purchase updates failed: $error';
        notifyListeners();
      },
    );
    try {
      await MobileAds.instance.initialize();
      _storeAvailable = await _store.isAvailable();
      if (_storeAvailable) {
        final response = await _store.queryProductDetails({
          subscriptionProductId,
          yearlySubscriptionProductId,
        });
        for (final p in response.productDetails) {
          if (p.id == subscriptionProductId) _monthlyProduct = p;
          if (p.id == yearlySubscriptionProductId) _yearlyProduct = p;
        }
        if (response.error != null) {
          _statusMessage =
              'Could not load store products: ${response.error!.message}';
        } else if (response.productDetails.isEmpty && !_hasServerSubscription) {
          _statusMessage =
              'Create "$subscriptionProductId" & "$yearlySubscriptionProductId" in Google Play Console to enable live billing.';
        }
        if (_purchaseVerifier.isReady) await _store.restorePurchases();
      } else {
        _statusMessage = 'The app store is currently unavailable.';
      }
    } on PlatformException catch (error) {
      _statusMessage = 'Billing or ads setup failed: ${error.message}';
    } catch (error) {
      _statusMessage = 'Billing or ads setup failed: $error';
    }
    notifyListeners();
  }

  bool get _supportsNativeStore =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  void _loadCachedServerSubscription() {
    final raw = _prefs?.getString(_serverSubKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (map['active'] == true) {
        _hasServerSubscription = true;
        _serverSubscriptionEmail = map['email'] as String?;
        _serverProductId = map['productId'] as String?;
        _serverStoreLabel = map['store'] as String?;
        _serverRenewsAt = map['renewsAt'] as String?;
      }
    } catch (_) {}
  }

  /// Clears server-synced Sakinah Plus entitlement (e.g. on sign-out).
  Future<void> clearServerEntitlement() async {
    final had = _hasServerSubscription;
    _hasServerSubscription = false;
    _serverSubscriptionEmail = null;
    _serverProductId = null;
    _serverStoreLabel = null;
    _serverRenewsAt = null;
    await _prefs?.remove(_serverSubKey);
    if (had) notifyListeners();
  }

  /// Syncs the signed-in user (and Google ID token when present) with Sakinah's
  /// backend so Firebase Auth / Firestore Accounts stay up to date and any
  /// Admin-Granted or Play-Verified Sakinah Plus subscription activates in-app.
  ///
  /// Returns `true` if the backend flagged the account as suspended.
  Future<bool> syncRemoteEntitlement({
    required String email,
    String? idToken,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.contains('@')) return false;

    // Clear stale cache if switching accounts.
    if (_serverSubscriptionEmail != null &&
        _serverSubscriptionEmail != cleanEmail) {
      await clearServerEntitlement();
    }

    // Stay offline & deterministic inside isolated unit tests unless a mock client is provided.
    if (skipPrefsInit && _providedHttpClient == null) return false;

    final httpClient = _providedHttpClient ?? http.Client();
    try {
      final uri = Uri.parse('${AuthConfig.backendBaseUrl}/api/app/sync');
      final res = await httpClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': cleanEmail,
              if (idToken != null && idToken.trim().isNotEmpty)
                'idToken': idToken.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode != 200) return false;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['ok'] != true) return false;

      if (data['suspended'] == true) {
        await clearServerEntitlement();
        _statusMessage = 'This account has been suspended by the administrator.';
        notifyListeners();
        return true;
      }

      final sub = data['subscription'] as Map<String, dynamic>?;
      final isActive = sub?['active'] == true;
      if (isActive) {
        _hasServerSubscription = true;
        _serverSubscriptionEmail = cleanEmail;
        _serverProductId = sub?['productId'] as String?;
        _serverStoreLabel = (sub?['store'] as String?) ?? 'Sakinah Plus';
        _serverRenewsAt = sub?['renewsAt'] as String?;
        _statusMessage = _serverProductId == yearlySubscriptionProductId
            ? 'Sakinah Plus Annual is active ($_serverStoreLabel).'
            : 'Sakinah Plus Monthly is active ($_serverStoreLabel).';
        await _prefs?.setString(
          _serverSubKey,
          jsonEncode({
            'active': true,
            'email': cleanEmail,
            'productId': _serverProductId,
            'store': _serverStoreLabel,
            'renewsAt': _serverRenewsAt,
          }),
        );
      } else {
        _hasServerSubscription = false;
        _serverSubscriptionEmail = null;
        _serverProductId = null;
        _serverStoreLabel = null;
        _serverRenewsAt = null;
        await _prefs?.remove(_serverSubKey);
      }
      notifyListeners();
      return false;
    } catch (_) {
      // Offline — keep any cached entitlement for the same email
      return false;
    } finally {
      if (_providedHttpClient == null) httpClient.close();
    }
  }

  /// Re-queries Google Play / App Store subscription products without restarting.
  Future<void> refreshStoreProducts() async {
    if (skipInitialization || !_supportsNativeStore) {
      _statusMessage = 'Store billing requires Google Play / App Store.';
      notifyListeners();
      return;
    }
    _busy = true;
    notifyListeners();
    try {
      _storeAvailable = await _store.isAvailable();
      if (_storeAvailable) {
        final response = await _store.queryProductDetails({
          subscriptionProductId,
          yearlySubscriptionProductId,
        });
        _monthlyProduct = null;
        _yearlyProduct = null;
        for (final p in response.productDetails) {
          if (p.id == subscriptionProductId) _monthlyProduct = p;
          if (p.id == yearlySubscriptionProductId) _yearlyProduct = p;
        }
        if (response.error != null) {
          _statusMessage =
              'Could not load store products: ${response.error!.message}';
        } else if (response.productDetails.isEmpty) {
          _statusMessage =
              'No active Play Console subscription products found yet for "$subscriptionProductId" / "$yearlySubscriptionProductId".';
        } else {
          _statusMessage = 'Google Play subscription products are connected.';
        }
      } else {
        _statusMessage = 'Google Play Store is unavailable on this device.';
      }
    } on PlatformException catch (error) {
      _statusMessage = 'Store refresh failed: ${error.message}';
    } catch (error) {
      _statusMessage = 'Store refresh failed: $error';
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Activates local Sakinah Plus subscription preview for isolated unit tests.
  Future<void> activatePreviewSubscription() async {
    if (!kDebugMode) {
      _statusMessage =
          'Subscription preview is only available in debug builds.';
      notifyListeners();
      return;
    }
    _hasPreviewSubscription = true;
    _statusMessage =
        'Sakinah Plus is active! Enjoy ad-free listening & offline downloads.';
    notifyListeners();
    await _prefs?.setBool(_previewSubKey, true);
  }

  Future<void> cancelPreviewSubscription() async {
    _hasPreviewSubscription = false;
    _statusMessage = 'Switched back to Free plan (ads enabled).';
    notifyListeners();
    await _prefs?.setBool(_previewSubKey, false);
  }

  ProductDetails? productForSelection({required bool yearly}) {
    return yearly
        ? (_yearlyProduct ?? _monthlyProduct)
        : (_monthlyProduct ?? _yearlyProduct);
  }

  Future<void> buySubscription({bool yearly = false}) async {
    if (!_purchaseVerifier.isReady) {
      _statusMessage = _purchaseVerifier.readinessMessage;
      notifyListeners();
      return;
    }
    final product = productForSelection(yearly: yearly);
    if (!_storeAvailable || product == null) {
      _statusMessage ??= 'Subscription is not configured in the app store yet.';
      notifyListeners();
      return;
    }
    _busy = true;
    _statusMessage = 'Opening the app store...';
    notifyListeners();
    try {
      final started = await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!started) {
        _statusMessage = 'The store could not start the purchase.';
      }
    } on PlatformException catch (error) {
      _statusMessage = 'Purchase could not start: ${error.message}';
    } catch (error) {
      _statusMessage = 'Purchase could not start: $error';
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> restorePurchases({String? email, String? idToken}) async {
    _busy = true;
    notifyListeners();
    try {
      if (email != null && email.contains('@')) {
        await syncRemoteEntitlement(email: email, idToken: idToken);
        if (_hasServerSubscription) {
          return;
        }
      }
      if (!_purchaseVerifier.isReady) {
        _statusMessage = _purchaseVerifier.readinessMessage;
        return;
      }
      if (!_storeAvailable) {
        _statusMessage = 'The app store is unavailable on this device.';
        return;
      }
      await _store.restorePurchases();
      _statusMessage = 'Checking purchases with the app store...';
    } on PlatformException catch (error) {
      _statusMessage = 'Could not restore purchases: ${error.message}';
    } catch (error) {
      _statusMessage = 'Could not restore purchases: $error';
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> _handlePurchases(List<PurchaseDetails> purchases) async {
    var sawVerifiedPurchase = false;
    var hasActivePurchase = false;

    for (final purchase in purchases) {
      final isKnownSub =
          purchase.productID == subscriptionProductId ||
          purchase.productID == yearlySubscriptionProductId;
      var verifiedByServer = false;
      if (isKnownSub &&
          (purchase.status == PurchaseStatus.purchased ||
              purchase.status == PurchaseStatus.restored)) {
        try {
          final isActive = await _purchaseVerifier.verify(purchase);
          verifiedByServer = true;
          sawVerifiedPurchase = true;
          hasActivePurchase = hasActivePurchase || isActive;
          _statusMessage = isActive
              ? 'Sakinah Plus is active on this store account.'
              : 'Google Play did not confirm an active Sakinah Plus subscription.';
        } catch (error) {
          _statusMessage =
              'Purchase could not be verified and was not activated: $error';
        }
      } else if (purchase.status == PurchaseStatus.pending) {
        _statusMessage = 'Purchase is pending store approval.';
      } else if (purchase.status == PurchaseStatus.error) {
        _statusMessage = 'Purchase failed: ${purchase.error?.message}';
      }

      if (purchase.pendingCompletePurchase && verifiedByServer) {
        try {
          await _store.completePurchase(purchase);
        } on PlatformException catch (error) {
          _statusMessage =
              'Could not finish the store transaction: ${error.message}';
        }
      }
    }
    if (sawVerifiedPurchase) _hasStoreSubscription = hasActivePurchase;
    _busy = false;
    notifyListeners();
  }

  Future<bool> authorizeDownload() async {
    if (hasSubscription) return true;
    _statusMessage =
        'Subscribe to Sakinah Plus to download tracks for offline listening.';
    notifyListeners();
    return false;
  }

  /// Optional helper to load & display a rewarded AdMob ad.
  Future<bool> showRewardedAd() async {
    final completer = Completer<bool>();
    final unitId = MonetizationConfig.rewardedAdUnitId;
    if (unitId.isEmpty) return false;

    _statusMessage = 'Loading a rewarded ad...';
    notifyListeners();
    try {
      await RewardedAd.load(
        adUnitId: unitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) {
                ad.dispose();
                if (!completer.isCompleted) {
                  _statusMessage = 'Watch the full ad to unlock this download.';
                  completer.complete(false);
                }
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                ad.dispose();
                _statusMessage = 'Could not show the ad: ${error.message}';
                if (!completer.isCompleted) completer.complete(false);
                notifyListeners();
              },
            );
            unawaited(
              ad.show(
                onUserEarnedReward: (_, _) {
                  _statusMessage = 'Ad reward earned. Download is unlocked.';
                  if (!completer.isCompleted) completer.complete(true);
                  notifyListeners();
                },
              ),
            );
          },
          onAdFailedToLoad: (error) {
            _statusMessage = 'No rewarded ad is available: ${error.message}';
            if (!completer.isCompleted) completer.complete(false);
            notifyListeners();
          },
        ),
      );
      return await completer.future.timeout(
        const Duration(minutes: 3),
        onTimeout: () {
          _statusMessage = 'The rewarded ad took too long to finish.';
          return false;
        },
      );
    } on PlatformException catch (error) {
      _statusMessage = 'Could not load a rewarded ad: ${error.message}';
      notifyListeners();
      return false;
    } catch (error) {
      _statusMessage = 'Could not load a rewarded ad: $error';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _purchaseSubscription?.cancel();
    super.dispose();
  }
}
