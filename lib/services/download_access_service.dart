import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/monetization_config.dart';
import 'purchase_verifier.dart';

/// Store subscription access plus one rewarded-ad download authorization.
class DownloadAccessService extends ChangeNotifier {
  DownloadAccessService({
    this.skipInitialization = false,
    this.skipPrefsInit = false,
    InAppPurchase? store,
    PurchaseVerifier? purchaseVerifier,
  }) : _providedStore = store,
       _purchaseVerifier = purchaseVerifier ?? FirebasePlayPurchaseVerifier();

  static const _previewSubKey = 'noorify_preview_subscription_v1';
  static const subscriptionProductId = MonetizationConfig.monthlyProductId;
  static const yearlySubscriptionProductId = MonetizationConfig.yearlyProductId;

  final bool skipInitialization;
  final bool skipPrefsInit;
  final InAppPurchase? _providedStore;
  final PurchaseVerifier _purchaseVerifier;
  InAppPurchase get _store => _providedStore ?? InAppPurchase.instance;

  SharedPreferences? _prefs;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  ProductDetails? _monthlyProduct;
  ProductDetails? _yearlyProduct;
  bool _storeAvailable = false;
  bool _hasStoreSubscription = false;
  bool _hasPreviewSubscription = false;
  bool _initialized = false;
  bool _busy = false;
  String? _statusMessage;

  bool get initialized => _initialized;
  bool get storeAvailable => _storeAvailable;
  bool get hasSubscription =>
      _hasStoreSubscription || (kDebugMode && _hasPreviewSubscription);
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
      } catch (_) {}
    }
    if (skipInitialization || !_supportsNativeStore) {
      _statusMessage = _hasPreviewSubscription
          ? 'Noorify Plus preview is active.'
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
        } else if (response.productDetails.isEmpty) {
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

  /// Activates local Noorify Plus subscription preview for isolated unit tests.
  Future<void> activatePreviewSubscription() async {
    if (!kDebugMode) {
      _statusMessage =
          'Subscription preview is only available in debug builds.';
      notifyListeners();
      return;
    }
    _hasPreviewSubscription = true;
    _statusMessage =
        'Noorify Plus is active! Enjoy ad-free listening & offline downloads.';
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

  Future<void> restorePurchases() async {
    if (!_purchaseVerifier.isReady) {
      _statusMessage = _purchaseVerifier.readinessMessage;
      notifyListeners();
      return;
    }
    if (!_storeAvailable) {
      _statusMessage = 'The app store is unavailable on this device.';
      notifyListeners();
      return;
    }
    _busy = true;
    notifyListeners();
    try {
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
              ? 'Noorify Plus is active on this store account.'
              : 'Google Play did not confirm an active Noorify Plus subscription.';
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
    if (skipInitialization) {
      _statusMessage = 'Subscribe to Noorify Plus to unlock offline downloads.';
      notifyListeners();
      return false;
    }
    if (!_supportsNativeStore) {
      _statusMessage =
          'Offline downloads are only available on Android and iOS.';
      notifyListeners();
      return false;
    }
    return _showRewardedAd();
  }

  Future<bool> _showRewardedAd() async {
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
