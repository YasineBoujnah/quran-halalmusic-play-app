'use client';

import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import {
  Activity,
  BarChart3,
  CheckCircle2,
  Copy,
  Crown,
  Database,
  Download,
  ExternalLink,
  LogOut,
  Menu,
  Music2,
  Plus,
  RefreshCw,
  Search,
  Settings,
  ShieldAlert,
  SlidersHorizontal,
  Trash2,
  UserCheck,
  UserX,
  Users,
  X,
} from 'lucide-react';
import type {
  AdminOverviewPayload,
  SubscriptionPlan,
  SubscriptionStatus,
} from '@/lib/types';
import { AnalyticsCharts } from './AnalyticsCharts';
import { LoginGate } from './LoginGate';

type NavTab =
  | 'overview'
  | 'subscriptions'
  | 'accounts'
  | 'catalog'
  | 'monetization'
  | 'settings';

interface Props {
  initialAuthenticated: boolean;
  ownerEmail: string;
  passwordEnforced: boolean;
}

const STATUS_LABELS: Record<SubscriptionStatus, { label: string; cls: string }> = {
  SUBSCRIPTION_STATE_ACTIVE: {
    label: 'Active',
    cls: 'bg-jade/15 text-jade border-jade/30',
  },
  SUBSCRIPTION_STATE_IN_GRACE_PERIOD: {
    label: 'Grace Period',
    cls: 'bg-gold/15 text-gold-soft border-gold/30',
  },
  SUBSCRIPTION_STATE_CANCELED: {
    label: 'Canceled',
    cls: 'bg-danger/15 text-danger border-danger/30',
  },
  SUBSCRIPTION_STATE_EXPIRED: {
    label: 'Expired',
    cls: 'bg-elevated text-ink-muted border-border',
  },
};

function fmtDuration(sec: number): string {
  const m = Math.floor(sec / 60);
  const s = sec % 60;
  return `${m}:${String(s).padStart(2, '0')}`;
}

