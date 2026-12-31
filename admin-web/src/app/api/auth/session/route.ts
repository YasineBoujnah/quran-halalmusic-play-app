import { NextResponse } from 'next/server';
import { getActiveSession } from '@/lib/auth';
import { isFirebaseConfigured } from '@/lib/data-store';

export async function GET() {
  const session = await getActiveSession();
  return NextResponse.json({
    ...session,
    firebaseConfigured: isFirebaseConfigured(),
  });
}
