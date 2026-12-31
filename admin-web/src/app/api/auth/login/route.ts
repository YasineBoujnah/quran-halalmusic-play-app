import { NextRequest, NextResponse } from 'next/server';
import {
  getAdminEmail,
  setSessionCookie,
  verifyAdminCredentials,
} from '@/lib/auth';

export async function POST(req: NextRequest) {
  try {
    const body = (await req.json()) as { email?: string; password?: string };
    const email = (body.email ?? getAdminEmail()).trim();
    const password = body.password ?? '';

    const check = verifyAdminCredentials(email, password);
    if (!check.ok) {
      return NextResponse.json({ error: check.error }, { status: 401 });
    }

    await setSessionCookie(email.toLowerCase());
    return NextResponse.json({ ok: true, email: email.toLowerCase() });
  } catch {
    return NextResponse.json(
      { error: 'Invalid sign-in payload.' },
      { status: 400 },
    );
  }
}
