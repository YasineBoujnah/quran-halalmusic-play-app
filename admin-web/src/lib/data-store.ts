import { createHash } from 'node:crypto';
import { cert, getApps, initializeApp, type App } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

import { getAdminEmail, isPasswordEnforced } from './auth';
import type {
  AdminOverviewPayload,
  AdminSubscriptionRecord,
  AdminUserRecord,
  CatalogItemRecord,
  DailyMetricPoint,
  DataMode,
  MonetizationSettings,
  SubscriptionPlan,
  SubscriptionStatus,
} from './types';

function createInitialMonetization(): MonetizationSettings {
  return {
    packageName: 'com.noorify.app.quran_app',
    admobAppId: 'ca-app-pub-3984560152362064~4730795803',
    interstitialUnitId: 'ca-app-pub-3984560152362064/6289564687',
    rewardedUnitId: 'ca-app-pub-3984560152362064/7530494161',
    monthlyProductId: 'noorify_plus_monthly',
    yearlyProductId: 'noorify_plus_yearly',
    monthlyPriceUsd: 2.99,
    yearlyPriceUsd: 24.99,
    longTrackThresholdMinutes: 8,
    shortTracksPerAd: 3,
    privacyPolicyUrl:
      'https://yasineboujnah.github.io/quran-halalmusic-play-app/privacy-policy.html',
    deleteAccountUrl:
      'https://yasineboujnah.github.io/quran-halalmusic-play-app/delete-account.html',
  };
}

function buildSeedMetrics(): DailyMetricPoint[] {
  const points: DailyMetricPoint[] = [];
  const baseDate = new Date('2026-12-31T12:00:00Z');
  for (let i = 13; i >= 0; i--) {
    const d = new Date(baseDate.getTime() - i * 86_400_000);
    const wave = Math.sin((14 - i) * 0.65);
    const quranStreams = Math.round(1420 + (14 - i) * 48 + wave * 130);
    const halalStreams = Math.round(760 + (14 - i) * 29 + Math.cos(i) * 85);
    const subscriptionRevUsd = Number((38 + (14 - i) * 2.4 + wave * 6).toFixed(2));
    const admobRevUsd = Number((14.5 + (14 - i) * 0.9 + Math.abs(wave) * 3.1).toFixed(2));
    const newUsers = Math.round(34 + (14 - i) * 2.2 + wave * 6);
    points.push({
      date: d.toISOString().slice(0, 10),
      label: d.toLocaleDateString('en-US', { month: 'short', day: 'numeric' }),
      quranStreams,
      halalStreams,
      subscriptionRevUsd,
      admobRevUsd,
      newUsers,
    });
  }
  return points;
}

function buildSeedAccounts(): AdminUserRecord[] {
  return [
    {
      uid: 'uid_yassine_owner',
      displayName: 'Yassine Boujnah',
      email: 'yassineboujnah567@gmail.com',
      provider: 'google',
      status: 'active',
      plan: 'noorify_plus_yearly',
      likedCount: 42,
      playlistsCount: 6,
      downloadsCount: 19,
      country: 'Tunisia',
      joinedAt: '2026-12-08',
      lastActiveAt: '2m ago',
    },
    {
      uid: 'uid_amina_fr',
      displayName: 'Amina Benali',
      email: 'amina.benali@gmail.com',
      provider: 'google',
      status: 'active',
      plan: 'noorify_plus_yearly',
      likedCount: 31,
      playlistsCount: 4,
      downloadsCount: 14,
      country: 'France',
      joinedAt: '2026-12-14',
      lastActiveAt: '18m ago',
    },
    {
      uid: 'uid_omar_uk',
      displayName: 'Omar Al-Mansoor',
      email: 'omar.mansoor@gmail.com',
      provider: 'google',
      status: 'active',
      plan: 'noorify_plus_monthly',
      likedCount: 25,
      playlistsCount: 3,
      downloadsCount: 9,
      country: 'United Kingdom',
      joinedAt: '2026-12-16',
      lastActiveAt: '1h ago',
    },
    {
      uid: 'uid_fatima_ma',
      displayName: 'Fatima Zahra',
      email: 'fatima.zahra@outlook.com',
      provider: 'email',
      status: 'active',
      plan: 'noorify_plus_monthly',
      likedCount: 19,
      playlistsCount: 2,
      downloadsCount: 6,
      country: 'Morocco',
      joinedAt: '2026-12-19',
      lastActiveAt: '3h ago',
    },
    {
      uid: 'uid_karim_sa',
      displayName: 'Karim Haddad',
      email: 'karim.haddad@gmail.com',
      provider: 'google',
      status: 'active',
      plan: 'free',
      likedCount: 11,
      playlistsCount: 1,
      downloadsCount: 0,
      country: 'Saudi Arabia',
      joinedAt: '2026-12-21',
      lastActiveAt: '4h ago',
    },
    {
      uid: 'uid_nadia_ca',
      displayName: 'Nadia Trabelsi',
      email: 'nadia.trabelsi@gmail.com',
      provider: 'google',
      status: 'deletion_requested',
      plan: 'free',
      likedCount: 5,
      playlistsCount: 1,
      downloadsCount: 0,
      country: 'Canada',
      joinedAt: '2026-12-22',
      lastActiveAt: '1d ago',
    },
    {
      uid: 'uid_bilal_de',
      displayName: 'Bilal Khelifi',
      email: 'bilal.khelifi@icloud.com',
      provider: 'email',
      status: 'active',
      plan: 'noorify_plus_yearly',
      likedCount: 28,
      playlistsCount: 3,
      downloadsCount: 12,
      country: 'Germany',
      joinedAt: '2026-12-23',
      lastActiveAt: '35m ago',
    },
    {
      uid: 'uid_sami_eg',
      displayName: 'Sami El-Masry',
      email: 'sami.masry@gmail.com',
      provider: 'google',
      status: 'suspended',
      plan: 'free',
      likedCount: 2,
      playlistsCount: 0,
      downloadsCount: 0,
      country: 'Egypt',
      joinedAt: '2026-12-25',
      lastActiveAt: '4d ago',
    },
  ];
}

