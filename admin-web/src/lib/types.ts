export type DataMode = 'live-firebase' | 'preview';

export type SubscriptionPlan = 'noorify_plus_monthly' | 'noorify_plus_yearly';

export type SubscriptionStatus =
  | 'SUBSCRIPTION_STATE_ACTIVE'
  | 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'
  | 'SUBSCRIPTION_STATE_CANCELED'
  | 'SUBSCRIPTION_STATE_EXPIRED';

export interface AdminUserRecord {
  uid: string;
  displayName: string;
  email: string;
  provider: 'google' | 'email';
  status: 'active' | 'suspended' | 'deletion_requested';
  plan: 'free' | SubscriptionPlan;
  likedCount: number;
  playlistsCount: number;
  downloadsCount: number;
  country: string;
  joinedAt: string;
  lastActiveAt: string;
}

export interface AdminSubscriptionRecord {
  id: string;
  uid: string;
  email: string;
  displayName: string;
  productId: SubscriptionPlan;
  priceUsd: number;
  status: SubscriptionStatus;
  tokenHash: string;
  store: 'Google Play' | 'Admin Grant';
  startedAt: string;
  renewsAt: string;
  lastValidatedAt: string;
}

export interface DailyMetricPoint {
  date: string;
  label: string;
  quranStreams: number;
  halalStreams: number;
  subscriptionRevUsd: number;
  admobRevUsd: number;
  newUsers: number;
}

export interface CatalogItemRecord {
  id: string;
  title: string;
  arabicTitle?: string;
  kind: 'reciter' | 'quran_playlist' | 'halal_playlist';
  tracksCount: number;
  monthlyPlays: number;
  featured: boolean;
  active: boolean;
  streamHealth: 'healthy' | 'degraded';
}

export interface MonetizationSettings {
  packageName: string;
  admobAppId: string;
  interstitialUnitId: string;
  rewardedUnitId: string;
  monthlyProductId: SubscriptionPlan;
  yearlyProductId: SubscriptionPlan;
  monthlyPriceUsd: number;
  yearlyPriceUsd: number;
  longTrackThresholdMinutes: number;
  shortTracksPerAd: number;
  privacyPolicyUrl: string;
  deleteAccountUrl: string;
}

export interface AdminOverviewPayload {
  mode: DataMode;
  ownerEmail: string;
  passwordProtected: boolean;
  firebaseConfigured: boolean;
  kpis: {
    totalUsers: number;
    activeListeners30d: number;
    activeSubscribers: number;
    monthlySubscribers: number;
    yearlySubscribers: number;
    mrrUsd: number;
    admobRev30dUsd: number;
    totalDownloads30d: number;
    pendingDeletions: number;
    conversionRatePct: number;
  };
  dailyMetrics: DailyMetricPoint[];
  topCountries: Array<{ country: string; sharePct: number; users: number }>;
  accounts: AdminUserRecord[];
  subscriptions: AdminSubscriptionRecord[];
  catalog: CatalogItemRecord[];
  monetization: MonetizationSettings;
}
