import { createHash } from 'node:crypto';
import { cert, getApps, initializeApp, type App } from 'firebase-admin/app';
import { getAuth, type UserRecord } from 'firebase-admin/auth';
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
  AppSyncEntitlement,
  AppSyncResponse,
  DataMode,
  ImportantNotificationPayload,
  KhatmahProgressPayload,
  LiveHealthCheck,
  SubscriptionPlan,
  SubscriptionStatus,
} from './types';

export class ConflictError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'ConflictError';
  }
}

export function isActiveSubscriptionStatus(status: string | undefined): boolean {
  return (
    status === 'SUBSCRIPTION_STATE_ACTIVE' ||
    status === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'
  );
}

export function canonicalAdminGrantDocId(email: string): string {
  const normalized = email.trim().toLowerCase();
  const hash = createHash('sha256').update(`admin-grant:${normalized}`).digest('hex');
  return `admin_grant_${hash.slice(0, 32)}`;
}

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
    if (isActiveSubscriptionStatus(sub.status)) {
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

function formatFirestoreDate(val: unknown, fallback: string): string {
  if (val && typeof val === 'object' && 'toDate' in val && typeof (val as { toDate: () => Date }).toDate === 'function') {
    return (val as { toDate: () => Date }).toDate().toISOString().slice(0, 16).replace('T', ' ');
  }
  if (typeof val === 'string' && val.length >= 10) {
    return val.slice(0, 16).replace('T', ' ');
  }
  return fallback;
}

function pickPreferredSub(
  current: AdminSubscriptionRecord | undefined,
  candidate: AdminSubscriptionRecord,
): AdminSubscriptionRecord {
  if (!current) return candidate;
  const curActive = isActiveSubscriptionStatus(current.status);
  const candActive = isActiveSubscriptionStatus(candidate.status);
  if (candActive && !curActive) return candidate;
  if (curActive && !candActive) return current;
  return candidate.lastValidatedAt > current.lastValidatedAt ? candidate : current;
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
      const [userList, tokensSnap, profilesSnap] = await Promise.all([
        auth.listUsers(1000),
        db.collection('verifiedPlayPurchaseTokens').limit(500).get(),
        db.collection('sakinahUsers').limit(1000).get(),
      ]);

      const nowStr = new Date().toISOString().slice(0, 16).replace('T', ' ');
      const subByUid = new Map<string, AdminSubscriptionRecord>();
      const subByEmail = new Map<string, AdminSubscriptionRecord>();
      const liveSubs: AdminSubscriptionRecord[] = [];

      for (const doc of tokensSnap.docs) {
        const d = doc.data();
        const uid = String(d.uid ?? '');
        const email = String(d.email ?? '').trim().toLowerCase();
        const productId: SubscriptionPlan =
          d.productId === 'noorify_plus_yearly'
            ? 'noorify_plus_yearly'
            : 'noorify_plus_monthly';
        const status =
          (d.status as SubscriptionStatus) || 'SUBSCRIPTION_STATE_ACTIVE';
        const validated = formatFirestoreDate(d.lastValidatedAt, nowStr);
        const record: AdminSubscriptionRecord = {
          id: doc.id,
          uid,
          email: email || uid,
          displayName: String(d.displayName ?? (email ? email.split('@')[0] : 'Subscriber')),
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
        if (uid) subByUid.set(uid, pickPreferredSub(subByUid.get(uid), record));
        if (email) subByEmail.set(email, pickPreferredSub(subByEmail.get(email), record));
      }

      const profileByUid = new Map<string, Record<string, unknown>>();
      const profileByEmail = new Map<string, Record<string, unknown>>();
      for (const doc of profilesSnap.docs) {
        const data = doc.data();
        const pUid = String(data.uid ?? doc.id);
        const pEmail = String(data.email ?? '').trim().toLowerCase();
        profileByUid.set(pUid, { ...data, uid: pUid, email: pEmail });
        if (pEmail) profileByEmail.set(pEmail, { ...data, uid: pUid, email: pEmail });
      }

      const seenEmails = new Set<string>();
      const seenUids = new Set<string>();

      const liveUsers: AdminUserRecord[] = userList.users.map((u) => {
        const emailLower = (u.email ?? '').trim().toLowerCase();
        if (emailLower) seenEmails.add(emailLower);
        seenUids.add(u.uid);

        const profile = profileByUid.get(u.uid) ?? (emailLower ? profileByEmail.get(emailLower) : undefined);
        const sub = subByUid.get(u.uid) ?? (emailLower ? subByEmail.get(emailLower) : undefined);
        if (sub) {
          if (u.email) sub.email = u.email.toLowerCase();
          if (u.displayName) sub.displayName = u.displayName;
        }

        const isGoogle =
          u.providerData.some((p) => p.providerId === 'google.com') ||
          profile?.provider === 'google';

        const joinedAt = u.metadata.creationTime
          ? new Date(u.metadata.creationTime).toISOString().slice(0, 10)
          : formatFirestoreDate(profile?.createdAt, nowStr).slice(0, 10);

        const lastActiveAt = profile?.lastActiveAt
          ? formatFirestoreDate(profile.lastActiveAt, nowStr).slice(0, 10)
          : u.metadata.lastSignInTime
            ? new Date(u.metadata.lastSignInTime).toISOString().slice(0, 10)
            : joinedAt;

        return {
          uid: u.uid,
          displayName:
            u.displayName ||
            (typeof profile?.displayName === 'string' ? profile.displayName : '') ||
            emailLower.split('@')[0] ||
            'Listener',
          email: emailLower || 'anonymous',
          photoUrl:
            u.photoURL ||
            (typeof profile?.photoUrl === 'string' ? profile.photoUrl : undefined),
          provider: isGoogle ? 'google' : 'email',
          status: u.disabled ? 'suspended' : 'active',
          plan: sub && isActiveSubscriptionStatus(sub.status) ? sub.productId : 'free',
          joinedAt,
          lastActiveAt,
        };
      });

      // Include any Firestore sakinahUsers profiles not yet present in Firebase Auth
      for (const [pUid, profile] of profileByUid.entries()) {
        const emailLower = String(profile.email ?? '').trim().toLowerCase();
        if (seenUids.has(pUid) || (emailLower && seenEmails.has(emailLower))) {
          continue;
        }
        const sub = subByUid.get(pUid) ?? (emailLower ? subByEmail.get(emailLower) : undefined);
        liveUsers.push({
          uid: pUid,
          displayName:
            (typeof profile.displayName === 'string' && profile.displayName) ||
            emailLower.split('@')[0] ||
            'Listener',
          email: emailLower || 'anonymous',
          photoUrl: typeof profile.photoUrl === 'string' ? profile.photoUrl : undefined,
          provider: profile.provider === 'google' ? 'google' : 'email',
          status: profile.status === 'suspended' ? 'suspended' : 'active',
          plan: sub && isActiveSubscriptionStatus(sub.status) ? sub.productId : 'free',
          joinedAt: formatFirestoreDate(profile.createdAt, nowStr).slice(0, 10),
          lastActiveAt: formatFirestoreDate(profile.lastActiveAt, nowStr).slice(0, 10),
        });
      }

      liveUsers.sort((a, b) => b.joinedAt.localeCompare(a.joinedAt));
      liveSubs.sort((a, b) => {
        const aAct = isActiveSubscriptionStatus(a.status) ? 1 : 0;
        const bAct = isActiveSubscriptionStatus(b.status) ? 1 : 0;
        if (aAct !== bAct) return bAct - aAct;
        return b.lastValidatedAt.localeCompare(a.lastValidatedAt);
      });

      mode = 'live-firebase';
      accounts = liveUsers;
      subscriptions = liveSubs;
    } catch (err) {
      firebaseError =
        err instanceof Error ? err.message : 'Firebase Admin connection error';
    }
  }

  const activeSubs = subscriptions.filter((s) => isActiveSubscriptionStatus(s.status));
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

  // Enforce strictly ONE subscription record per account (deduplicate existing docs).
  const byEmailSnap = await db
    .collection('verifiedPlayPurchaseTokens')
    .where('email', '==', email)
    .get();
  const existingDocs = new Map(byEmailSnap.docs.map((d) => [d.id, d]));

  if (!uid.startsWith('manual_')) {
    const byUidSnap = await db
      .collection('verifiedPlayPurchaseTokens')
      .where('uid', '==', uid)
      .get();
    for (const d of byUidSnap.docs) {
      existingDocs.set(d.id, d);
    }
  }

  for (const doc of existingDocs.values()) {
    const data = doc.data();
    const existingStatus = String(data.status ?? 'SUBSCRIPTION_STATE_ACTIVE');
    const existingPlan =
      data.productId === 'noorify_plus_yearly'
        ? 'noorify_plus_yearly'
        : 'noorify_plus_monthly';
    if (isActiveSubscriptionStatus(existingStatus) && existingPlan === params.productId) {
      const planLabel = params.productId === 'noorify_plus_yearly' ? 'Annual' : 'Monthly';
      throw new ConflictError(
        `${email} already has an active ${planLabel} subscription. Revoke it or choose the other plan to switch.`,
      );
    }
  }

  const canonicalId = canonicalAdminGrantDocId(email);
  const now = new Date();
  const renews = new Date(
    now.getTime() +
      (params.productId === 'noorify_plus_yearly' ? 365 : 30) * 86_400_000,
  );

  // Write single canonical doc and clean up any older/duplicate docs for this account.
  const batch = db.batch();
  batch.set(db.collection('verifiedPlayPurchaseTokens').doc(canonicalId), {
    uid,
    email,
    displayName,
    productId: params.productId,
    status: 'SUBSCRIPTION_STATE_ACTIVE',
    source: 'admin_grant',
    renewsAt: renews.toISOString().slice(0, 10),
    lastValidatedAt: FieldValue.serverTimestamp(),
  });
  for (const doc of existingDocs.values()) {
    if (doc.id !== canonicalId) {
      batch.delete(doc.ref);
    }
  }
  await batch.commit();

  return {
    id: canonicalId,
    uid,
    email,
    displayName,
    productId: params.productId,
    priceUsd:
      params.productId === 'noorify_plus_yearly'
        ? REAL_MONETIZATION.yearlyPriceUsd
        : REAL_MONETIZATION.monthlyPriceUsd,
    status: 'SUBSCRIPTION_STATE_ACTIVE',
    tokenHash: canonicalId,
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

export async function deleteSubscription(tokenHash: string): Promise<boolean> {
  const firebaseApp = getFirebaseAdminApp();
  if (!firebaseApp) {
    throw new Error(
      'Firebase Admin is not configured yet. Add FIREBASE_SERVICE_ACCOUNT_JSON in Vercel first.',
    );
  }
  const db = getFirestore(firebaseApp);
  await db.collection('verifiedPlayPurchaseTokens').doc(tokenHash).delete();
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

  let emailLower = '';
  try {
    const user = await auth.getUser(params.uid);
    emailLower = (user.email ?? '').trim().toLowerCase();
  } catch {
    const profileDoc = await db.collection('sakinahUsers').doc(params.uid).get();
    if (profileDoc.exists) {
      emailLower = String(profileDoc.data()?.email ?? '').trim().toLowerCase();
    }
  }

  if (params.action === 'delete') {
    try {
      await auth.deleteUser(params.uid);
    } catch {
      // User may only exist in sakinahUsers
    }
    await db.collection('sakinahUsers').doc(params.uid).delete();

    const toDelete = new Map<string, FirebaseFirestore.DocumentReference>();
    const byUid = await db
      .collection('verifiedPlayPurchaseTokens')
      .where('uid', '==', params.uid)
      .get();
    for (const d of byUid.docs) toDelete.set(d.id, d.ref);
    if (emailLower) {
      const byEmail = await db
        .collection('verifiedPlayPurchaseTokens')
        .where('email', '==', emailLower)
        .get();
      for (const d of byEmail.docs) toDelete.set(d.id, d.ref);
    }
    await Promise.all(Array.from(toDelete.values()).map((ref) => ref.delete()));
    return true;
  }

  const disabled = params.action === 'suspend';
  try {
    await auth.updateUser(params.uid, { disabled });
  } catch {
    // Allow updating sakinahUsers even if user wasn't in Firebase Auth
  }
  await db
    .collection('sakinahUsers')
    .doc(params.uid)
    .set(
      {
        status: disabled ? 'suspended' : 'active',
        lastActiveAt: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );
  return true;
}

const ALLOWED_GOOGLE_AUDIENCES = new Set([
  REAL_MONETIZATION.webOAuthClientId,
  REAL_MONETIZATION.androidOAuthClientId,
]);

interface GoogleTokenInfo {
  aud?: string;
  email?: string;
  email_verified?: string | boolean;
  name?: string;
  picture?: string;
  sub?: string;
}

async function verifyGoogleIdToken(idToken: string): Promise<{
  email: string;
  displayName: string;
  photoUrl?: string;
} | null> {
  try {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 6000);
    const res = await fetch(
      `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(idToken)}`,
      { signal: controller.signal, cache: 'no-store' },
    );
    clearTimeout(timer);
    if (!res.ok) return null;

    const info = (await res.json()) as GoogleTokenInfo;
    const email = info.email?.trim().toLowerCase() ?? '';
    const verified =
      info.email_verified === true || info.email_verified === 'true';
    const audOk = Boolean(info.aud && ALLOWED_GOOGLE_AUDIENCES.has(info.aud));

    if (!email || !verified || !audOk) return null;
    return {
      email,
      displayName: info.name?.trim() || email.split('@')[0] || 'Listener',
      photoUrl: info.picture?.trim() || undefined,
    };
  } catch {
    return null;
  }
}

async function lookupActiveEntitlement(
  db: FirebaseFirestore.Firestore,
  email: string,
  uid?: string,
): Promise<AppSyncEntitlement> {
  const docs = new Map<string, FirebaseFirestore.DocumentData>();
  const byEmail = await db
    .collection('verifiedPlayPurchaseTokens')
    .where('email', '==', email)
    .get();
  for (const d of byEmail.docs) docs.set(d.id, d.data());

  if (uid && !uid.startsWith('manual_')) {
    const byUid = await db
      .collection('verifiedPlayPurchaseTokens')
      .where('uid', '==', uid)
      .get();
    for (const d of byUid.docs) docs.set(d.id, d.data());
  }

  for (const data of docs.values()) {
    const status = (data.status as SubscriptionStatus) || 'SUBSCRIPTION_STATE_ACTIVE';
    if (isActiveSubscriptionStatus(status)) {
      const productId: SubscriptionPlan =
        data.productId === 'noorify_plus_yearly'
          ? 'noorify_plus_yearly'
          : 'noorify_plus_monthly';
      return {
        active: true,
        productId,
        status,
        store: data.source === 'admin_grant' ? 'Admin Grant' : 'Google Play',
        renewsAt: data.renewsAt ? String(data.renewsAt) : undefined,
      };
    }
  }

  return { active: false };
}

/**
 * Syncs a real Sakinah mobile user into Firebase Auth + Firestore (`sakinahUsers`)
 * when a Google ID token is verified, and returns their real subscription status.
 */
function sanitizeKhatmahPayload(
  raw: Partial<KhatmahProgressPayload> | undefined | null,
): KhatmahProgressPayload | undefined {
  if (!raw || typeof raw !== 'object') return undefined;
  const surahs = Array.isArray(raw.completedSurahs)
    ? Array.from(
        new Set(
          raw.completedSurahs
            .map((n) => Number(n))
            .filter((n) => Number.isInteger(n) && n >= 1 && n <= 114),
        ),
      ).sort((a, b) => a - b)
    : [];
  const dates = Array.isArray(raw.activeDateKeys)
    ? Array.from(
        new Set(
          raw.activeDateKeys
            .map((d) => String(d).trim())
            .filter((d) => /^\d{4}-\d{2}-\d{2}$/.test(d)),
        ),
      )
        .sort()
        .slice(-400)
    : [];

  const unlockedMedals = Array.isArray(raw.unlockedMedals)
    ? Array.from(
        new Set(
          raw.unlockedMedals
            .map((m) => String(m).trim())
            .filter((m) => m.length > 0 && m.length <= 40),
        ),
      )
        .sort()
        .slice(0, 50)
    : [];

  const dailyBreakdown: Record<string, { listen: number; read: number }> = {};
  if (raw.dailyBreakdown && typeof raw.dailyBreakdown === 'object') {
    const entries = Object.entries(raw.dailyBreakdown).slice(-30);
    for (const [k, v] of entries) {
      if (/^\d{4}-\d{2}-\d{2}$/.test(k) && v && typeof v === 'object') {
        const listen = Math.max(0, Math.floor(Number((v as { listen?: number }).listen) || 0));
        const read = Math.max(0, Math.floor(Number((v as { read?: number }).read) || 0));
        dailyBreakdown[k] = { listen, read };
      }
    }
  }

  return {
    goalType: raw.goalType === 'hizb' ? 'hizb' : 'minutes',
    dailyMinutesGoal: Math.min(180, Math.max(5, Number(raw.dailyMinutesGoal) || 10)),
    dailyHizbGoal: Math.min(10, Math.max(1, Number(raw.dailyHizbGoal) || 1)),
    todayDateKey:
      typeof raw.todayDateKey === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(raw.todayDateKey)
        ? raw.todayDateKey
        : '',
    todaySeconds: Math.max(0, Math.floor(Number(raw.todaySeconds) || 0)),
    todayListenSeconds: Math.max(0, Math.floor(Number(raw.todayListenSeconds) || 0)),
    todayReadSeconds: Math.max(0, Math.floor(Number(raw.todayReadSeconds) || 0)),
    totalListenSeconds: Math.max(0, Math.floor(Number(raw.totalListenSeconds) || 0)),
    totalReadSeconds: Math.max(0, Math.floor(Number(raw.totalReadSeconds) || 0)),
    todayVersesRead: Math.max(0, Math.floor(Number(raw.todayVersesRead) || 0)),
    longestStreakDays: Math.max(0, Math.floor(Number(raw.longestStreakDays) || 0)),
    khatmahCount: Math.max(0, Math.floor(Number(raw.khatmahCount) || 0)),
    completedSurahs: surahs,
    activeDateKeys: dates,
    unlockedMedals,
    dailyBreakdown,
    updatedAt:
      typeof raw.updatedAt === 'string' && !Number.isNaN(Date.parse(raw.updatedAt))
        ? raw.updatedAt
        : new Date().toISOString(),
  };
}

export function sanitizeImportantNotifications(
  rawList: Partial<ImportantNotificationPayload>[] | undefined | null,
): ImportantNotificationPayload[] {
  if (!Array.isArray(rawList)) return [];
  const seen = new Set<string>();
  const out: ImportantNotificationPayload[] = [];
  for (const item of rawList) {
    if (!item || typeof item !== 'object') continue;
    const id = typeof item.id === 'string' ? item.id.trim().slice(0, 80) : '';
    const title = typeof item.title === 'string' ? item.title.trim().slice(0, 140) : '';
    const body = typeof item.body === 'string' ? item.body.trim().slice(0, 600) : '';
    if (!id || !title || !body || seen.has(id)) continue;
    seen.add(id);
    out.push({
      id,
      title,
      body,
      category: typeof item.category === 'string' ? item.category.slice(0, 24) : 'general',
      isImportant: true,
      isRead: Boolean(item.isRead),
      source: typeof item.source === 'string' ? item.source.slice(0, 24) : 'local',
      createdAt:
        typeof item.createdAt === 'string' && !Number.isNaN(Date.parse(item.createdAt))
          ? item.createdAt
          : new Date().toISOString(),
    });
    if (out.length >= 50) break;
  }
  return out;
}

export function mergeImportantNotifications(
  existingRaw: Partial<ImportantNotificationPayload>[] | undefined | null,
  incomingRaw: Partial<ImportantNotificationPayload>[] | undefined | null,
): ImportantNotificationPayload[] {
  const map = new Map<string, ImportantNotificationPayload>();
  for (const item of sanitizeImportantNotifications(existingRaw)) {
    map.set(item.id, item);
  }
  for (const item of sanitizeImportantNotifications(incomingRaw)) {
    const prev = map.get(item.id);
    map.set(
      item.id,
      prev ? { ...item, isRead: prev.isRead || item.isRead } : item,
    );
  }
  return Array.from(map.values())
    .sort((a, b) => Date.parse(b.createdAt) - Date.parse(a.createdAt))
    .slice(0, 50);
}

export function mergeKhatmahProgress(
  existingRaw: Partial<KhatmahProgressPayload> | undefined | null,
  incomingRaw: Partial<KhatmahProgressPayload> | undefined | null,
): KhatmahProgressPayload | undefined {
  const existing = sanitizeKhatmahPayload(existingRaw);
  const incoming = sanitizeKhatmahPayload(incomingRaw);
  if (!existing && !incoming) return undefined;
  if (!existing) return incoming;
  if (!incoming) return existing;

  const incomingNewer = Date.parse(incoming.updatedAt) >= Date.parse(existing.updatedAt);
  const preferred = incomingNewer ? incoming : existing;

  const completedSurahs = Array.from(
    new Set([...existing.completedSurahs, ...incoming.completedSurahs]),
  ).sort((a, b) => a - b);
  const activeDateKeys = Array.from(
    new Set([...existing.activeDateKeys, ...incoming.activeDateKeys]),
  )
    .sort()
    .slice(-400);
  const unlockedMedals = Array.from(
    new Set([...(existing.unlockedMedals ?? []), ...(incoming.unlockedMedals ?? [])]),
  ).sort();

  const dailyBreakdown: Record<string, { listen: number; read: number }> = {
    ...(existing.dailyBreakdown ?? {}),
  };
  for (const [day, val] of Object.entries(incoming.dailyBreakdown ?? {})) {
    const prev = dailyBreakdown[day];
    dailyBreakdown[day] = {
      listen: Math.max(prev?.listen ?? 0, val.listen),
      read: Math.max(prev?.read ?? 0, val.read),
    };
  }

  const sameToday =
    existing.todayDateKey && existing.todayDateKey === incoming.todayDateKey;
  const todayDateKey =
    incoming.todayDateKey >= existing.todayDateKey
      ? incoming.todayDateKey
      : existing.todayDateKey;
  const todaySeconds = sameToday
    ? Math.max(existing.todaySeconds, incoming.todaySeconds)
    : incoming.todayDateKey >= existing.todayDateKey
      ? incoming.todaySeconds
      : existing.todaySeconds;
  const todayListenSeconds = sameToday
    ? Math.max(existing.todayListenSeconds ?? 0, incoming.todayListenSeconds ?? 0)
    : incoming.todayDateKey >= existing.todayDateKey
      ? (incoming.todayListenSeconds ?? 0)
      : (existing.todayListenSeconds ?? 0);
  const todayReadSeconds = sameToday
    ? Math.max(existing.todayReadSeconds ?? 0, incoming.todayReadSeconds ?? 0)
    : incoming.todayDateKey >= existing.todayDateKey
      ? (incoming.todayReadSeconds ?? 0)
      : (existing.todayReadSeconds ?? 0);
  const todayVersesRead = sameToday
    ? Math.max(existing.todayVersesRead, incoming.todayVersesRead)
    : incoming.todayDateKey >= existing.todayDateKey
      ? incoming.todayVersesRead
      : existing.todayVersesRead;

  return {
    goalType: preferred.goalType,
    dailyMinutesGoal: preferred.dailyMinutesGoal,
    dailyHizbGoal: preferred.dailyHizbGoal,
    todayDateKey,
    todaySeconds,
    todayListenSeconds,
    todayReadSeconds,
    totalListenSeconds: Math.max(
      existing.totalListenSeconds ?? 0,
      incoming.totalListenSeconds ?? 0,
    ),
    totalReadSeconds: Math.max(
      existing.totalReadSeconds ?? 0,
      incoming.totalReadSeconds ?? 0,
    ),
    todayVersesRead,
    longestStreakDays: Math.max(existing.longestStreakDays, incoming.longestStreakDays),
    khatmahCount: Math.max(existing.khatmahCount, incoming.khatmahCount),
    completedSurahs,
    activeDateKeys,
    unlockedMedals,
    dailyBreakdown,
    updatedAt: incomingNewer ? incoming.updatedAt : existing.updatedAt,
  };
}

export async function syncAppUserAndEntitlement(params: {
  idToken?: string;
  email?: string;
  khatmah?: Partial<KhatmahProgressPayload>;
  importantNotifications?: Partial<ImportantNotificationPayload>[];
}): Promise<AppSyncResponse> {
  const firebaseApp = getFirebaseAdminApp();
  if (!firebaseApp) {
    return { ok: false, synced: false, suspended: false, subscription: { active: false } };
  }

  const auth = getAuth(firebaseApp);
  const db = getFirestore(firebaseApp);

  // Path 1: Verified Google ID token -> full account upsert + live entitlement + Khatmah & notifications merge
  if (params.idToken && params.idToken.trim().length > 20) {
    const verified = await verifyGoogleIdToken(params.idToken.trim());
    if (verified) {
      let userRecord: UserRecord;
      try {
        userRecord = await auth.getUserByEmail(verified.email);
        const updates: { displayName?: string; photoURL?: string } = {};
        if (!userRecord.displayName && verified.displayName) {
          updates.displayName = verified.displayName;
        }
        if (!userRecord.photoURL && verified.photoUrl) {
          updates.photoURL = verified.photoUrl;
        }
        if (Object.keys(updates).length > 0) {
          userRecord = await auth.updateUser(userRecord.uid, updates);
        }
      } catch {
        userRecord = await auth.createUser({
          email: verified.email,
          emailVerified: true,
          displayName: verified.displayName,
          photoURL: verified.photoUrl,
        });
      }

      const profileRef = db.collection('sakinahUsers').doc(userRecord.uid);
      const existingProfile = await profileRef.get();
      const existingData = existingProfile.data() as
        | {
            khatmah?: Partial<KhatmahProgressPayload>;
            importantNotifications?: Partial<ImportantNotificationPayload>[];
          }
        | undefined;
      const mergedKhatmah = mergeKhatmahProgress(
        existingData?.khatmah,
        params.khatmah,
      );
      const mergedNotifications = mergeImportantNotifications(
        existingData?.importantNotifications,
        params.importantNotifications,
      );

      await profileRef.set(
        {
          uid: userRecord.uid,
          email: verified.email,
          displayName: userRecord.displayName || verified.displayName,
          photoUrl: userRecord.photoURL || verified.photoUrl || null,
          provider: 'google',
          status: userRecord.disabled ? 'suspended' : 'active',
          lastActiveAt: FieldValue.serverTimestamp(),
          ...(mergedKhatmah ? { khatmah: mergedKhatmah } : {}),
          ...(mergedNotifications.length > 0
            ? { importantNotifications: mergedNotifications }
            : {}),
          ...(existingProfile.exists ? {} : { createdAt: FieldValue.serverTimestamp() }),
        },
        { merge: true },
      );

      // Link any pre-granted subscriptions from manual_<email> to real Firebase uid
      const preGranted = await db
        .collection('verifiedPlayPurchaseTokens')
        .where('email', '==', verified.email)
        .get();
      const linkBatch = db.batch();
      let linkCount = 0;
      for (const doc of preGranted.docs) {
        const d = doc.data();
        if (d.uid !== userRecord.uid) {
          linkBatch.set(
            doc.ref,
            {
              uid: userRecord.uid,
              displayName: userRecord.displayName || verified.displayName,
            },
            { merge: true },
          );
          linkCount++;
        }
      }
      if (linkCount > 0) {
        await linkBatch.commit();
      }

      if (userRecord.disabled) {
        return {
          ok: true,
          synced: true,
          suspended: true,
          account: {
            uid: userRecord.uid,
            email: verified.email,
            displayName: userRecord.displayName || verified.displayName,
            photoUrl: userRecord.photoURL || verified.photoUrl,
          },
          subscription: { active: false },
        };
      }

      const subscription = await lookupActiveEntitlement(
        db,
        verified.email,
        userRecord.uid,
      );

      return {
        ok: true,
        synced: true,
        suspended: false,
        account: {
          uid: userRecord.uid,
          email: verified.email,
          displayName: userRecord.displayName || verified.displayName,
          photoUrl: userRecord.photoURL || verified.photoUrl,
        },
        subscription,
        ...(mergedKhatmah ? { khatmah: mergedKhatmah } : {}),
        ...(mergedNotifications.length > 0
          ? { importantNotifications: mergedNotifications }
          : {}),
      };
    }
  }

  // Path 2: Read-only entitlement, Khatmah & important notifications check by email
  const fallbackEmail = params.email?.trim().toLowerCase() ?? '';
  if (!fallbackEmail || !fallbackEmail.includes('@')) {
    return { ok: false, synced: false, suspended: false, subscription: { active: false } };
  }

  let uid: string | undefined;
  let suspended = false;
  try {
    const u = await auth.getUserByEmail(fallbackEmail);
    uid = u.uid;
    suspended = u.disabled;
  } catch {
    // Account not registered in Firebase Auth yet
  }

  if (suspended) {
    return { ok: true, synced: false, suspended: true, subscription: { active: false } };
  }

  let existingKhatmah: KhatmahProgressPayload | undefined;
  let existingNotifications: ImportantNotificationPayload[] = [];
  if (uid) {
    try {
      const profileSnap = await db.collection('sakinahUsers').doc(uid).get();
      const data = profileSnap.data() as
        | {
            khatmah?: Partial<KhatmahProgressPayload>;
            importantNotifications?: Partial<ImportantNotificationPayload>[];
          }
        | undefined;
      existingKhatmah = sanitizeKhatmahPayload(data?.khatmah);
      existingNotifications = sanitizeImportantNotifications(
        data?.importantNotifications,
      );
    } catch {
      // Non-fatal read error
    }
  }

  const subscription = await lookupActiveEntitlement(db, fallbackEmail, uid);
  return {
    ok: true,
    synced: false,
    suspended: false,
    subscription,
    ...(existingKhatmah ? { khatmah: existingKhatmah } : {}),
    ...(existingNotifications.length > 0
      ? { importantNotifications: existingNotifications }
      : {}),
  };
}