function buildSeedSubscriptions(): AdminSubscriptionRecord[] {
  return [
    {
      id: 'sub_1',
      uid: 'uid_yassine_owner',
      email: 'yassineboujnah567@gmail.com',
      displayName: 'Yassine Boujnah',
      productId: 'noorify_plus_yearly',
      priceUsd: 24.99,
      status: 'SUBSCRIPTION_STATE_ACTIVE',
      tokenHash: 'a91f4c82d17e0b44e921c8405a1f9c22d41e9a87',
      store: 'Google Play',
      startedAt: '2026-12-08',
      renewsAt: '2027-12-08',
      lastValidatedAt: '2026-12-31 18:10',
    },
    {
      id: 'sub_2',
      uid: 'uid_amina_fr',
      email: 'amina.benali@gmail.com',
      displayName: 'Amina Benali',
      productId: 'noorify_plus_yearly',
      priceUsd: 24.99,
      status: 'SUBSCRIPTION_STATE_ACTIVE',
      tokenHash: '4d72b19a0fe88310c3195f70ba211e0940ff12ac',
      store: 'Google Play',
      startedAt: '2026-12-14',
      renewsAt: '2027-12-14',
      lastValidatedAt: '2026-12-31 17:42',
    },
    {
      id: 'sub_3',
      uid: 'uid_omar_uk',
      email: 'omar.mansoor@gmail.com',
      displayName: 'Omar Al-Mansoor',
      productId: 'noorify_plus_monthly',
      priceUsd: 2.99,
      status: 'SUBSCRIPTION_STATE_ACTIVE',
      tokenHash: '8e21cd64a51f9081b7c210e94d3b08f5a7e12211',
      store: 'Google Play',
      startedAt: '2026-12-16',
      renewsAt: '2027-01-16',
      lastValidatedAt: '2026-12-31 16:05',
    },
    {
      id: 'sub_4',
      uid: 'uid_fatima_ma',
      email: 'fatima.zahra@outlook.com',
      displayName: 'Fatima Zahra',
      productId: 'noorify_plus_monthly',
      priceUsd: 2.99,
      status: 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
      tokenHash: '2c90af124e77d190a3204be17d9a4c55b0129c73',
      store: 'Google Play',
      startedAt: '2026-12-01',
      renewsAt: '2027-01-01',
      lastValidatedAt: '2026-12-30 22:15',
    },
    {
      id: 'sub_5',
      uid: 'uid_bilal_de',
      email: 'bilal.khelifi@icloud.com',
      displayName: 'Bilal Khelifi',
      productId: 'noorify_plus_yearly',
      priceUsd: 24.99,
      status: 'SUBSCRIPTION_STATE_ACTIVE',
      tokenHash: '71ef8a03c910bb42e7782a45110cf4e993b71a20',
      store: 'Google Play',
      startedAt: '2026-12-23',
      renewsAt: '2027-12-23',
      lastValidatedAt: '2026-12-31 15:20',
    },
    {
      id: 'sub_6',
      uid: 'uid_karim_sa',
      email: 'karim.haddad@gmail.com',
      displayName: 'Karim Haddad',
      productId: 'noorify_plus_monthly',
      priceUsd: 2.99,
      status: 'SUBSCRIPTION_STATE_CANCELED',
      tokenHash: 'e0197b55c82112a9981f0b773c41e21088aa91f2',
      store: 'Google Play',
      startedAt: '2026-11-28',
      renewsAt: '2026-12-28',
      lastValidatedAt: '2026-12-28 09:00',
    },
  ];
}

