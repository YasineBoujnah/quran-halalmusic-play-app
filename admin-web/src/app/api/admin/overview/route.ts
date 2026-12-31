import { NextResponse } from 'next/server';
import { getActiveSession } from '@/lib/auth';
import { getAdminOverview } from '@/lib/data-store';

export async function GET() {
  const session = await getActiveSession();
  if (!session.authenticated) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }
  const data = await getAdminOverview();
  return NextResponse.json(data);
}
