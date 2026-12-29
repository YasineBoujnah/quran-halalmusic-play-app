import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

abstract interface class PurchaseVerifier {
  bool get isReady;
  String get readinessMessage;
  Future<bool> verify(PurchaseDetails purchase);
}

class FirebasePlayPurchaseVerifier implements PurchaseVerifier {
  static const _region = 'us-central1';
  static const _functionName = 'validateGooglePlaySubscription';

  @override
  bool get isReady {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        Firebase.apps.isEmpty) {
      return false;
    }

    final user = FirebaseAuth.instance.currentUser;
    return user != null &&
        (user.emailVerified ||
            user.providerData.any(
              (provider) => provider.providerId == 'google.com',
            ));
  }

  @override
  String get readinessMessage {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return 'Secure subscription verification is currently available on Android only.';
    }
    if (Firebase.apps.isEmpty) {
      return 'Configure Firebase and sign in with a verified Noorify account before subscribing.';
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return 'Sign in with a verified Noorify account before subscribing.';
    }
    if (!user.emailVerified &&
        !user.providerData.any(
          (provider) => provider.providerId == 'google.com',
        )) {
      return 'Verify your email before subscribing.';
    }
    return 'Secure purchase verification is not ready.';
  }

  @override
  Future<bool> verify(PurchaseDetails purchase) async {
    if (!isReady) throw StateError(readinessMessage);

    final purchaseToken = purchase.verificationData.serverVerificationData
        .trim();
    if (purchaseToken.isEmpty) {
      throw StateError('Google Play did not provide a purchase token.');
    }

    final callable = FirebaseFunctions.instanceFor(
      app: Firebase.app(),
      region: _region,
    ).httpsCallable(_functionName);
    final response = await callable.call({
      'productId': purchase.productID,
      'purchaseToken': purchaseToken,
    });

    final data = response.data;
    if (data is! Map) {
      throw const FormatException(
        'The purchase verification service returned an invalid response.',
      );
    }
    return data['active'] == true;
  }
}
