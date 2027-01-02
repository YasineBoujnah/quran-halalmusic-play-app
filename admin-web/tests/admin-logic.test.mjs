import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash, createHmac } from 'node:crypto';

// Lightweight logic verification for HMAC session signing and MRR math
function signToken(email, secret, expSec) {
  const payload = Buffer.from(JSON.stringify({ email, exp: expSec }), 'utf8').toString('base64url');
  const sig = createHmac('sha256', secret).update(payload).digest('base64url');
  return `${payload}.${sig}`;
}

function verifyToken(token, secret, expectedEmail, nowSec) {
  const [payload, sig] = token.split('.');
  if (!payload || !sig) return false;
  const expectedSig = createHmac('sha256', secret).update(payload).digest('base64url');
  if (sig !== expectedSig) return false;
  const parsed = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
  return parsed.email === expectedEmail && parsed.exp >= nowSec;
}

function computeMrr(subs) {
  return Number(
    subs
      .filter((s) => s.status === 'SUBSCRIPTION_STATE_ACTIVE' || s.status === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD')
      .reduce((acc, s) => acc + (s.productId === 'noorify_plus_yearly' ? 24.99 / 12 : 2.99), 0)
      .toFixed(2),
  );
}

test('admin session token verifies valid owner and rejects tampered/expired tokens', () => {
  const secret = 'test-secret-key-32-chars-minimum!';
  const now = 1_800_000_000;
  const valid = signToken('yassineboujnah567@gmail.com', secret, now + 3600);

  assert.equal(verifyToken(valid, secret, 'yassineboujnah567@gmail.com', now), true);
  assert.equal(verifyToken(valid, secret, 'other@example.com', now), false);
  assert.equal(verifyToken(valid, secret, 'yassineboujnah567@gmail.com', now + 7200), false);
  assert.equal(verifyToken(`${valid}tamper`, secret, 'yassineboujnah567@gmail.com', now), false);
});

test('MRR calculation includes active & grace subscriptions and excludes canceled', () => {
  const mrr = computeMrr([
    { productId: 'noorify_plus_yearly', status: 'SUBSCRIPTION_STATE_ACTIVE' },
    { productId: 'noorify_plus_monthly', status: 'SUBSCRIPTION_STATE_ACTIVE' },
    { productId: 'noorify_plus_monthly', status: 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD' },
    { productId: 'noorify_plus_yearly', status: 'SUBSCRIPTION_STATE_CANCELED' },
  ]);
  assert.equal(mrr, 8.06);
});

test('canonical admin grant doc ID is deterministic and case-insensitive per email', () => {
  const canonicalId = (email) =>
    `admin_grant_${createHash('sha256')
      .update(`admin-grant:${email.trim().toLowerCase()}`)
      .digest('hex')
      .slice(0, 32)}`;

  const a = canonicalId('YassineBoujnah567@gmail.com');
  const b = canonicalId('  yassineboujnah567@gmail.com ');
  const c = canonicalId('other@gmail.com');
  assert.equal(a, b);
  assert.notEqual(a, c);
  assert.match(a, /^admin_grant_[a-f0-9]{32}$/);
});

test('Khatmah sync merge unions completed Surahs & active days without losing progress', () => {
  const mergeSurahs = (a, b) =>
    Array.from(new Set([...a, ...b]))
      .filter((n) => Number.isInteger(n) && n >= 1 && n <= 114)
      .sort((x, y) => x - y);
  const mergeDates = (a, b) => Array.from(new Set([...a, ...b])).sort();

  const mergedSurahs = mergeSurahs([1, 2, 36, 999], [2, 18, 67, 0]);
  assert.deepEqual(mergedSurahs, [1, 2, 18, 36, 67]);

  const mergedDates = mergeDates(
    ['2027-01-01', '2027-01-02'],
    ['2026-12-31', '2027-01-02'],
  );
  assert.deepEqual(mergedDates, ['2026-12-31', '2027-01-01', '2027-01-02']);
});

test('important notifications merge deduplicates by id and preserves read state', () => {
  const mergeNotifs = (existing, incoming) => {
    const map = new Map();
    for (const item of existing) map.set(item.id, item);
    for (const item of incoming) {
      const prev = map.get(item.id);
      map.set(item.id, prev ? { ...item, isRead: Boolean(prev.isRead || item.isRead) } : item);
    }
    return Array.from(map.values()).sort(
      (a, b) => Date.parse(b.createdAt) - Date.parse(a.createdAt),
    );
  };

  const merged = mergeNotifs(
    [{ id: 'n1', title: 'Medal', isRead: true, createdAt: '2027-01-01T10:00:00Z' }],
    [
      { id: 'n1', title: 'Medal', isRead: false, createdAt: '2027-01-01T10:00:00Z' },
      { id: 'n2', title: 'Update', isRead: false, createdAt: '2027-01-02T10:00:00Z' },
    ],
  );
  assert.equal(merged.length, 2);
  assert.equal(merged[0].id, 'n2');
  assert.equal(merged[1].id, 'n1');
  assert.equal(merged[1].isRead, true);
});


