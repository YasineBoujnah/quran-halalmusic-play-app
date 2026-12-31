import { createHash } from 'node:crypto';
import { cert, getApps, initializeApp, type App } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

import { getAdminEmail, isPasswordEnforced } from './auth';
import {
  REAL_HALAL_TRACKS,
  REAL_MONETIZATION,
  REAL_PLAYLISTS,
  REAL_RECITERS,
} from './real-catalog';
import type {
  AdminOverviewPayload,
  AdminSubscriptionRecord,
  AdminUserRecord,
  DataMode,
  LiveHealthCheck,
  SubscriptionPlan,
  SubscriptionStatus,
} from './types';

function getFirebaseAdminApp(): App | null {
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON?.trim();
  if (!raw) return null;
  if (getApps().length > 0) return getApps()[0]!;
  try {
    const parsed = JSON.parse(raw) as Record<string, string>;
    return initializeApp({ credential: cert(parsed) });
  } catch (err) {
    console.error('Failed to parse FIREBASE_SERVICE_ACCOUNT_JSON:', err);
    return null;
  }
}

export function isFirebaseConfigured(): boolean {
  return Boolean(process.env.FIREBASE_SERVICE_ACCOUNT_JSON?.trim());
}

export function computeMrrUsd(
  subscriptions: AdminSubscriptionRecord[],
  monthlyPrice = REAL_MONETIZATION.monthlyPriceUsd,
  yearlyPrice = REAL_MONETIZATION.yearlyPriceUsd,
): number {
  let total = 0;
  for (const sub of subscriptions) {
    if (
      sub.status === 'SUBSCRIPTION_STATE_ACTIVE' ||
      sub.status === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'
    ) {
      total +=
        sub.productId === 'noorify_plus_yearly'
          ? yearlyPrice / 12
          : monthlyPrice;
    }
  }
  return Number(total.toFixed(2));
}

async function probeEndpoint(
  name: string,
  url: string,
  useRange = false,
): Promise<LiveHealthCheck> {
  const start = Date.now();
  try {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 5000);
    const res = await fetch(url, {
      method: useRange ? 'GET' : 'HEAD',
      headers: useRange ? { Range: 'bytes=0-0' } : undefined,
      signal: controller.signal,
      cache: 'no-store',
    });
    clearTimeout(timer);
    return {
      name,
      url,
      ok: res.status >= 200 && res.status < 400,
      status: res.status,
      latencyMs: Date.now() - start,
    };
  } catch {
    return {
      name,
      url,
      ok: false,
      status: 0,
      latencyMs: Date.now() - start,
    };
  }
}

async function runLiveHealthChecks(): Promise<LiveHealthCheck[]> {
  return Promise.all([
    probeEndpoint('GitHub Pages Privacy Policy', REAL_MONETIZATION.privacyPolicyUrl),
    probeEndpoint('GitHub Pages Delete Account', REAL_MONETIZATION.deleteAccountUrl),
    probeEndpoint('Vercel Legal Portal', REAL_MONETIZATION.vercelLegalUrl),
    probeEndpoint(
      'Yasser Al-Dosari CDN (Al-Faatiha)',
      'https://cdn.mp3quran.net/audio/yasser-dosari/r1/001.mp3',
      true,
    ),
    probeEndpoint(
      'Halal CDN (Darbuna Darbun Tawil)',
      'https://archive.org/download/darbona/mp3.ogg',
      true,
    ),
  ]);
}

function buildRealDistributions() {
  const countryMap = new Map<string, number>();
  for (const r of REAL_RECITERS) {
    const rootCountry = r.country.split(' (')[0]!;
    countryMap.set(rootCountry, (countryMap.get(rootCountry) ?? 0) + 1);
  }
  const recitersByCountry = Array.from(countryMap.entries())
    .map(([country, count]) => ({ country, count }))
    .sort((a, b) => b.count - a.count);

  const artistMap = new Map<string, number>();
  for (const t of REAL_HALAL_TRACKS) {
    artistMap.set(t.artist, (artistMap.get(t.artist) ?? 0) + 1);
  }
  const halalByArtist = Array.from(artistMap.entries())
    .map(([artist, tracks]) => ({ artist, tracks }))
    .sort((a, b) => b.tracks - a.tracks);

  return { recitersByCountry, halalByArtist };
}

