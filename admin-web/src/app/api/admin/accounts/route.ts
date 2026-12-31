import { NextRequest, NextResponse } from 'next/server';
import { getActiveSession } from '@/lib/auth';
import { updateAccountAction } from '@/lib/data-store';

export async function PATCH(req: NextRequest) {
  const session = await getActiveSession();
  if (!session.authenticated) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }

  const body = (await req.json()) as {
    uid?: string;
    action?: 'suspend' | 'activate' | 'delete';
  };
  if (
    !body.uid ||
    (body.action !== 'suspend' &&
      body.action !== 'activate' &&
      body.action !== 'delete')
  ) {
    return NextResponse.json(
      { error: 'Valid uid and action (suspend|activate|delete) required.' },
      { status: 400 },
    );
  }

  try {
    await updateAccountAction({ uid: body.uid, action: body.action });
    return NextResponse.json({ ok: true });
  } catch (err) {
    return NextResponse.json(
      { error: err instanceof Error ? err.message : 'Account update failed.' },
      { status: 503 },
    );
  }
}
