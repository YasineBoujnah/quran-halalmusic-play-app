import { NextRequest, NextResponse } from 'next/server';
import { syncAppUserAndEntitlement } from '@/lib/data-store';

export async function POST(req: NextRequest) {
  try {
    const body = (await req.json()) as {
      idToken?: string;
      email?: string;
    };

    const hasToken = typeof body.idToken === 'string' && body.idToken.trim().length > 20;
    const hasEmail = typeof body.email === 'string' && body.email.includes('@');
    if (!hasToken && !hasEmail) {
      return NextResponse.json(
        { ok: false, error: 'A Google ID token or valid email is required.' },
        { status: 400 },
      );
    }

    const result = await syncAppUserAndEntitlement({
      idToken: body.idToken,
      email: body.email,
    });
    return NextResponse.json(result, { status: result.ok ? 200 : 503 });
  } catch {
    return NextResponse.json(
      { ok: false, error: 'Invalid sync request payload.' },
      { status: 400 },
    );
  }
}