function buildSeedCatalog(): CatalogItemRecord[] {
  return [
    {
      id: 'reciter:yasser-dosari',
      title: 'Yasser Al-Dosari',
      arabicTitle: 'ياسر الدوسري',
      kind: 'reciter',
      tracksCount: 114,
      monthlyPlays: 14820,
      featured: true,
      active: true,
      streamHealth: 'healthy',
    },
    {
      id: 'reciter:mishary-alafasy',
      title: 'Mishary Rashid Alafasy',
      arabicTitle: 'مشاري راشد العفاسي',
      kind: 'reciter',
      tracksCount: 114,
      monthlyPlays: 12940,
      featured: true,
      active: true,
      streamHealth: 'healthy',
    },
    {
      id: 'reciter:maher-al-muaiqly',
      title: 'Maher Al-Muaiqly',
      arabicTitle: 'ماهر المعيقلي',
      kind: 'reciter',
      tracksCount: 114,
      monthlyPlays: 10310,
      featured: true,
      active: true,
      streamHealth: 'healthy',
    },
    {
      id: 'reciter:abdul-rahman-sudais',
      title: 'Abdul Rahman Al-Sudais',
      arabicTitle: 'عبدالرحمن السديس',
      kind: 'reciter',
      tracksCount: 114,
      monthlyPlays: 8940,
      featured: true,
      active: true,
      streamHealth: 'healthy',
    },
    {
      id: 'halal:epic-trending',
      title: 'Epic & Trending Halal Hits (Darbuna Darbun Tawil)',
      arabicTitle: 'دربنا درب طويل',
      kind: 'halal_playlist',
      tracksCount: 8,
      monthlyPlays: 11650,
      featured: true,
      active: true,
      streamHealth: 'healthy',
    },
    {
      id: 'quran:night-serenity',
      title: 'Night Serenity & Deep Sleep Surahs',
      arabicTitle: 'سكينة الليل',
      kind: 'quran_playlist',
      tracksCount: 12,
      monthlyPlays: 7890,
      featured: true,
      active: true,
      streamHealth: 'healthy',
    },
    {
      id: 'halal:peaceful-nasheeds',
      title: 'Peaceful Vocals & Classic Nasheeds',
      arabicTitle: 'أناشيد هادئة',
      kind: 'halal_playlist',
      tracksCount: 10,
      monthlyPlays: 6420,
      featured: false,
      active: true,
      streamHealth: 'healthy',
    },
  ];
}

// Singleton in-memory store for Preview Mode across hot reloads in dev/serverless warm instances
const globalStore = globalThis as unknown as {
  __sakinahPreviewStore?: {
    accounts: AdminUserRecord[];
    subscriptions: AdminSubscriptionRecord[];
    catalog: CatalogItemRecord[];
    monetization: MonetizationSettings;
    dailyMetrics: DailyMetricPoint[];
  };
};