export function AdminDashboard({
  initialAuthenticated,
  ownerEmail,
  passwordEnforced,
}: Props) {
  const [authenticated, setAuthenticated] = useState(initialAuthenticated);
  const [data, setData] = useState<AdminOverviewPayload | null>(null);
  const [loading, setLoading] = useState(initialAuthenticated);
  const [tab, setTab] = useState<NavTab>('overview');
  const [catalogView, setCatalogView] = useState<'reciters' | 'playlists' | 'halal'>('reciters');
  const [mobileMenu, setMobileMenu] = useState(false);
  const [toast, setToast] = useState<string | null>(null);

  // Filters
  const [subQuery, setSubQuery] = useState('');
  const [subStatusFilter, setSubStatusFilter] = useState<string>('all');
  const [userQuery, setUserQuery] = useState('');
  const [userFilter, setUserFilter] = useState<string>('all');
  const [catalogQuery, setCatalogQuery] = useState('');

  // Grant Plus modal
  const [showGrantModal, setShowGrantModal] = useState(false);
  const [grantEmail, setGrantEmail] = useState('');
  const [grantPlan, setGrantPlan] = useState<SubscriptionPlan>('noorify_plus_yearly');
  const [grantSubmitting, setGrantSubmitting] = useState(false);

  const flash = useCallback((msg: string) => {
    setToast(msg);
    setTimeout(() => setToast((cur) => (cur === msg ? null : cur)), 3600);
  }, []);

  const loadData = useCallback(async () => {
    setLoading(true);
    try {
      const res = await fetch('/api/admin/overview', { cache: 'no-store' });
      if (res.status === 401) {
        setAuthenticated(false);
        return;
      }
      const payload = (await res.json()) as AdminOverviewPayload;
      setData(payload);
    } catch {
      flash('Could not load live data.');
    } finally {
      setLoading(false);
    }
  }, [flash]);

  useEffect(() => {
    if (authenticated) {
      void loadData();
    }
  }, [authenticated, loadData]);

  async function handleLogout() {
    await fetch('/api/auth/logout', { method: 'POST' });
    setAuthenticated(false);
    setData(null);
  }

  async function handleGrantSubscription(e: FormEvent) {
    e.preventDefault();
    if (grantSubmitting) return;
    setGrantSubmitting(true);
    try {
      const res = await fetch('/api/admin/subscriptions', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: grantEmail, productId: grantPlan }),
      });
      const body = (await res.json()) as { ok?: boolean; error?: string };
      if (res.ok && body.ok) {
        setShowGrantModal(false);
        setGrantEmail('');
        flash('Sakinah Plus activated in Firestore.');
        await loadData();
      } else {
        flash(body.error ?? 'Failed to grant subscription.');
      }
    } finally {
      setGrantSubmitting(false);
    }
  }

  async function handleDeleteSubscription(id: string) {
    if (!window.confirm('Remove this subscription record from Firestore?')) {
      return;
    }
    const res = await fetch('/api/admin/subscriptions', {
      method: 'DELETE',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ id }),
    });
    const body = (await res.json()) as { ok?: boolean; error?: string };
    if (res.ok && body.ok) {
      flash('Subscription record deleted.');
      await loadData();
    } else {
      flash(body.error ?? 'Could not delete subscription.');
    }
  }

  async function handleSubscriptionStatus(id: string, status: SubscriptionStatus) {
    const res = await fetch('/api/admin/subscriptions', {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ id, status }),
    });
    const body = (await res.json()) as { ok?: boolean; error?: string };
    if (res.ok && body.ok) {
      flash(`Subscription updated (${STATUS_LABELS[status].label}).`);
      await loadData();
    } else {
      flash(body.error ?? 'Could not update subscription.');
    }
  }

  async function handleAccountAction(
    uid: string,
    action: 'suspend' | 'activate' | 'delete',
  ) {
    if (
      action === 'delete' &&
      !window.confirm('Permanently delete this user account from Firebase Auth and Firestore?')
    ) {
      return;
    }
    const res = await fetch('/api/admin/accounts', {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ uid, action }),
    });
    const body = (await res.json()) as { ok?: boolean; error?: string };
    if (res.ok && body.ok) {
      flash(
        action === 'delete'
          ? 'Account deleted from Firebase.'
          : action === 'suspend'
            ? 'Account suspended.'
            : 'Account reactivated.',
      );
      await loadData();
    } else {
      flash(body.error ?? 'Action failed.');
    }
  }

  function exportSubscriptionsCsv() {
    if (!data || data.subscriptions.length === 0) return;
    const rows = [
      ['UID', 'Name', 'Email', 'ProductID', 'PriceUSD', 'Status', 'Store', 'RenewsAt'],
      ...data.subscriptions.map((s) => [
        s.uid,
        s.displayName,
        s.email,
        s.productId,
        String(s.priceUsd),
        s.status,
        s.store,
        s.renewsAt,
      ]),
    ];
    const csv = rows
      .map((r) => r.map((v) => `"${v.replaceAll('"', '""')}"`).join(','))
      .join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `sakinah-subscriptions-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    URL.revokeObjectURL(url);
    flash('Exported CSV.');
  }

  function copyValue(label: string, value: string) {
    void navigator.clipboard.writeText(value);
    flash(`${label} copied.`);
  }

  const filteredSubs = useMemo(() => {
    if (!data) return [];
    const q = subQuery.trim().toLowerCase();
    return data.subscriptions.filter((s) => {
      if (subStatusFilter !== 'all' && s.status !== subStatusFilter) return false;
      if (!q) return true;
      return (
        s.email.toLowerCase().includes(q) ||
        s.displayName.toLowerCase().includes(q) ||
        s.productId.toLowerCase().includes(q) ||
        s.tokenHash.toLowerCase().includes(q)
      );
    });
  }, [data, subQuery, subStatusFilter]);

  const filteredAccounts = useMemo(() => {
    if (!data) return [];
    const q = userQuery.trim().toLowerCase();
    return data.accounts.filter((a) => {
      if (userFilter === 'plus' && a.plan === 'free') return false;
      if (userFilter === 'free' && a.plan !== 'free') return false;
      if (userFilter === 'suspended' && a.status !== 'suspended') return false;
      if (!q) return true;
      return (
        a.email.toLowerCase().includes(q) ||
        a.displayName.toLowerCase().includes(q)
      );
    });
  }, [data, userQuery, userFilter]);

  if (!authenticated) {
    return (
      <LoginGate
        ownerEmail={ownerEmail}
        passwordEnforced={passwordEnforced}
        onAuthenticated={() => setAuthenticated(true)}
      />
    );
  }

  const navItems: Array<{ id: NavTab; label: string; icon: typeof BarChart3; badge?: number }> = [
    { id: 'overview', label: 'Analytics', icon: BarChart3 },
    {
      id: 'subscriptions',
      label: 'Subscriptions',
      icon: Crown,
      badge: data?.kpis.activeSubscribers,
    },
    {
      id: 'accounts',
      label: 'Accounts',
      icon: Users,
      badge: data?.kpis.registeredUsers,
    },
    {
      id: 'catalog',
      label: 'Real Catalog',
      icon: Music2,
      badge: data ? data.kpis.quranRecitersCount + data.kpis.halalTracksCount : undefined,
    },
    { id: 'monetization', label: 'AdMob & Billing', icon: SlidersHorizontal },
    { id: 'settings', label: 'Firebase Setup', icon: Settings },
  ];

  const cq = catalogQuery.trim().toLowerCase();

  return (
    <div className="flex min-h-screen bg-obsidian text-ink">
      {/* Desktop Sidebar */}
      <aside className="hidden w-64 shrink-0 flex-col border-r border-border bg-surface/80 p-5 lg:flex">
        <div className="flex items-center gap-3 px-1">
          <img
            src="/app-icon.png"
            alt="Sakinah"
            className="h-10 w-10 rounded-xl border border-gold/40"
          />
          <div>
            <div className="text-base font-extrabold tracking-tight text-ink">
              Sakinah
            </div>
            <div className="text-[11px] font-medium text-ink-muted">
              Admin Console
            </div>
          </div>
        </div>

        <nav className="mt-7 flex-1 space-y-1">
          {navItems.map((item) => {
            const Icon = item.icon;
            const active = tab === item.id;
            return (
              <button
                key={item.id}
                type="button"
                onClick={() => setTab(item.id)}
                className={`flex w-full items-center justify-between rounded-xl px-3.5 py-2.5 text-sm font-semibold transition ${
                  active
                    ? 'bg-jade/15 text-jade'
                    : 'text-ink-muted hover:bg-elevated hover:text-ink'
                }`}
              >
                <span className="flex items-center gap-3">
                  <Icon className="h-4 w-4" />
                  {item.label}
                </span>
                {item.badge !== undefined && (
                  <span className="rounded-full bg-elevated px-2 py-0.5 text-[11px] font-bold text-ink-muted">
                    {item.badge}
                  </span>
                )}
              </button>
            );
          })}
        </nav>

        <div className="border-t border-border pt-4">
          <div className="truncate px-2 text-xs font-medium text-ink-muted">
            {data?.ownerEmail ?? ownerEmail}
          </div>
          <button
            type="button"
            onClick={handleLogout}
            className="mt-2 flex w-full items-center gap-2 rounded-xl px-3 py-2 text-xs font-semibold text-ink-muted transition hover:bg-elevated hover:text-danger"
          >
            <LogOut className="h-3.5 w-3.5" />
            Sign Out
          </button>
        </div>
      </aside>

      {/* Mobile Drawer */}
      {mobileMenu && (
        <div className="fixed inset-0 z-50 flex lg:hidden">
          <div className="w-64 border-r border-border bg-surface p-5">
            <div className="flex items-center justify-between">
              <span className="font-extrabold text-ink">Sakinah Admin</span>
              <button
                type="button"
                onClick={() => setMobileMenu(false)}
                className="rounded-lg p-1 text-ink-muted hover:text-ink"
              >
                <X className="h-5 w-5" />
              </button>
            </div>
            <nav className="mt-6 space-y-1">
              {navItems.map((item) => {
                const Icon = item.icon;
                return (
                  <button
                    key={item.id}
                    type="button"
                    onClick={() => {
                      setTab(item.id);
                      setMobileMenu(false);
                    }}
                    className={`flex w-full items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold ${
                      tab === item.id
                        ? 'bg-jade/15 text-jade'
                        : 'text-ink-muted hover:bg-elevated'
                    }`}
                  >
                    <Icon className="h-4 w-4" />
                    {item.label}
                  </button>
                );
              })}
            </nav>
          </div>
          <div
            className="flex-1 bg-black/60"
            onClick={() => setMobileMenu(false)}
          />
        </div>
      )}

      {/* Main Content */}
      <main className="flex-1 overflow-y-auto">
        <header className="sticky top-0 z-30 flex items-center justify-between border-b border-border bg-obsidian/85 px-5 py-3.5 backdrop-blur-md lg:px-8">
          <div className="flex items-center gap-3">
            <button
              type="button"
              onClick={() => setMobileMenu(true)}
              className="rounded-xl border border-border p-2 text-ink-muted lg:hidden"
              aria-label="Open menu"
            >
              <Menu className="h-4 w-4" />
            </button>
            <h1 className="text-lg font-extrabold tracking-tight text-ink">
              {navItems.find((n) => n.id === tab)?.label}
            </h1>
            {data && (
              <span
                className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-[11px] font-bold ${
                  data.mode === 'live-firebase'
                    ? 'border-jade/40 bg-jade/15 text-jade'
                    : 'border-gold/40 bg-gold/12 text-gold-soft'
                }`}
              >
                <span
                  className={`h-1.5 w-1.5 rounded-full ${
                    data.mode === 'live-firebase' ? 'bg-jade' : 'bg-gold'
                  }`}
                />
                {data.mode === 'live-firebase'
                  ? 'Firebase Connected'
                  : 'Real Local Data • Firebase Not Linked Yet'}
              </span>
            )}
          </div>

          <div className="flex items-center gap-2">
            {data?.mode === 'live-firebase' && (
              <button
                type="button"
                onClick={() => setShowGrantModal(true)}
                className="inline-flex items-center gap-1.5 rounded-xl bg-gold px-3.5 py-2 text-xs font-extrabold text-obsidian transition hover:bg-gold-soft"
              >
                <Plus className="h-3.5 w-3.5" />
                Grant Plus
              </button>
            )}
            <button
              type="button"
              onClick={() => void loadData()}
              disabled={loading}
              className="rounded-xl border border-border bg-surface p-2 text-ink-muted transition hover:text-ink"
              title="Re-run live checks & refresh"
            >
              <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
            </button>
          </div>
        </header>

        <div className="mx-auto max-w-7xl space-y-6 p-5 lg:p-8">
          {!data ? (
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
              {[1, 2, 3, 4].map((n) => (
                <div
                  key={n}
                  className="h-28 animate-pulse rounded-2xl border border-border bg-surface"
                />
              ))}
            </div>
          ) : (
            <>
              {/* OVERVIEW / ANALYTICS (100% REAL DATA ONLY) */}
              {tab === 'overview' && (
                <div className="space-y-6">
                  <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
                    <KpiCard
                      label="Registered Accounts"
                      value={String(data.kpis.registeredUsers)}
                      sub={
                        data.mode === 'live-firebase'
                          ? 'Live Firebase Auth'
                          : 'Connect Firebase to sync users'
                      }
                      icon={<Users className="h-4 w-4 text-jade" />}
                    />
                    <KpiCard
                      label="Active Sakinah Plus"
                      value={String(data.kpis.activeSubscribers)}
                      sub={`$${data.kpis.mrrUsd.toFixed(2)}/mo MRR (${data.kpis.monthlySubscribers}M / ${data.kpis.yearlySubscribers}Y)`}
                      icon={<Crown className="h-4 w-4 text-gold" />}
                    />
                    <KpiCard
                      label="Real Audio Streams"
                      value={(
                        data.kpis.quranSurahStreamsCount +
                        data.kpis.halalTracksCount
                      ).toLocaleString()}
                      sub={`${data.kpis.quranRecitersCount} Reciters • ${data.kpis.halalTracksCount} Halal (${data.kpis.totalHalalMinutes}m)`}
                      icon={<Music2 className="h-4 w-4 text-jade-soft" />}
                    />
                    <KpiCard
                      label="Live Endpoints Online"
                      value={`${data.kpis.healthyEndpoints} / ${data.kpis.totalEndpoints}`}
                      sub={`Checked ${new Date(data.checkedAt).toLocaleTimeString()}`}
                      icon={<Activity className="h-4 w-4 text-gold-soft" />}
                    />
                  </div>

                  <AnalyticsCharts
                    healthChecks={data.healthChecks}
                    playlists={data.playlists}
                    recitersByCountry={data.recitersByCountry}
                    halalByArtist={data.halalByArtist}
                    totalReciters={data.kpis.quranRecitersCount}
                    totalHalalTracks={data.kpis.halalTracksCount}
                  />
                </div>
              )}

              {/* SUBSCRIPTIONS (100% REAL FIRESTORE ONLY) */}
              {tab === 'subscriptions' && (
                <div className="space-y-4">
                  {data.mode !== 'live-firebase' ? (
                    <EmptyFirebaseNotice
                      title="No Live Subscriptions Yet"
                      description="Showing zero fake rows. Once you connect FIREBASE_SERVICE_ACCOUNT_JSON in Vercel and activate your Google Play Console products (noorify_plus_monthly & noorify_plus_yearly), every verified subscriber from Firestore verifiedPlayPurchaseTokens will appear here automatically."
                      onOpenSetup={() => setTab('settings')}
                    />
                  ) : (
                    <>
                      <div className="flex flex-wrap items-center justify-between gap-3">
                        <div className="flex flex-1 flex-wrap items-center gap-2">
                          <div className="relative min-w-60 flex-1 sm:max-w-xs">
                            <Search className="pointer-events-none absolute top-2.5 left-3 h-4 w-4 text-ink-dim" />
                            <input
                              value={subQuery}
                              onChange={(e) => setSubQuery(e.target.value)}
                              placeholder="Search email, plan, token hash..."
                              className="w-full rounded-xl border border-border bg-surface py-2 pr-3 pl-9 text-sm text-ink outline-none focus:border-jade"
                            />
                          </div>
                          <select
                            value={subStatusFilter}
                            onChange={(e) => setSubStatusFilter(e.target.value)}
                            className="rounded-xl border border-border bg-surface px-3 py-2 text-xs font-semibold text-ink outline-none"
                          >
                            <option value="all">All Statuses</option>
                            <option value="SUBSCRIPTION_STATE_ACTIVE">Active</option>
                            <option value="SUBSCRIPTION_STATE_IN_GRACE_PERIOD">
                              Grace Period
                            </option>
                            <option value="SUBSCRIPTION_STATE_CANCELED">Canceled</option>
                            <option value="SUBSCRIPTION_STATE_EXPIRED">Expired</option>
                          </select>
                        </div>
                        {data.subscriptions.length > 0 && (
                          <button
                            type="button"
                            onClick={exportSubscriptionsCsv}
                            className="inline-flex items-center gap-1.5 rounded-xl border border-border bg-surface px-3.5 py-2 text-xs font-semibold text-ink hover:bg-elevated"
                          >
                            <Download className="h-3.5 w-3.5 text-jade" />
                            Export CSV
                          </button>
                        )}
                      </div>

                      <div className="overflow-x-auto rounded-2xl border border-border bg-surface">
                        <table className="w-full text-left text-sm">
                          <thead className="border-b border-border text-xs uppercase text-ink-dim">
                            <tr>
                              <th className="px-4 py-3">Subscriber</th>
                              <th className="px-4 py-3">Plan</th>
                              <th className="px-4 py-3">Status</th>
                              <th className="px-4 py-3">Validated</th>
                              <th className="px-4 py-3">Token Hash</th>
                              <th className="px-4 py-3 text-right">Actions</th>
                            </tr>
                          </thead>
                          <tbody className="divide-y divide-border/70">
                            {filteredSubs.map((s) => {
                              const badge = STATUS_LABELS[s.status];
                              const isActive =
                                s.status === 'SUBSCRIPTION_STATE_ACTIVE' ||
                                s.status === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD';
                              return (
                                <tr
                                  key={s.id}
                                  className="transition hover:bg-elevated/40"
                                >
                                  <td className="px-4 py-3">
                                    <div className="font-semibold text-ink">
                                      {s.displayName}
                                    </div>
                                    <div className="text-xs text-ink-muted">
                                      {s.email}
                                    </div>
                                  </td>
                                  <td className="px-4 py-3">
                                    <span className="font-semibold text-ink">
                                      {s.productId === 'noorify_plus_yearly'
                                        ? 'Annual'
                                        : 'Monthly'}
                                    </span>
                                    <div className="text-xs text-ink-muted">
                                      ${s.priceUsd} • {s.store}
                                    </div>
                                  </td>
                                  <td className="px-4 py-3">
                                    <span
                                      className={`inline-flex rounded-full border px-2.5 py-0.5 text-xs font-bold ${badge.cls}`}
                                    >
                                      {badge.label}
                                    </span>
                                  </td>
                                  <td className="px-4 py-3 text-xs text-ink-muted">
                                    {s.lastValidatedAt}
                                  </td>
                                  <td className="px-4 py-3">
                                    <button
                                      type="button"
                                      onClick={() =>
                                        copyValue('Token hash', s.tokenHash)
                                      }
                                      className="inline-flex items-center gap-1 rounded-lg bg-elevated px-2 py-1 font-mono text-[11px] text-ink-muted hover:text-ink"
                                    >
                                      {s.tokenHash.slice(0, 12)}…
                                      <Copy className="h-3 w-3" />
                                    </button>
                                  </td>
                                  <td className="px-4 py-3 text-right">
                                    <div className="inline-flex items-center gap-1.5">
                                      {isActive ? (
                                        <button
                                          type="button"
                                          onClick={() =>
                                            void handleSubscriptionStatus(
                                              s.id,
                                              'SUBSCRIPTION_STATE_CANCELED',
                                            )
                                          }
                                          className="rounded-lg border border-danger/30 bg-danger/10 px-2.5 py-1 text-xs font-semibold text-danger hover:bg-danger/20"
                                        >
                                          Revoke
                                        </button>
                                      ) : (
                                        <button
                                          type="button"
                                          onClick={() =>
                                            void handleSubscriptionStatus(
                                              s.id,
                                              'SUBSCRIPTION_STATE_ACTIVE',
                                            )
                                          }
                                          className="rounded-lg border border-jade/30 bg-jade/10 px-2.5 py-1 text-xs font-semibold text-jade hover:bg-jade/20"
                                        >
                                          Reactivate
                                        </button>
                                      )}
                                      <button
                                        type="button"
                                        onClick={() => void handleDeleteSubscription(s.id)}
                                        className="rounded-lg border border-border p-1.5 text-ink-muted hover:border-danger/40 hover:text-danger"
                                        title="Delete subscription record"
                                      >
                                        <Trash2 className="h-3.5 w-3.5" />
                                      </button>
                                    </div>
                                  </td>
                                </tr>
                              );
                            })}
                            {filteredSubs.length === 0 && (
                              <tr>
                                <td
                                  colSpan={6}
                                  className="px-4 py-10 text-center text-sm text-ink-muted"
                                >
                                  0 verified subscriptions in Firestore yet.
                                </td>
                              </tr>
                            )}
                          </tbody>
                        </table>
                      </div>
                    </>
                  )}
                </div>
              )}

              {/* ACCOUNTS (100% REAL FIREBASE AUTH ONLY) */}
              {tab === 'accounts' && (
                <div className="space-y-4">
                  {data.mode !== 'live-firebase' ? (
                    <EmptyFirebaseNotice
                      title="No Live User Accounts Connected Yet"
                      description="Showing zero fake users. Add your Firebase Admin Service Account JSON in Vercel to view, suspend, grant Plus, or permanently delete real Sakinah accounts."
                      onOpenSetup={() => setTab('settings')}
                    />
                  ) : (
                    <>
                      <div className="flex flex-wrap items-center gap-2">
                        <div className="relative min-w-60 flex-1 sm:max-w-xs">
                          <Search className="pointer-events-none absolute top-2.5 left-3 h-4 w-4 text-ink-dim" />
                          <input
                            value={userQuery}
                            onChange={(e) => setUserQuery(e.target.value)}
                            placeholder="Search name or email..."
                            className="w-full rounded-xl border border-border bg-surface py-2 pr-3 pl-9 text-sm text-ink outline-none focus:border-jade"
                          />
                        </div>
                        {[
                          { id: 'all', label: 'All' },
                          { id: 'plus', label: 'Sakinah Plus' },
                          { id: 'free', label: 'Free' },
                          { id: 'suspended', label: 'Suspended' },
                        ].map((f) => (
                          <button
                            key={f.id}
                            type="button"
                            onClick={() => setUserFilter(f.id)}
                            className={`rounded-xl border px-3 py-1.5 text-xs font-semibold transition ${
                              userFilter === f.id
                                ? 'border-jade bg-jade/15 text-jade'
                                : 'border-border bg-surface text-ink-muted hover:text-ink'
                            }`}
                          >
                            {f.label}
                          </button>
                        ))}
                      </div>

                      <div className="overflow-x-auto rounded-2xl border border-border bg-surface">
                        <table className="w-full text-left text-sm">
                          <thead className="border-b border-border text-xs uppercase text-ink-dim">
                            <tr>
                              <th className="px-4 py-3">Account</th>
                              <th className="px-4 py-3">Provider</th>
                              <th className="px-4 py-3">Plan</th>
                              <th className="px-4 py-3">Joined</th>
                              <th className="px-4 py-3">Status</th>
                              <th className="px-4 py-3 text-right">Actions</th>
                            </tr>
                          </thead>
                          <tbody className="divide-y divide-border/70">
                            {filteredAccounts.map((u) => (
                              <tr
                                key={u.uid}
                                className="transition hover:bg-elevated/40"
                              >
                                <td className="px-4 py-3">
                                  <div className="flex items-center gap-2.5">
                                    {u.photoUrl ? (
                                      <img
                                        src={u.photoUrl}
                                        alt={u.displayName}
                                        className="h-8 w-8 shrink-0 rounded-full border border-border object-cover"
                                        referrerPolicy="no-referrer"
                                      />
                                    ) : (
                                      <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full border border-border bg-elevated text-xs font-bold text-jade">
                                        {(u.displayName || u.email).slice(0, 1).toUpperCase()}
                                      </div>
                                    )}
                                    <div>
                                      <div className="font-semibold text-ink">
                                        {u.displayName}
                                      </div>
                                      <div className="text-xs text-ink-muted">
                                        {u.email}
                                      </div>
                                    </div>
                                  </div>
                                </td>
                                <td className="px-4 py-3 text-xs capitalize text-ink-muted">
                                  {u.provider}
                                </td>
                                <td className="px-4 py-3">
                                  {u.plan === 'free' ? (
                                    <span className="text-xs text-ink-muted">
                                      Free
                                    </span>
                                  ) : (
                                    <span className="inline-flex items-center gap-1 rounded-full border border-gold/30 bg-gold/15 px-2 py-0.5 text-xs font-bold text-gold-soft">
                                      <Crown className="h-3 w-3" />
                                      {u.plan === 'noorify_plus_yearly'
                                        ? 'Yearly'
                                        : 'Monthly'}
                                    </span>
                                  )}
                                </td>
                                <td className="px-4 py-3 text-xs text-ink-muted">
                                  {u.joinedAt}
                                </td>
                                <td className="px-4 py-3">
                                  <span
                                    className={`inline-flex rounded-full border px-2.5 py-0.5 text-xs font-bold ${
                                      u.status === 'active'
                                        ? 'border-jade/30 bg-jade/15 text-jade'
                                        : 'border-danger/30 bg-danger/15 text-danger'
                                    }`}
                                  >
                                    {u.status}
                                  </span>
                                </td>
                                <td className="px-4 py-3 text-right">
                                  <div className="inline-flex items-center gap-1.5">
                                    {u.plan === 'free' && (
                                      <button
                                        type="button"
                                        onClick={() => {
                                          setGrantEmail(u.email);
                                          setShowGrantModal(true);
                                        }}
                                        className="rounded-lg border border-gold/30 bg-gold/10 px-2 py-1 text-xs font-semibold text-gold-soft hover:bg-gold/20"
                                      >
                                        + Plus
                                      </button>
                                    )}
                                    {u.status === 'suspended' ? (
                                      <button
                                        type="button"
                                        onClick={() =>
                                          void handleAccountAction(u.uid, 'activate')
                                        }
                                        className="rounded-lg border border-jade/30 p-1.5 text-jade hover:bg-jade/15"
                                        title="Reactivate"
                                      >
                                        <UserCheck className="h-3.5 w-3.5" />
                                      </button>
                                    ) : (
                                      <button
                                        type="button"
                                        onClick={() =>
                                          void handleAccountAction(u.uid, 'suspend')
                                        }
                                        className="rounded-lg border border-border p-1.5 text-ink-muted hover:text-gold-soft"
                                        title="Suspend"
                                      >
                                        <UserX className="h-3.5 w-3.5" />
                                      </button>
                                    )}
                                    <button
                                      type="button"
                                      onClick={() =>
                                        void handleAccountAction(u.uid, 'delete')
                                      }
                                      className="rounded-lg border border-danger/30 p-1.5 text-danger hover:bg-danger/15"
                                      title="Delete permanently"
                                    >
                                      <Trash2 className="h-3.5 w-3.5" />
                                    </button>
                                  </div>
                                </td>
                              </tr>
                            ))}
                            {filteredAccounts.length === 0 && (
                              <tr>
                                <td
                                  colSpan={6}
                                  className="px-4 py-10 text-center text-sm text-ink-muted"
                                >
                                  0 registered Firebase users yet.
                                </td>
                              </tr>
                            )}
                          </tbody>
                        </table>
                      </div>
                    </>
                  )}
                </div>
              )}

              {/* REAL APP AUDIO CATALOG */}
              {tab === 'catalog' && (
                <div className="space-y-4">
                  <div className="flex flex-wrap items-center justify-between gap-3">
                    <div className="inline-flex rounded-xl border border-border bg-surface p-1 text-xs font-semibold">
                      {[
                        { id: 'reciters', label: `Reciters (${data.reciters.length})` },
                        { id: 'playlists', label: `Playlists (${data.playlists.length})` },
                        { id: 'halal', label: `Halal Tracks (${data.halalTracks.length})` },
                      ].map((v) => (
                        <button
                          key={v.id}
                          type="button"
                          onClick={() =>
                            setCatalogView(v.id as 'reciters' | 'playlists' | 'halal')
                          }
                          className={`rounded-lg px-3 py-1.5 transition ${
                            catalogView === v.id
                              ? 'bg-jade text-obsidian'
                              : 'text-ink-muted hover:text-ink'
                          }`}
                        >
                          {v.label}
                        </button>
                      ))}
                    </div>
                    <div className="relative min-w-56">
                      <Search className="pointer-events-none absolute top-2.5 left-3 h-4 w-4 text-ink-dim" />
                      <input
                        value={catalogQuery}
                        onChange={(e) => setCatalogQuery(e.target.value)}
                        placeholder="Filter catalog..."
                        className="w-full rounded-xl border border-border bg-surface py-2 pr-3 pl-9 text-sm text-ink outline-none focus:border-jade"
                      />
                    </div>
                  </div>

                  {catalogView === 'reciters' && (
                    <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
                      {data.reciters
                        .filter(
                          (r) =>
                            !cq ||
                            r.name.toLowerCase().includes(cq) ||
                            r.country.toLowerCase().includes(cq),
                        )
                        .map((r) => (
                          <div
                            key={r.id}
                            className="rounded-2xl border border-border bg-surface p-4"
                          >
                            <div className="flex items-start justify-between gap-2">
                              <div>
                                <div className="font-bold text-ink">{r.name}</div>
                                <div className="text-xs text-ink-muted">
                                  {r.country} • {r.style}
                                </div>
                              </div>
                              <span className="text-sm font-bold text-gold-soft">
                                {r.arabicName}
                              </span>
                            </div>
                            <div className="mt-2 flex items-center justify-between text-xs text-ink-dim">
                              <span>{r.surahTotal} Surahs</span>
                              <button
                                type="button"
                                onClick={() => copyValue('CDN URL', r.serverUrl)}
                                className="inline-flex items-center gap-1 font-mono text-[11px] text-jade hover:underline"
                              >
                                cdn.mp3quran.net <Copy className="h-3 w-3" />
                              </button>
                            </div>
                          </div>
                        ))}
                    </div>
                  )}

                  {catalogView === 'playlists' && (
                    <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
                      {data.playlists
                        .filter(
                          (p) =>
                            !cq ||
                            p.title.toLowerCase().includes(cq) ||
                            p.subtitle.toLowerCase().includes(cq),
                        )
                        .map((p) => (
                          <div
                            key={p.id}
                            className="flex items-center justify-between rounded-2xl border border-border bg-surface p-4"
                          >
                            <div className="min-w-0 pr-3">
                              <div className="truncate font-bold text-ink">
                                {p.title}
                              </div>
                              <div className="truncate text-xs text-ink-muted">
                                {p.subtitle}
                              </div>
                            </div>
                            <span
                              className={`shrink-0 rounded-full border px-2.5 py-0.5 text-xs font-bold ${
                                p.kind === 'quran'
                                  ? 'border-jade/30 bg-jade/15 text-jade'
                                  : 'border-gold/30 bg-gold/15 text-gold-soft'
                              }`}
                            >
                              {p.tracksCount} tracks
                            </span>
                          </div>
                        ))}
                    </div>
                  )}

                  {catalogView === 'halal' && (
                    <div className="overflow-x-auto rounded-2xl border border-border bg-surface">
                      <table className="w-full text-left text-sm">
                        <thead className="border-b border-border text-xs uppercase text-ink-dim">
                          <tr>
                            <th className="px-4 py-3">Track</th>
                            <th className="px-4 py-3">Artist</th>
                            <th className="px-4 py-3">Duration</th>
                            <th className="px-4 py-3 text-right">Stream</th>
                          </tr>
                        </thead>
                        <tbody className="divide-y divide-border/70">
                          {data.halalTracks
                            .filter(
                              (t) =>
                                !cq ||
                                t.title.toLowerCase().includes(cq) ||
                                t.artist.toLowerCase().includes(cq),
                            )
                            .map((t) => (
                              <tr key={t.id} className="hover:bg-elevated/40">
                                <td className="px-4 py-3">
                                  <div className="font-semibold text-ink">
                                    {t.title}
                                  </div>
                                  {t.arabicTitle && (
                                    <div className="text-xs text-gold-soft">
                                      {t.arabicTitle}
                                    </div>
                                  )}
                                </td>
                                <td className="px-4 py-3 text-xs text-ink-muted">
                                  {t.artist}
                                </td>
                                <td className="px-4 py-3 font-mono text-xs text-ink-muted">
                                  {fmtDuration(t.durationSeconds)}
                                </td>
                                <td className="px-4 py-3 text-right">
                                  <a
                                    href={t.streamUrl}
                                    target="_blank"
                                    rel="noreferrer"
                                    className="inline-flex items-center gap-1 text-xs font-semibold text-jade hover:underline"
                                  >
                                    Open <ExternalLink className="h-3 w-3" />
                                  </a>
                                </td>
                              </tr>
                            ))}
                        </tbody>
                      </table>
                    </div>
                  )}
                </div>
              )}

              {/* REAL MONETIZATION & BILLING CONFIG */}
              {tab === 'monetization' && (
                <div className="grid grid-cols-1 gap-5 lg:grid-cols-2">
                  <div className="space-y-2.5 rounded-2xl border border-border bg-surface p-5">
                    <h3 className="text-base font-bold text-ink">
                      Real AdMob &amp; Google Play Config
                    </h3>
                    <IdRow
                      label="App Display Name / Package"
                      value={`${data.monetization.appName} (${data.monetization.packageName})`}
                      onCopy={() =>
                        copyValue('Package ID', data.monetization.packageName)
                      }
                    />
                    <IdRow
                      label="Play Console Developer"
                      value={`${data.monetization.playDeveloperAccount} • ID ${data.monetization.playDeveloperId}`}
                      onCopy={() =>
                        copyValue('Developer ID', data.monetization.playDeveloperId)
                      }
                    />
                    <IdRow
                      label="AdMob App ID"
                      value={data.monetization.admobAppId}
                      onCopy={() =>
                        copyValue('AdMob App ID', data.monetization.admobAppId)
                      }
                    />
                    <IdRow
                      label="Interstitial Ad Unit"
                      value={data.monetization.interstitialUnitId}
                      onCopy={() =>
                        copyValue(
                          'Interstitial ID',
                          data.monetization.interstitialUnitId,
                        )
                      }
                    />
                    <IdRow
                      label="Rewarded Ad Unit"
                      value={data.monetization.rewardedUnitId}
                      onCopy={() =>
                        copyValue('Rewarded ID', data.monetization.rewardedUnitId)
                      }
                    />
                    <IdRow
                      label="Play Subscription SKUs"
                      value={`${data.monetization.monthlyProductId} ($${data.monetization.monthlyPriceUsd}) • ${data.monetization.yearlyProductId} ($${data.monetization.yearlyPriceUsd})`}
                      onCopy={() =>
                        copyValue(
                          'Play SKUs',
                          `${data.monetization.monthlyProductId}, ${data.monetization.yearlyProductId}`,
                        )
                      }
                    />
                  </div>

                  <div className="space-y-5">
                    <div className="space-y-2.5 rounded-2xl border border-border bg-surface p-5">
                      <h3 className="text-base font-bold text-ink">
                        OAuth &amp; Ad Cadence (from App Code)
                      </h3>
                      <IdRow
                        label="Android OAuth Client ID"
                        value={data.monetization.androidOAuthClientId}
                        onCopy={() =>
                          copyValue(
                            'Android OAuth ID',
                            data.monetization.androidOAuthClientId,
                          )
                        }
                      />
                      <IdRow
                        label="Web OAuth Client ID"
                        value={data.monetization.webOAuthClientId}
                        onCopy={() =>
                          copyValue(
                            'Web OAuth ID',
                            data.monetization.webOAuthClientId,
                          )
                        }
                      />
                      <div className="rounded-xl border border-border bg-elevated/60 px-3.5 py-2.5 text-xs text-ink-muted">
                        Free-tier ad rule: after <strong className="text-ink">1 long track</strong> (&ge; {data.monetization.longTrackThresholdMinutes} min) or every <strong className="text-ink">{data.monetization.shortTracksPerAd} short tracks</strong>. Plus subscribers see zero ads.
                      </div>
                    </div>

                    <div className="rounded-2xl border border-border bg-surface p-5">
                      <h3 className="text-sm font-bold text-ink">Live Consoles &amp; Legal</h3>
                      <div className="mt-3 grid grid-cols-1 gap-2 sm:grid-cols-2">
                        {[
                          { label: 'Google Play Console', href: 'https://play.google.com/console' },
                          { label: 'Google AdMob', href: 'https://admob.google.com' },
                          { label: 'Privacy Policy (GitHub)', href: data.monetization.privacyPolicyUrl },
                          { label: 'Delete Account (GitHub)', href: data.monetization.deleteAccountUrl },
                          { label: 'Legal Portal (Vercel)', href: data.monetization.vercelLegalUrl },
                        ].map((link) => (
                          <a
                            key={link.label}
                            href={link.href}
                            target="_blank"
                            rel="noreferrer"
                            className="flex items-center justify-between rounded-xl border border-border bg-elevated/70 px-3.5 py-2.5 text-xs font-semibold text-ink hover:border-jade/50 hover:text-jade"
                          >
                            {link.label}
                            <ExternalLink className="h-3.5 w-3.5" />
                          </a>
                        ))}
                      </div>
                    </div>
                  </div>
                </div>
              )}

              {/* FIREBASE & VERCEL SETUP */}
              {tab === 'settings' && (
                <div className="grid grid-cols-1 gap-5 lg:grid-cols-2">
                  <div className="space-y-3 rounded-2xl border border-border bg-surface p-5">
                    <h3 className="text-base font-bold text-ink">
                      Live Connection Status
                    </h3>
                    <StatusCheck
                      ok={data.passwordProtected}
                      title="Admin Password Protection"
                      desc={
                        data.passwordProtected
                          ? 'ADMIN_PASSWORD active with HMAC HttpOnly sessions.'
                          : 'Set ADMIN_PASSWORD & ADMIN_SESSION_SECRET in Vercel.'
                      }
                    />
                    <StatusCheck
                      ok={data.mode === 'live-firebase'}
                      title="Firebase Auth & Firestore"
                      desc={
                        data.mode === 'live-firebase'
                          ? `Connected — reading ${data.kpis.registeredUsers} accounts & ${data.subscriptions.length} subscriptions.`
                          : data.firebaseError
                            ? `Error: ${data.firebaseError}`
                            : 'Add FIREBASE_SERVICE_ACCOUNT_JSON in Vercel to load live users & Play subscriptions.'
                      }
                    />
                    <StatusCheck
                      ok={data.kpis.healthyEndpoints === data.kpis.totalEndpoints}
                      title="Public Legal & Audio CDNs"
                      desc={`${data.kpis.healthyEndpoints}/${data.kpis.totalEndpoints} live endpoints returned HTTP 2xx/3xx.`}
                    />
                  </div>

                  <div className="rounded-2xl border border-border bg-surface p-5">
                    <div className="flex items-center justify-between">
                      <h3 className="text-base font-bold text-ink">
                        Vercel Environment Variables
                      </h3>
                      <button
                        type="button"
                        onClick={() =>
                          copyValue(
                            'Env template',
                            `ADMIN_EMAIL=${data.ownerEmail}\nADMIN_PASSWORD=your-strong-password\nADMIN_SESSION_SECRET=your-32-char-random-secret\nFIREBASE_SERVICE_ACCOUNT_JSON={"type":"service_account",...}`,
                          )
                        }
                        className="inline-flex items-center gap-1 text-xs font-semibold text-jade hover:underline"
                      >
                        <Copy className="h-3.5 w-3.5" />
                        Copy
                      </button>
                    </div>
                    <pre className="mt-3 overflow-x-auto rounded-xl border border-border bg-obsidian p-4 font-mono text-xs text-ink-muted">
{`ADMIN_EMAIL=${data.ownerEmail}
ADMIN_PASSWORD=<strong-password-8+chars>
ADMIN_SESSION_SECRET=<32-char-random-hex>
FIREBASE_SERVICE_ACCOUNT_JSON=<single-line-json>`}
                    </pre>
                  </div>
                </div>
              )}
            </>
          )}
        </div>
      </main>

      {/* Grant Plus Modal */}
      {showGrantModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4 backdrop-blur-sm">
          <div className="w-full max-w-md rounded-2xl border border-border bg-surface p-6 shadow-2xl">
            <div className="mb-4 flex items-center justify-between">
              <h3 className="text-base font-extrabold text-ink">
                Grant Sakinah Plus (Live Firestore)
              </h3>
              <button
                type="button"
                onClick={() => setShowGrantModal(false)}
                className="rounded-lg p-1 text-ink-muted hover:text-ink"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <form onSubmit={handleGrantSubscription} className="space-y-4">
              <input
                type="email"
                required
                value={grantEmail}
                onChange={(e) => setGrantEmail(e.target.value)}
                placeholder="user@gmail.com"
                className="w-full rounded-xl border border-border bg-elevated px-3.5 py-2.5 text-sm text-ink outline-none focus:border-jade"
              />
              <select
                value={grantPlan}
                onChange={(e) => setGrantPlan(e.target.value as SubscriptionPlan)}
                className="w-full rounded-xl border border-border bg-elevated px-3.5 py-2.5 text-sm text-ink outline-none"
              >
                <option value="noorify_plus_yearly">
                  Annual — noorify_plus_yearly ($24.99/yr)
                </option>
                <option value="noorify_plus_monthly">
                  Monthly — noorify_plus_monthly ($2.99/mo)
                </option>
              </select>
              {(() => {
                const normalized = grantEmail.trim().toLowerCase();
                const existing = normalized
                  ? data?.subscriptions.find(
                      (s) =>
                        s.email.toLowerCase() === normalized &&
                        (s.status === 'SUBSCRIPTION_STATE_ACTIVE' ||
                          s.status === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'),
                    )
                  : undefined;
                if (!existing) return null;
                const samePlan = existing.productId === grantPlan;
                return (
                  <div
                    className={`rounded-xl border px-3 py-2 text-xs ${
                      samePlan
                        ? 'border-danger/40 bg-danger/10 text-danger'
                        : 'border-gold/40 bg-gold/10 text-gold-soft'
                    }`}
                  >
                    {samePlan
                      ? 'This account already has this exact active plan (duplicates are blocked).'
                      : 'This account already has an active plan — submitting will switch it to the selected plan without creating a duplicate.'}
                  </div>
                );
              })()}
              <button
                type="submit"
                disabled={
                  grantSubmitting ||
                  Boolean(
                    grantEmail.trim() &&
                      data?.subscriptions.some(
                        (s) =>
                          s.email.toLowerCase() === grantEmail.trim().toLowerCase() &&
                          s.productId === grantPlan &&
                          (s.status === 'SUBSCRIPTION_STATE_ACTIVE' ||
                            s.status === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'),
                      ),
                  )
                }
                className="w-full rounded-xl bg-gold py-2.5 text-sm font-extrabold text-obsidian hover:bg-gold-soft disabled:cursor-not-allowed disabled:opacity-50"
              >
                {grantSubmitting ? 'Activating...' : 'Activate Sakinah Plus'}
              </button>
            </form>
          </div>
        </div>
      )}

      {toast && (
        <div className="fixed right-5 bottom-5 z-50 rounded-xl border border-jade/40 bg-elevated px-4 py-2.5 text-xs font-semibold text-ink shadow-xl">
          {toast}
        </div>
      )}
    </div>
  );
}

