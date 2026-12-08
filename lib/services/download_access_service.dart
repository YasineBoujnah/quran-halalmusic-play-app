import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Store subscription access plus one rewarded-ad download authorization.
class DownloadAccessService extends ChangeNotifier {
  DownloadAccessService({
    this.skipInitialization = false,
    this.skipPrefsInit = false,
    InAppPurchase? store,
  }) : _providedStore = store;

  static const _previewSubKey = 'noorify_preview_subscription_v1';
  static const subscriptionProductId = 'noorify_plus_monthly';
  static const _androidTestRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const _iosTestRewardedId = 'ca-app-pub-3940256099942544/1712485313';

  final bool skipInitialization;
  final bool skipPrefsInit;
  final InAppPurchase? _providedStore;
  InAppPurchase get _store => _providedStore ?? InAppPurchase.instance;

  SharedPreferences? _prefs;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  ProductDetails? _subscriptionProduct;
  bool _storeAvailable = false;
  bool _hasStoreSubscription = false;
  bool _hasPreviewSubscription = false;
  bool _initialized = false;
  bool _busy = false;
  String? _statusMessage;

  bool get initialized => _initialized;
  bool get storeAvailable => _storeAvailable;
  bool get hasSubscription => _hasStoreSubscription || _hasPreviewSubscription;
  bool get hasPreviewSubscription => _hasPreviewSubscription;
  bool get storeProductReady => _storeAvailable && _subscriptionProduct != null;
  bool get busy => _busy;
  String? get statusMessage => _statusMessage;
  ProductDetails? get subscriptionProduct => _subscriptionProduct;
  String get storeName =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'App Store' : 'Google Play';

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    if (!skipPrefsInit) {
      try {
        _prefs = await SharedPreferences.getInstance();
        _hasPreviewSubscription = _prefs?.getBool(_previewSubKey) ?? false;
      } catch (_) {}
    }
    if (skipInitialization || !_supportsNativeStore) {
      _statusMessage = _hasPreviewSubscription
          ? 'Noorify Plus preview is active.'
          : 'Store billing requires Google Play / App Store; preview plan available below.';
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
        });
        _subscriptionProduct = response.productDetails.isEmpty
            ? null
            : response.productDetails.first;
        if (response.error != null) {
          _statusMessage =
              'Could not load store products: ${response.error!.message}';
        } else if (response.notFoundIDs.isNotEmpty) {
          _statusMessage =
              'Create "$subscriptionProductId" in Google Play Console to enable subscriptions.';
        }
        await _store.restorePurchases();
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

  /// Activates local Noorify Plus subscription preview when store billing isn't configured.
  Future<void> activatePreviewSubscription() async {
    _hasPreviewSubscription = true;
    _statusMessage = 'Noorify Plus is active! Enjoy ad-free listening & offline downloads.';
    notifyListeners();
    await _prefs?.setBool(_previewSubKey, true);
  }

  Future<void> cancelPreviewSubscription() async {
    _hasPreviewSubscription = false;
    _statusMessage = 'Switched back to Free plan (ads enabled).';
    notifyListeners();
    await _prefs?.setBool(_previewSubKey, false);
  }

  Future<void> buySubscription() async {
    final product = _subscriptionProduct;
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
    for (final purchase in purchases) {
      if (purchase.productID == subscriptionProductId &&
          (purchase.status == PurchaseStatus.purchased ||
              purchase.status == PurchaseStatus.restored) &&
          purchase.verificationData.serverVerificationData.isNotEmpty) {
        _hasStoreSubscription = true;
        _statusMessage = 'Noorify Plus is active on this store account.';
      } else if (purchase.status == PurchaseStatus.pending) {
        _statusMessage = 'Purchase is pending store approval.';
      } else if (purchase.status == PurchaseStatus.error) {
        _statusMessage = 'Purchase failed: ${purchase.error?.message}';
      }

      if (purchase.pendingCompletePurchase) {
        try {
          await _store.completePurchase(purchase);
        } on PlatformException catch (error) {
          _statusMessage =
              'Could not finish the store transaction: ${error.message}';
        }
      }
    }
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
    final unitId = switch (defaultTargetPlatform) {
      TargetPlatform.android => const String.fromEnvironment(
        'ADMOB_ANDROID_REWARDED_ID',
        defaultValue: _androidTestRewardedId,
      ),
      TargetPlatform.iOS => const String.fromEnvironment(
        'ADMOB_IOS_REWARDED_ID',
        defaultValue: _iosTestRewardedId,
      ),
      _ => '',
    };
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