export async function getAdminOverview(): Promise<AdminOverviewPayload> {
  const firebaseApp = getFirebaseAdminApp();
  let mode: DataMode = 'no-firebase';
  let firebaseError: string | undefined;
  let accounts: AdminUserRecord[] = [];
  let subscriptions: AdminSubscriptionRecord[] = [];

  const [healthChecks] = await Promise.all([runLiveHealthChecks()]);

  if (firebaseApp) {
    try {
      const auth = getAuth(firebaseApp);
      const db = getFirestore(firebaseApp);
      const [userList, tokensSnap] = await Promise.all([
        auth.listUsers(200),
        db.collection('verifiedPlayPurchaseTokens').limit(250).get(),
      ]);

      const subByUid = new Map<string, AdminSubscriptionRecord>();
      const liveSubs: AdminSubscriptionRecord[] = [];
      for (const doc of tokensSnap.docs) {
        const d = doc.data();
        const uid = String(d.uid ?? '');
        const productId: SubscriptionPlan =
          d.productId === 'noorify_plus_yearly'
            ? 'noorify_plus_yearly'
            : 'noorify_plus_monthly';
        const status =
          (d.status as SubscriptionStatus) || 'SUBSCRIPTION_STATE_ACTIVE';
        const validated =
          d.lastValidatedAt
            ?.toDate?.()
            ?.toISOString?.()
            ?.slice(0, 16)
            ?.replace('T', ' ') ??
          new Date().toISOString().slice(0, 16).replace('T', ' ');
        const record: AdminSubscriptionRecord = {
          id: doc.id,
          uid,
          email: String(d.email ?? uid),
          displayName: String(d.displayName ?? 'Subscriber'),
          productId,
          priceUsd:
            productId === 'noorify_plus_yearly'
              ? REAL_MONETIZATION.yearlyPriceUsd
              : REAL_MONETIZATION.monthlyPriceUsd,
          status,
          tokenHash: doc.id,
          store: d.source === 'admin_grant' ? 'Admin Grant' : 'Google Play',
          startedAt: validated.slice(0, 10),
          renewsAt: d.renewsAt ? String(d.renewsAt) : 'Google Play Managed',
          lastValidatedAt: validated,
        };
        liveSubs.push(record);
        if (uid) subByUid.set(uid, record);
      }

      const liveUsers: AdminUserRecord[] = userList.users.map((u) => {
        const sub = subByUid.get(u.uid);
        if (sub) {
          sub.email = u.email ?? sub.email;
          sub.displayName = u.displayName ?? sub.displayName;
        }
        const isGoogle = u.providerData.some(
          (p) => p.providerId === 'google.com',
        );
        return {
          uid: u.uid,
          displayName: u.displayName || u.email?.split('@')[0] || 'Listener',
          email: u.email || 'anonymous',
          provider: isGoogle ? 'google' : 'email',
          status: u.disabled ? 'suspended' : 'active',
          plan:
            sub && sub.status === 'SUBSCRIPTION_STATE_ACTIVE'
              ? sub.productId
              : 'free',
          joinedAt: u.metadata.creationTime
            ? new Date(u.metadata.creationTime).toISOString().slice(0, 10)
            : 'Unknown',
          lastActiveAt: u.metadata.lastSignInTime
            ? new Date(u.metadata.lastSignInTime).toISOString().slice(0, 10)
            : 'Never',
        };
      });

      mode = 'live-firebase';
      accounts = liveUsers;
      subscriptions = liveSubs;
    } catch (err) {
      firebaseError =
        err instanceof Error ? err.message : 'Firebase Admin connection error';
    }
  }

  const activeSubs = subscriptions.filter(
    (s) =>
      s.status === 'SUBSCRIPTION_STATE_ACTIVE' ||
      s.status === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
  );
  const monthlySubs = activeSubs.filter(
    (s) => s.productId === 'noorify_plus_monthly',
  ).length;
  const yearlySubs = activeSubs.filter(
    (s) => s.productId === 'noorify_plus_yearly',
  ).length;
  const totalSurahStreams = REAL_RECITERS.reduce(
    (acc, r) => acc + r.surahTotal,
    0,
  );
  const totalHalalMinutes = Math.round(
    REAL_HALAL_TRACKS.reduce((acc, t) => acc + t.durationSeconds, 0) / 60,
  );
  const { recitersByCountry, halalByArtist } = buildRealDistributions();

  return {
    mode,
    ownerEmail: getAdminEmail(),
    passwordProtected: isPasswordEnforced(),
    firebaseConfigured: isFirebaseConfigured(),
    firebaseError,
    checkedAt: new Date().toISOString(),
    kpis: {
      registeredUsers: accounts.length,
      activeSubscribers: activeSubs.length,
      monthlySubscribers: monthlySubs,
      yearlySubscribers: yearlySubs,
      mrrUsd: computeMrrUsd(subscriptions),
      quranRecitersCount: REAL_RECITERS.length,
      quranSurahStreamsCount: totalSurahStreams,
      halalTracksCount: REAL_HALAL_TRACKS.length,
      totalPlaylistsCount: REAL_PLAYLISTS.length,
      totalHalalMinutes,
      healthyEndpoints: healthChecks.filter((h) => h.ok).length,
      totalEndpoints: healthChecks.length,
    },
    reciters: REAL_RECITERS,
    playlists: REAL_PLAYLISTS,
    halalTracks: REAL_HALAL_TRACKS,
    healthChecks,
    recitersByCountry,
    halalByArtist,
    accounts,
    subscriptions,
    monetization: REAL_MONETIZATION,
  };
}

