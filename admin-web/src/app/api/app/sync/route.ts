import { NextRequest, NextResponse } from 'next/server';
import { syncAppUserAndEntitlement } from '@/lib/data-store';
import type {
  ImportantNotificationPayload,
  KhatmahProgressPayload,
} from '@/lib/types';

export async function POST(req: NextRequest) {
  try {
    const body = (await req.json()) as {
      idToken?: string;
      email?: string;
      khatmah?: Partial<KhatmahProgressPayload>;
      importantNotifications?: Partial<ImportantNotificationPayload>[];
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
      khatmah: body.khatmah,
      importantNotifications: body.importantNotifications,
    });
    return NextResponse.json(result, { status: result.ok ? 200 : 503 });
  } catch {
    return NextResponse.json(
      { ok: false, error: 'Invalid sync request payload.' },
      { status: 400 },
    );
  }
}
