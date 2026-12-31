import { createHmac, timingSafeEqual } from 'node:crypto';
import { cookies } from 'next/headers';

export const SESSION_COOKIE_NAME = 'sakinah_admin_session';
const SESSION_TTL_SECONDS = 60 * 60 * 24; // 24 hours

export function getAdminEmail(): string {
  return (process.env.ADMIN_EMAIL || 'yassineboujnah567@gmail.com')
    .trim()
    .toLowerCase();
}

export function isPasswordEnforced(): boolean {
  const pwd = process.env.ADMIN_PASSWORD?.trim() ?? '';
  return pwd.length >= 8;
}

function getSigningSecret(): string {
  return (
    process.env.ADMIN_SESSION_SECRET ||
    process.env.ADMIN_PASSWORD ||
    'sakinah-preview-ephemeral-session-key'
  );
}

function safeEqual(a: string, b: string): boolean {
  const bufA = Buffer.from(a, 'utf8');
  const bufB = Buffer.from(b, 'utf8');
  if (bufA.length !== bufB.length) return false;
  return timingSafeEqual(bufA, bufB);
}

export function signSessionToken(email: string, nowMs: number = Date.now()): string {
  const exp = Math.floor(nowMs / 1000) + SESSION_TTL_SECONDS;
  const payload = Buffer.from(JSON.stringify({ email, exp }), 'utf8').toString(
    'base64url',
  );
  const sig = createHmac('sha256', getSigningSecret())
    .update(payload)
    .digest('base64url');
  return `${payload}.${sig}`;
}

export function verifySessionToken(
  token: string | undefined,
  nowMs: number = Date.now(),
): { email: string; exp: number } | null {
  if (!token || !token.includes('.')) return null;
  const [payload, sig] = token.split('.');
  if (!payload || !sig) return null;

  const expectedSig = createHmac('sha256', getSigningSecret())
    .update(payload)
    .digest('base64url');
  if (!safeEqual(sig, expectedSig)) return null;

  try {
    const parsed = JSON.parse(
      Buffer.from(payload, 'base64url').toString('utf8'),
    ) as { email?: string; exp?: number };
    if (
      typeof parsed.email !== 'string' ||
      typeof parsed.exp !== 'number' ||
      parsed.exp < Math.floor(nowMs / 1000)
    ) {
      return null;
    }
    if (!safeEqual(parsed.email.toLowerCase(), getAdminEmail())) {
      return null;
    }
    return { email: parsed.email, exp: parsed.exp };
  } catch {
    return null;
  }
}

export function verifyAdminCredentials(
  emailInput: string,
  passwordInput: string,
): { ok: boolean; error?: string } {
  const normalized = emailInput.trim().toLowerCase();
  if (!safeEqual(normalized, getAdminEmail())) {
    return {
      ok: false,
      error: `Only the authorized owner email (${getAdminEmail()}) can sign in.`,
    };
  }

  if (isPasswordEnforced()) {
    const expected = process.env.ADMIN_PASSWORD!.trim();
    if (!safeEqual(passwordInput, expected)) {
      return { ok: false, error: 'Invalid admin password.' };
    }
  }
  return { ok: true };
}

export async function getActiveSession(): Promise<{
  authenticated: boolean;
  email: string;
  passwordEnforced: boolean;
}> {
  const store = await cookies();
  const raw = store.get(SESSION_COOKIE_NAME)?.value;
  const verified = verifySessionToken(raw);
  return {
    authenticated: verified !== null,
    email: verified?.email ?? getAdminEmail(),
    passwordEnforced: isPasswordEnforced(),
  };
}

export async function setSessionCookie(email: string): Promise<void> {
  const store = await cookies();
  const token = signSessionToken(email);
  store.set(SESSION_COOKIE_NAME, token, {
    httpOnly: true,
    sameSite: 'lax',
    secure: process.env.NODE_ENV === 'production',
    path: '/',
    maxAge: SESSION_TTL_SECONDS,
  });
}

export async function clearSessionCookie(): Promise<void> {
  const store = await cookies();
  store.set(SESSION_COOKIE_NAME, '', {
    httpOnly: true,
    sameSite: 'lax',
    secure: process.env.NODE_ENV === 'production',
    path: '/',
    maxAge: 0,
  });
}