export async function grantSubscription(params: {
  email: string;
  productId: SubscriptionPlan;
}): Promise<AdminSubscriptionRecord> {
  const firebaseApp = getFirebaseAdminApp();
  if (!firebaseApp) {
    throw new Error(
      'Firebase Admin is not configured yet. Add FIREBASE_SERVICE_ACCOUNT_JSON in Vercel Environment Variables to grant real subscriptions.',
    );
  }

  const email = params.email.trim().toLowerCase();
  const tokenHash = createHash('sha256')
    .update(`admin-grant:${email}:${params.productId}:${Date.now()}`)
    .digest('hex');

  const now = new Date();
  const renews = new Date(
    now.getTime() +
      (params.productId === 'noorify_plus_yearly' ? 365 : 30) * 86_400_000,
  );

  const auth = getAuth(firebaseApp);
  const db = getFirestore(firebaseApp);
  let uid = `manual_${email}`;
  let displayName = email.split('@')[0] || 'Subscriber';
  try {
    const u = await auth.getUserByEmail(email);
    uid = u.uid;
    displayName = u.displayName || displayName;
  } catch {
    // Allow pre-granting by email before first Firebase sign-in
  }

  await db.collection('verifiedPlayPurchaseTokens').doc(tokenHash).set({
    uid,
    email,
    displayName,
    productId: params.productId,
    status: 'SUBSCRIPTION_STATE_ACTIVE',
    source: 'admin_grant',
    renewsAt: renews.toISOString().slice(0, 10),
    lastValidatedAt: FieldValue.serverTimestamp(),
  });

  return {
    id: tokenHash,
    uid,
    email,
    displayName,
    productId: params.productId,
    priceUsd:
      params.productId === 'noorify_plus_yearly'
        ? REAL_MONETIZATION.yearlyPriceUsd
        : REAL_MONETIZATION.monthlyPriceUsd,
    status: 'SUBSCRIPTION_STATE_ACTIVE',
    tokenHash,
    store: 'Admin Grant',
    startedAt: now.toISOString().slice(0, 10),
    renewsAt: renews.toISOString().slice(0, 10),
    lastValidatedAt: now.toISOString().slice(0, 16).replace('T', ' '),
  };
}

export async function updateSubscriptionStatus(
  tokenHash: string,
  status: SubscriptionStatus,
): Promise<boolean> {
  const firebaseApp = getFirebaseAdminApp();
  if (!firebaseApp) {
    throw new Error(
      'Firebase Admin is not configured yet. Add FIREBASE_SERVICE_ACCOUNT_JSON in Vercel first.',
    );
  }
  const db = getFirestore(firebaseApp);
  await db
    .collection('verifiedPlayPurchaseTokens')
    .doc(tokenHash)
    .set(
      { status, lastValidatedAt: FieldValue.serverTimestamp() },
      { merge: true },
    );
  return true;
}

export async function updateAccountAction(params: {
  uid: string;
  action: 'suspend' | 'activate' | 'delete';
}): Promise<boolean> {
  const firebaseApp = getFirebaseAdminApp();
  if (!firebaseApp) {
    throw new Error(
      'Firebase Admin is not configured yet. Add FIREBASE_SERVICE_ACCOUNT_JSON in Vercel first.',
    );
  }
  const auth = getAuth(firebaseApp);
  const db = getFirestore(firebaseApp);
  if (params.action === 'delete') {
    await auth.deleteUser(params.uid);
    const snap = await db
      .collection('verifiedPlayPurchaseTokens')
      .where('uid', '==', params.uid)
      .get();
    await Promise.all(snap.docs.map((d) => d.ref.delete()));
    return true;
  }
  await auth.updateUser(params.uid, {
    disabled: params.action === 'suspend',
  });
  return true;
}
