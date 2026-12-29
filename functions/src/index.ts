import { createHash } from 'node:crypto';

import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { initializeApp } from 'firebase-admin/app';
import { google } from 'googleapis';
import { HttpsError, onCall } from 'firebase-functions/v2/https';

import {
  subscriptionIsActive,
  subscriptionProductIds,
} from './purchase-validation';

initializeApp();

const packageName = 'com.noorify.app.quran_app';
const database = getFirestore();

export const validateGooglePlaySubscription = onCall(
  { region: 'us-central1' },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError(
        'unauthenticated',
        'Sign in with Noorify before validating a subscription.',
      );
    }

    const productId = request.data?.productId;
    const purchaseToken = request.data?.purchaseToken;
    if (
      typeof productId !== 'string' ||
      !subscriptionProductIds.has(productId) ||
      typeof purchaseToken !== 'string' ||
      purchaseToken.trim().length < 10 ||
      purchaseToken.length > 5000
    ) {
      throw new HttpsError('invalid-argument', 'Invalid Play purchase data.');
    }

    try {
      const googleAuth = new google.auth.GoogleAuth({
        scopes: ['https://www.googleapis.com/auth/androidpublisher'],
      });
      const publisher = google.androidpublisher({
        version: 'v3',
        auth: googleAuth,
      });
      const response = await publisher.purchases.subscriptionsv2.get({
        packageName,
        token: purchaseToken,
      });
      const active = subscriptionIsActive(
        response.data,
        productId,
        Date.now(),
      );

      if (active) {
        const tokenHash = createHash('sha256')
          .update(purchaseToken)
          .digest('hex');
        const tokenReference = database
          .collection('verifiedPlayPurchaseTokens')
          .doc(tokenHash);

        await database.runTransaction(async (transaction) => {
          const existing = await transaction.get(tokenReference);
          const existingUid = existing.get('uid');
          if (existing.exists && existingUid !== request.auth?.uid) {
            throw new HttpsError(
              'permission-denied',
              'This Play purchase is already linked to another Noorify account.',
            );
          }
          transaction.set(
            tokenReference,
            {
              uid: request.auth?.uid,
              productId,
              lastValidatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true },
          );
        });
      }

      return { active };
    } catch (error) {
      if (error instanceof HttpsError) throw error;
      console.error('Google Play subscription verification failed.');
      throw new HttpsError(
        'internal',
        'Google Play could not verify this subscription. No access was granted.',
      );
    }
  },
);
