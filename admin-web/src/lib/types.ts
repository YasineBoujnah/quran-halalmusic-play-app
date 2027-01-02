export type DataMode = 'live-firebase' | 'no-firebase';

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
  photoUrl?: string;
  provider: 'google' | 'email';
  status: 'active' | 'suspended';
  plan: 'free' | SubscriptionPlan;
  joinedAt: string;
  lastActiveAt: string;
}

export interface AppSyncEntitlement {
  active: boolean;
  productId?: SubscriptionPlan;
  status?: SubscriptionStatus;
  store?: 'Google Play' | 'Admin Grant';
  renewsAt?: string;
}

export interface ImportantNotificationPayload {
  id: string;
  title: string;
  body: string;
  category: string;
  isImportant: boolean;
  isRead: boolean;
  source: string;
  createdAt: string;
}

export interface KhatmahProgressPayload {
  goalType: 'minutes' | 'hizb';
  dailyMinutesGoal: number;
  dailyHizbGoal: number;
  todayDateKey: string;
  todaySeconds: number;
  todayListenSeconds?: number;
  todayReadSeconds?: number;
  totalListenSeconds?: number;
  totalReadSeconds?: number;
  todayVersesRead: number;
  longestStreakDays: number;
  khatmahCount: number;
  completedSurahs: number[];
  activeDateKeys: string[];
  unlockedMedals?: string[];
  dailyBreakdown?: Record<string, { listen: number; read: number }>;
  updatedAt: string;
}

export interface AppSyncResponse {
  ok: boolean;
  synced: boolean;
  suspended: boolean;
  account?: {
    uid: string;
    email: string;
    displayName: string;
    photoUrl?: string;
  };
  subscription: AppSyncEntitlement;
  khatmah?: KhatmahProgressPayload;
  importantNotifications?: ImportantNotificationPayload[];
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

export interface ReciterRecord {
  id: string;
  name: string;
  arabicName: string;
  country: string;
  style: string;
  surahTotal: number;
  serverUrl: string;
  featured: boolean;
}

export interface PlaylistRecord {
  id: string;
  title: string;
  subtitle: string;
  kind: 'quran' | 'halal';
  tracksCount: number;
  badge: string;
}

export interface HalalTrackRecord {
  id: string;
  title: string;
  arabicTitle?: string;
  artist: string;
  durationSeconds: number;
  streamUrl: string;
}

export interface LiveHealthCheck {
  name: string;
  url: string;
  ok: boolean;
  status: number;
  latencyMs: number;
}

export interface MonetizationSettings {
  appName: string;
  packageName: string;
  playDeveloperAccount: string;
  playDeveloperId: string;
  ownerEmail: string;
  admobAppId: string;
  interstitialUnitId: string;
  rewardedUnitId: string;
  monthlyProductId: SubscriptionPlan;
  yearlyProductId: SubscriptionPlan;
  monthlyPriceUsd: number;
  yearlyPriceUsd: number;
  longTrackThresholdMinutes: number;
  shortTracksPerAd: number;
  androidOAuthClientId: string;
  webOAuthClientId: string;
  privacyPolicyUrl: string;
  deleteAccountUrl: string;
  vercelLegalUrl: string;
}

export interface AdminOverviewPayload {
  mode: DataMode;
  ownerEmail: string;
  passwordProtected: boolean;
  firebaseConfigured: boolean;
  firebaseError?: string;
  checkedAt: string;
  kpis: {
    registeredUsers: number;
    activeSubscribers: number;
    monthlySubscribers: number;
    yearlySubscribers: number;
    mrrUsd: number;
    quranRecitersCount: number;
    quranSurahStreamsCount: number;
    halalTracksCount: number;
    totalPlaylistsCount: number;
    totalHalalMinutes: number;
    healthyEndpoints: number;
    totalEndpoints: number;
  };
  reciters: ReciterRecord[];
  playlists: PlaylistRecord[];
  halalTracks: HalalTrackRecord[];
  healthChecks: LiveHealthCheck[];
  recitersByCountry: Array<{ country: string; count: number }>;
  halalByArtist: Array<{ artist: string; tracks: number }>;
  accounts: AdminUserRecord[];
  subscriptions: AdminSubscriptionRecord[];
  monetization: MonetizationSettings;
}