function EmptyFirebaseNotice({
  title,
  description,
  onOpenSetup,
}: {
  title: string;
  description: string;
  onOpenSetup: () => void;
}) {
  return (
    <div className="flex flex-col items-center rounded-2xl border border-border bg-surface px-6 py-12 text-center">
      <div className="rounded-2xl border border-gold/30 bg-gold/10 p-3.5 text-gold">
        <Database className="h-6 w-6" />
      </div>
      <h3 className="mt-4 text-base font-extrabold text-ink">{title}</h3>
      <p className="mt-2 max-w-lg text-xs leading-relaxed text-ink-muted">
        {description}
      </p>
      <button
        type="button"
        onClick={onOpenSetup}
        className="mt-5 rounded-xl bg-jade px-4 py-2 text-xs font-extrabold text-obsidian hover:bg-jade-soft"
      >
        Open Firebase Setup →
      </button>
    </div>
  );
}

function KpiCard({
  label,
  value,
  sub,
  icon,
}: {
  label: string;
  value: string;
  sub: string;
  icon: React.ReactNode;
}) {
  return (
    <div className="rounded-2xl border border-border bg-surface p-5 transition hover:border-jade/35">
      <div className="flex items-center justify-between">
        <span className="text-xs font-semibold text-ink-muted">{label}</span>
        <div className="rounded-lg bg-elevated p-2">{icon}</div>
      </div>
      <div className="mt-3 text-2xl font-extrabold tracking-tight text-ink">
        {value}
      </div>
      <div className="mt-1 text-xs text-ink-muted">{sub}</div>
    </div>
  );
}

