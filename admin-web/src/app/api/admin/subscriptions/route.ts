import { NextRequest, NextResponse } from 'next/server';
import { getActiveSession } from '@/lib/auth';
import {
  grantSubscription,
  updateSubscriptionStatus,
} from '@/lib/data-store';
import type { SubscriptionPlan, SubscriptionStatus } from '@/lib/types';

const VALID_PLANS = new Set<SubscriptionPlan>([
  'noorify_plus_monthly',
  'noorify_plus_yearly',
]);

const VALID_STATUSES = new Set<SubscriptionStatus>([
  'SUBSCRIPTION_STATE_ACTIVE',
  'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
  'SUBSCRIPTION_STATE_CANCELED',
  'SUBSCRIPTION_STATE_EXPIRED',
]);

export async function POST(req: NextRequest) {
  const session = await getActiveSession();
  if (!session.authenticated) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }

  const body = (await req.json()) as {
    email?: string;
    productId?: SubscriptionPlan;
  };
  const email = body.email?.trim() ?? '';
  if (!email.includes('@') || !body.productId || !VALID_PLANS.has(body.productId)) {
    return NextResponse.json(
      { error: 'Valid email and subscription plan are required.' },
      { status: 400 },
    );
  }

  try {
    const created = await grantSubscription({ email, productId: body.productId });
    return NextResponse.json({ ok: true, subscription: created });
  } catch (err) {
    return NextResponse.json(
      { error: err instanceof Error ? err.message : 'Could not grant subscription.' },
      { status: 503 },
    );
  }
}

export async function PATCH(req: NextRequest) {
  const session = await getActiveSession();
  if (!session.authenticated) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }

  const body = (await req.json()) as {
    id?: string;
    status?: SubscriptionStatus;
  };
  if (!body.id || !body.status || !VALID_STATUSES.has(body.status)) {
    return NextResponse.json(
      { error: 'Valid subscription ID and status are required.' },
      { status: 400 },
    );
  }

  try {
    await updateSubscriptionStatus(body.id, body.status);
    return NextResponse.json({ ok: true });
  } catch (err) {
    return NextResponse.json(
      { error: err instanceof Error ? err.message : 'Update failed.' },
      { status: 503 },
    );
  }
}