function getPreviewStore() {
  if (!globalStore.__sakinahPreviewStore) {
    globalStore.__sakinahPreviewStore = {
      accounts: buildSeedAccounts(),
      subscriptions: buildSeedSubscriptions(),
      catalog: buildSeedCatalog(),
      monetization: createInitialMonetization(),
      dailyMetrics: buildSeedMetrics(),
    };
  }
  return globalStore.__sakinahPreviewStore;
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
  monthlyPrice = 2.99,
  yearlyPrice = 24.99,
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

export async function getAdminOverview(): Promise<AdminOverviewPayload> {
  const preview = getPreviewStore();
  const firebaseApp = getFirebaseAdminApp();
  let mode: DataMode = 'preview';
  let accounts = preview.accounts;
  let subscriptions = preview.subscriptions;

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
        const status = (d.status as SubscriptionStatus) || 'SUBSCRIPTION_STATE_ACTIVE';
        const validated =
          d.lastValidatedAt?.toDate?.()?.toISOString?.()?.slice(0, 16)?.replace('T', ' ') ??
          new Date().toISOString().slice(0, 16).replace('T', ' ');
        const record: AdminSubscriptionRecord = {
          id: doc.id.slice(0, 12),
          uid,
          email: String(d.email ?? uid),
          displayName: String(d.displayName ?? 'Subscriber'),
          productId,
          priceUsd: productId === 'noorify_plus_yearly' ? 24.99 : 2.99,
          status,
          tokenHash: doc.id,
          store: d.source === 'admin_grant' ? 'Admin Grant' : 'Google Play',
          startedAt: validated.slice(0, 10),
          renewsAt: d.renewsAt ? String(d.renewsAt) : 'Managed by Google Play',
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
        const isGoogle = u.providerData.some((p) => p.providerId === 'google.com');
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
          likedCount: 0,
          playlistsCount: 0,
          downloadsCount: 0,
          country: 'Global',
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
      console.error('Firebase Admin query failed, falling back to preview:', err);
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
  const mrrUsd = computeMrrUsd(
    subscriptions,
    preview.monetization.monthlyPriceUsd,
    preview.monetization.yearlyPriceUsd,
  );
  const admobRev30dUsd = Number(
    preview.dailyMetrics
      .reduce((acc, m) => acc + m.admobRevUsd, 0)
      .toFixed(2),
  );
  const totalDownloads30d = accounts.reduce((acc, a) => acc + a.downloadsCount, 0);
  const pendingDeletions = accounts.filter(
    (a) => a.status === 'deletion_requested',
  ).length;
  const conversionRatePct =
    accounts.length > 0
      ? Number(((activeSubs.length / accounts.length) * 100).toFixed(1))
      : 0;

  return {
    mode,
    ownerEmail: getAdminEmail(),
    passwordProtected: isPasswordEnforced(),
    firebaseConfigured: isFirebaseConfigured(),
    kpis: {
      totalUsers: accounts.length,
      activeListeners30d:
        mode === 'preview' ? 2840 : accounts.filter((a) => a.status === 'active').length,
      activeSubscribers: activeSubs.length,
      monthlySubscribers: monthlySubs,
      yearlySubscribers: yearlySubs,
      mrrUsd,
      admobRev30dUsd,
      totalDownloads30d: mode === 'preview' ? 1420 + totalDownloads30d : totalDownloads30d,
      pendingDeletions,
      conversionRatePct,
    },
    dailyMetrics: preview.dailyMetrics,
    topCountries: [
      { country: 'Tunisia', sharePct: 26, users: 738 },
      { country: 'France', sharePct: 21, users: 596 },
      { country: 'Saudi Arabia', sharePct: 16, users: 454 },
      { country: 'Morocco', sharePct: 14, users: 398 },
      { country: 'United Kingdom', sharePct: 12, users: 341 },
      { country: 'Other', sharePct: 11, users: 313 },
    ],
    accounts,
    subscriptions,
    catalog: preview.catalog,
    monetization: preview.monetization,
  };
}

export async function grantSubscription(params: {
  email: string;
  productId: SubscriptionPlan;
}): Promise<AdminSubscriptionRecord> {
  const email = params.email.trim().toLowerCase();
  const firebaseApp = getFirebaseAdminApp();
  const tokenHash = createHash('sha256')
    .update(`admin-grant:${email}:${params.productId}:${Date.now()}`)
    .digest('hex');

  const now = new Date();
  const renews = new Date(
    now.getTime() +
      (params.productId === 'noorify_plus_yearly' ? 365 : 30) * 86_400_000,
  );

  if (firebaseApp) {
    const auth = getAuth(firebaseApp);
    const db = getFirestore(firebaseApp);
    let uid = `manual_${email}`;
    let displayName = email.split('@')[0] || 'Subscriber';
    try {
      const u = await auth.getUserByEmail(email);
      uid = u.uid;
      displayName = u.displayName || displayName;
    } catch {
      // Allow pre-granting by email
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
      id: tokenHash.slice(0, 12),
      uid,
      email,
      displayName,
      productId: params.productId,
      priceUsd: params.productId === 'noorify_plus_yearly' ? 24.99 : 2.99,
      status: 'SUBSCRIPTION_STATE_ACTIVE',
      tokenHash,
      store: 'Admin Grant',
      startedAt: now.toISOString().slice(0, 10),
      renewsAt: renews.toISOString().slice(0, 10),
      lastValidatedAt: now.toISOString().slice(0, 16).replace('T', ' '),
    };
  }

  const store = getPreviewStore();
  let user = store.accounts.find((a) => a.email.toLowerCase() === email);
  if (!user) {
    user = {
      uid: `uid_${Date.now()}`,
      displayName: email.split('@')[0] || 'Listener',
      email,
      provider: 'google',
      status: 'active',
      plan: params.productId,
      likedCount: 0,
      playlistsCount: 0,
      downloadsCount: 0,
      country: 'Global',
      joinedAt: now.toISOString().slice(0, 10),
      lastActiveAt: 'Just now',
    };
    store.accounts.unshift(user);
  } else {
    user.plan = params.productId;
  }

  const record: AdminSubscriptionRecord = {
    id: `sub_${Date.now()}`,
    uid: user.uid,
    email: user.email,
    displayName: user.displayName,
    productId: params.productId,
    priceUsd: params.productId === 'noorify_plus_yearly' ? 24.99 : 2.99,
    status: 'SUBSCRIPTION_STATE_ACTIVE',
    tokenHash: tokenHash.slice(0, 40),
    store: 'Admin Grant',
    startedAt: now.toISOString().slice(0, 10),
    renewsAt: renews.toISOString().slice(0, 10),
    lastValidatedAt: now.toISOString().slice(0, 16).replace('T', ' '),
  };
  store.subscriptions = [
    record,
    ...store.subscriptions.filter((s) => s.uid !== user.uid),
  ];
  return record;
}

export async function updateSubscriptionStatus(
  idOrHash: string,
  status: SubscriptionStatus,
): Promise<boolean> {
  const firebaseApp = getFirebaseAdminApp();
  if (firebaseApp) {
    const db = getFirestore(firebaseApp);
    await db
      .collection('verifiedPlayPurchaseTokens')
      .doc(idOrHash)
      .set({ status, lastValidatedAt: FieldValue.serverTimestamp() }, { merge: true });
    return true;
  }

  const store = getPreviewStore();
  const sub = store.subscriptions.find(
    (s) => s.id === idOrHash || s.tokenHash === idOrHash,
  );
  if (!sub) return false;
  sub.status = status;
  const user = store.accounts.find((a) => a.uid === sub.uid);
  if (user) {
    user.plan =
      status === 'SUBSCRIPTION_STATE_ACTIVE' ||
      status === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'
        ? sub.productId
        : 'free';
  }
  return true;
}

export async function updateAccountAction(params: {
  uid: string;
  action: 'suspend' | 'activate' | 'delete';
}): Promise<boolean> {
  const firebaseApp = getFirebaseAdminApp();
  if (firebaseApp) {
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

  const store = getPreviewStore();
  if (params.action === 'delete') {
    store.accounts = store.accounts.filter((a) => a.uid !== params.uid);
    store.subscriptions = store.subscriptions.filter((s) => s.uid !== params.uid);
    return true;
  }
  const user = store.accounts.find((a) => a.uid === params.uid);
  if (!user) return false;
  user.status = params.action === 'suspend' ? 'suspended' : 'active';
  return true;
}

export function updateCatalogItem(params: {
  id: string;
  featured?: boolean;
  active?: boolean;
}): CatalogItemRecord | null {
  const store = getPreviewStore();
  const item = store.catalog.find((c) => c.id === params.id);
  if (!item) return null;
  if (typeof params.featured === 'boolean') item.featured = params.featured;
  if (typeof params.active === 'boolean') item.active = params.active;
  return item;
}

export function addCatalogItem(params: {
  title: string;
  arabicTitle?: string;
  kind: CatalogItemRecord['kind'];
  tracksCount: number;
}): CatalogItemRecord {
  const store = getPreviewStore();
  const item: CatalogItemRecord = {
    id: `${params.kind}:${Date.now()}`,
    title: params.title.trim(),
    arabicTitle: params.arabicTitle?.trim() || undefined,
    kind: params.kind,
    tracksCount: Math.max(1, Math.min(300, Math.round(params.tracksCount))),
    monthlyPlays: 0,
    featured: false,
    active: true,
    streamHealth: 'healthy',
  };
  store.catalog.unshift(item);
  return item;
}

export function updateMonetizationSettings(
  patch: Partial<Pick<MonetizationSettings, 'longTrackThresholdMinutes' | 'shortTracksPerAd'>>,
): MonetizationSettings {
  const store = getPreviewStore();
  if (
    typeof patch.longTrackThresholdMinutes === 'number' &&
    patch.longTrackThresholdMinutes >= 2 &&
    patch.longTrackThresholdMinutes <= 60
  ) {
    store.monetization.longTrackThresholdMinutes = Math.round(
      patch.longTrackThresholdMinutes,
    );
  }
  if (
    typeof patch.shortTracksPerAd === 'number' &&
    patch.shortTracksPerAd >= 1 &&
    patch.shortTracksPerAd <= 10
  ) {
    store.monetization.shortTracksPerAd = Math.round(patch.shortTracksPerAd);
  }
  return store.monetization;
}