function IdRow({
  label,
  value,
  onCopy,
}: {
  label: string;
  value: string;
  onCopy: () => void;
}) {
  return (
    <div className="flex items-center justify-between rounded-xl border border-border bg-elevated/60 px-3.5 py-2.5">
      <div className="min-w-0 pr-3">
        <div className="text-[11px] font-semibold text-ink-dim">{label}</div>
        <div className="truncate font-mono text-xs text-ink">{value}</div>
      </div>
      <button
        type="button"
        onClick={onCopy}
        className="shrink-0 rounded-lg p-1.5 text-jade hover:bg-surface"
        title={`Copy ${label}`}
      >
        <Copy className="h-3.5 w-3.5" />
      </button>
    </div>
  );
}

function StatusCheck({
  ok,
  title,
  desc,
}: {
  ok: boolean;
  title: string;
  desc: string;
}) {
  return (
    <div className="flex items-start gap-3 rounded-xl border border-border bg-elevated/50 p-3.5">
      {ok ? (
        <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-jade" />
      ) : (
        <ShieldAlert className="mt-0.5 h-4 w-4 shrink-0 text-gold" />
      )}
      <div>
        <div className="text-sm font-bold text-ink">{title}</div>
        <div className="text-xs text-ink-muted">{desc}</div>
      </div>
    </div>
  );
}
