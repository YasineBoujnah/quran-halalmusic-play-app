export const subscriptionProductIds = new Set([
  'noorify_plus_monthly',
  'noorify_plus_yearly',
]);

export interface PlaySubscriptionV2 {
  subscriptionState?: string | null;
  lineItems?: Array<{
    productId?: string | null;
    expiryTime?: string | null;
  }> | null;
}

const entitledStates = new Set([
  'SUBSCRIPTION_STATE_ACTIVE',
  'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
  'SUBSCRIPTION_STATE_CANCELED',
]);

export function subscriptionIsActive(
  subscription: PlaySubscriptionV2,
  requestedProductId: string,
  now: number = Date.now(),
): boolean {
  if (!subscriptionProductIds.has(requestedProductId)) return false;
  if (!entitledStates.has(subscription.subscriptionState ?? '')) return false;

  return (
    subscription.lineItems?.some((item) => {
      if (item.productId !== requestedProductId || !item.expiryTime) {
        return false;
      }
      const expiry = Date.parse(item.expiryTime);
      return Number.isFinite(expiry) && expiry > now;
    }) ?? false
  );
}
