import assert from 'node:assert/strict';
import test from 'node:test';

import { subscriptionIsActive } from './purchase-validation';

const now = Date.parse('2026-12-08T12:00:00.000Z');
const future = '2026-12-09T12:00:00.000Z';

test('grants access for a matching active subscription before expiry', () => {
  assert.equal(
    subscriptionIsActive(
      {
        subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE',
        lineItems: [
          { productId: 'noorify_plus_monthly', expiryTime: future },
        ],
      },
      'noorify_plus_monthly',
      now,
    ),
    true,
  );
});

test('keeps canceled subscriptions active until their paid-through date', () => {
  assert.equal(
    subscriptionIsActive(
      {
        subscriptionState: 'SUBSCRIPTION_STATE_CANCELED',
        lineItems: [
          { productId: 'noorify_plus_yearly', expiryTime: future },
        ],
      },
      'noorify_plus_yearly',
      now,
    ),
    true,
  );
});

test('rejects expired, paused, and mismatched subscriptions', () => {
  const expired = {
    subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE',
    lineItems: [
      { productId: 'noorify_plus_monthly', expiryTime: '2026-12-07T12:00:00Z' },
    ],
  };
  assert.equal(subscriptionIsActive(expired, 'noorify_plus_monthly', now), false);
  assert.equal(
    subscriptionIsActive(
      {
        subscriptionState: 'SUBSCRIPTION_STATE_PAUSED',
        lineItems: [
          { productId: 'noorify_plus_monthly', expiryTime: future },
        ],
      },
      'noorify_plus_monthly',
      now,
    ),
    false,
  );
  assert.equal(
    subscriptionIsActive(
      {
        subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE',
        lineItems: [
          { productId: 'noorify_plus_yearly', expiryTime: future },
        ],
      },
      'noorify_plus_monthly',
      now,
    ),
    false,
  );
});
