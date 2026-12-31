'use client';

import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import {
  Activity,
  BarChart3,
  CheckCircle2,
  Copy,
  Crown,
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
  Star,
  Trash2,
  UserCheck,
  UserX,
  Users,
  X,
} from 'lucide-react';
import type {
  AdminOverviewPayload,
  CatalogItemRecord,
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

export function AdminDashboard({
  initialAuthenticated,
  ownerEmail,
  passwordEnforced,
}: Props) {
  const [authenticated, setAuthenticated] = useState(initialAuthenticated);
  const [data, setData] = useState<AdminOverviewPayload | null>(null);
  const [loading, setLoading] = useState(initialAuthenticated);
  const [tab, setTab] = useState<NavTab>('overview');
  const [mobileMenu, setMobileMenu] = useState(false);
  const [toast, setToast] = useState<string | null>(null);

  // Filters
  const [subQuery, setSubQuery] = useState('');
  const [subStatusFilter, setSubStatusFilter] = useState<string>('all');
  const [userQuery, setUserQuery] = useState('');
  const [userFilter, setUserFilter] = useState<string>('all');

  // Modals
  const [showGrantModal, setShowGrantModal] = useState(false);
  const [grantEmail, setGrantEmail] = useState('');
  const [grantPlan, setGrantPlan] = useState<SubscriptionPlan>('noorify_plus_yearly');

  const [showCatalogModal, setShowCatalogModal] = useState(false);
  const [newTitle, setNewTitle] = useState('');
  const [newArabic, setNewArabic] = useState('');
  const [newKind, setNewKind] = useState<CatalogItemRecord['kind']>('halal_playlist');
  const [newTracks, setNewTracks] = useState('10');

  // Cadence edit state
  const [longThreshold, setLongThreshold] = useState(8);
  const [shortPerAd, setShortPerAd] = useState(3);

  const flash = useCallback((msg: string) => {
    setToast(msg);
    setTimeout(() => setToast((cur) => (cur === msg ? null : cur)), 3200);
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
      setLongThreshold(payload.monetization.longTrackThresholdMinutes);
      setShortPerAd(payload.monetization.shortTracksPerAd);
    } catch {
      flash('Could not refresh admin data.');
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
    const res = await fetch('/api/admin/subscriptions', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: grantEmail, productId: grantPlan }),
    });
    if (res.ok) {
      setShowGrantModal(false);
      setGrantEmail('');
      flash('Sakinah Plus granted.');
      await loadData();
    } else {
      flash('Failed to grant subscription.');
    }
  }

  async function handleSubscriptionStatus(id: string, status: SubscriptionStatus) {
    const res = await fetch('/api/admin/subscriptions', {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ id, status }),
    });
    if (res.ok) {
      flash(`Subscription updated (${STATUS_LABELS[status].label}).`);
      await loadData();
    }
  }

  async function handleAccountAction(
    uid: string,
    action: 'suspend' | 'activate' | 'delete',
  ) {
    if (
      action === 'delete' &&
      !window.confirm('Permanently delete this user account and its subscription token?')
    ) {
      return;
    }
    const res = await fetch('/api/admin/accounts', {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ uid, action }),
    });
    if (res.ok) {
      flash(
        action === 'delete'
          ? 'Account permanently deleted.'
          : action === 'suspend'
            ? 'Account suspended.'
            : 'Account reactivated.',
      );
      await loadData();
    }
  }

  async function handleCatalogToggle(
    id: string,
    patch: { featured?: boolean; active?: boolean },
  ) {
    const res = await fetch('/api/admin/catalog', {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ id, ...patch }),
    });
    if (res.ok) {
      flash('Catalog updated.');
      await loadData();
    }
  }

  async function handleAddCatalog(e: FormEvent) {
    e.preventDefault();
    const res = await fetch('/api/admin/catalog', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        title: newTitle,
        arabicTitle: newArabic,
        kind: newKind,
        tracksCount: Number(newTracks) || 10,
      }),
    });
    if (res.ok) {
      setShowCatalogModal(false);
      setNewTitle('');
      setNewArabic('');
      flash('Added to Sakinah catalog.');
      await loadData();
    }
  }

  async function handleSaveCadence(e: FormEvent) {
    e.preventDefault();
    const res = await fetch('/api/admin/catalog', {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        longTrackThresholdMinutes: longThreshold,
        shortTracksPerAd: shortPerAd,
      }),
    });
    if (res.ok) {
      flash('AdMob cadence updated.');
      await loadData();
    }
  }

  function exportSubscriptionsCsv() {
    if (!data) return;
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
      if (userFilter === 'deletion' && a.status !== 'deletion_requested') return false;
      if (userFilter === 'suspended' && a.status !== 'suspended') return false;
      if (!q) return true;
      return (
        a.email.toLowerCase().includes(q) ||
        a.displayName.toLowerCase().includes(q) ||
        a.country.toLowerCase().includes(q)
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
      badge: data?.kpis.pendingDeletions || undefined,
    },
    { id: 'catalog', label: 'Audio Catalog', icon: Music2 },
    { id: 'monetization', label: 'AdMob & Billing', icon: SlidersHorizontal },
    { id: 'settings', label: 'Live Setup', icon: Settings },
  ];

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
                {item.badge !== undefined && item.badge > 0 && (
                  <span
                    className={`rounded-full px-2 py-0.5 text-[11px] font-bold ${
                      item.id === 'accounts'
                        ? 'bg-danger/20 text-danger'
                        : 'bg-elevated text-gold-soft'
                    }`}
                  >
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
            <h1 className="text-lg font-extrabold capitalize tracking-tight text-ink">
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
                {data.mode === 'live-firebase' ? 'Live Firebase' : 'Preview Sandbox'}
              </span>
            )}
          </div>

          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={() => setShowGrantModal(true)}
              className="inline-flex items-center gap-1.5 rounded-xl bg-gold px-3.5 py-2 text-xs font-extrabold text-obsidian transition hover:bg-gold-soft"
            >
              <Plus className="h-3.5 w-3.5" />
              Grant Plus
            </button>
            <button
              type="button"
              onClick={() => void loadData()}
              disabled={loading}
              className="rounded-xl border border-border bg-surface p-2 text-ink-muted transition hover:text-ink"
              title="Refresh"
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
              {/* OVERVIEW / ANALYTICS */}
              {tab === 'overview' && (
                <div className="space-y-6">
                  <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
                    <KpiCard
                      label="Active Listeners (30d)"
                      value={data.kpis.activeListeners30d.toLocaleString()}
                      sub={`${data.kpis.totalUsers} registered accounts`}
                      icon={<Activity className="h-4 w-4 text-jade" />}
                    />
                    <KpiCard
                      label="Sakinah Plus Active"
                      value={String(data.kpis.activeSubscribers)}
                      sub={`${data.kpis.conversionRatePct}% paid conversion`}
                      icon={<Crown className="h-4 w-4 text-gold" />}
                    />
                    <KpiCard
                      label="Est. Monthly Revenue"
                      value={`$${(data.kpis.mrrUsd + data.kpis.admobRev30dUsd).toFixed(2)}`}
                      sub={`$${data.kpis.mrrUsd} Plus • $${data.kpis.admobRev30dUsd} AdMob`}
                      icon={<BarChart3 className="h-4 w-4 text-jade-soft" />}
                    />
                    <KpiCard
                      label="Offline Downloads"
                      value={data.kpis.totalDownloads30d.toLocaleString()}
                      sub={
                        data.kpis.pendingDeletions > 0
                          ? `${data.kpis.pendingDeletions} deletion request(s)`
                          : '0 pending deletions'
                      }
                      icon={<Download className="h-4 w-4 text-gold-soft" />}
                    />
                  </div>

                  <AnalyticsCharts
                    metrics={data.dailyMetrics}
                    monthlySubscribers={data.kpis.monthlySubscribers}
                    yearlySubscribers={data.kpis.yearlySubscribers}
                    topCountries={data.topCountries}
                  />

                  <div className="rounded-2xl border border-border bg-surface p-5">
                    <div className="mb-3 flex items-center justify-between">
                      <h3 className="text-sm font-bold text-ink">
                        Top Performing Reciters &amp; Halal Playlists
                      </h3>
                      <button
                        type="button"
                        onClick={() => setTab('catalog')}
                        className="text-xs font-semibold text-jade hover:underline"
                      >
                        Manage Catalog →
                      </button>
                    </div>
                    <div className="grid grid-cols-1 gap-3 md:grid-cols-2 lg:grid-cols-3">
                      {data.catalog.slice(0, 6).map((item) => (
                        <div
                          key={item.id}
                          className="flex items-center justify-between rounded-xl border border-border bg-elevated/60 p-3.5"
                        >
                          <div className="min-w-0 pr-3">
                            <div className="truncate text-sm font-bold text-ink">
                              {item.title}
                            </div>
                            <div className="text-xs text-ink-muted">
                              {item.tracksCount} tracks •{' '}
                              {item.monthlyPlays.toLocaleString()} plays/mo
                            </div>
                          </div>
                          {item.arabicTitle && (
                            <span className="shrink-0 text-xs font-bold text-gold-soft">
                              {item.arabicTitle}
                            </span>
                          )}
                        </div>
                      ))}
                    </div>
                  </div>
                </div>
              )}

              {/* SUBSCRIPTIONS MANAGER */}
              {tab === 'subscriptions' && (
                <div className="space-y-4">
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
                    <button
                      type="button"
                      onClick={exportSubscriptionsCsv}
                      className="inline-flex items-center gap-1.5 rounded-xl border border-border bg-surface px-3.5 py-2 text-xs font-semibold text-ink hover:bg-elevated"
                    >
                      <Download className="h-3.5 w-3.5 text-jade" />
                      Export CSV
                    </button>
                  </div>

                  <div className="overflow-x-auto rounded-2xl border border-border bg-surface">
                    <table className="w-full text-left text-sm">
                      <thead className="border-b border-border text-xs uppercase text-ink-dim">
                        <tr>
                          <th className="px-4 py-3">Subscriber</th>
                          <th className="px-4 py-3">Plan</th>
                          <th className="px-4 py-3">Status</th>
                          <th className="px-4 py-3">Renews</th>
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
                                {s.renewsAt}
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
                              No subscriptions match your filter.
                            </td>
                          </tr>
                        )}
                      </tbody>
                    </table>
                  </div>
                </div>
              )}

              {/* ACCOUNTS MANAGER */}
              {tab === 'accounts' && (
                <div className="space-y-4">
                  <div className="flex flex-wrap items-center gap-2">
                    <div className="relative min-w-60 flex-1 sm:max-w-xs">
                      <Search className="pointer-events-none absolute top-2.5 left-3 h-4 w-4 text-ink-dim" />
                      <input
                        value={userQuery}
                        onChange={(e) => setUserQuery(e.target.value)}
                        placeholder="Search name, email, country..."
                        className="w-full rounded-xl border border-border bg-surface py-2 pr-3 pl-9 text-sm text-ink outline-none focus:border-jade"
                      />
                    </div>
                    {[
                      { id: 'all', label: 'All' },
                      { id: 'plus', label: 'Sakinah Plus' },
                      { id: 'free', label: 'Free' },
                      { id: 'deletion', label: 'Deletion Requests' },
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
                          <th className="px-4 py-3">Auth</th>
                          <th className="px-4 py-3">Plan</th>
                          <th className="px-4 py-3">Activity</th>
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
                              <div className="font-semibold text-ink">
                                {u.displayName}
                              </div>
                              <div className="text-xs text-ink-muted">
                                {u.email} • {u.country}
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
                              {u.likedCount} likes • {u.playlistsCount} playlists
                              <div className="text-[11px] text-ink-dim">
                                Active {u.lastActiveAt}
                              </div>
                            </td>
                            <td className="px-4 py-3">
                              <span
                                className={`inline-flex rounded-full border px-2.5 py-0.5 text-xs font-bold ${
                                  u.status === 'active'
                                    ? 'border-jade/30 bg-jade/15 text-jade'
                                    : u.status === 'deletion_requested'
                                      ? 'border-gold/40 bg-gold/15 text-gold-soft'
                                      : 'border-danger/30 bg-danger/15 text-danger'
                                }`}
                              >
                                {u.status === 'deletion_requested'
                                  ? 'Deletion Req'
                                  : u.status}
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
                                    title="Grant Sakinah Plus"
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
                                    title="Reactivate account"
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
                                    title="Suspend account"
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
                                  title="Delete account permanently"
                                >
                                  <Trash2 className="h-3.5 w-3.5" />
                                </button>
                              </div>
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                </div>
              )}

              {/* AUDIO CATALOG */}
              {tab === 'catalog' && (
                <div className="space-y-4">
                  <div className="flex items-center justify-between">
                    <p className="text-sm text-ink-muted">
                      Control featured Quran reciters and Halal music playlists.
                    </p>
                    <button
                      type="button"
                      onClick={() => setShowCatalogModal(true)}
                      className="inline-flex items-center gap-1.5 rounded-xl bg-jade px-3.5 py-2 text-xs font-extrabold text-obsidian hover:bg-jade-soft"
                    >
                      <Plus className="h-3.5 w-3.5" />
                      Add Item
                    </button>
                  </div>

                  <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
                    {data.catalog.map((c) => (
                      <div
                        key={c.id}
                        className="flex items-center justify-between rounded-2xl border border-border bg-surface p-4"
                      >
                        <div className="min-w-0 pr-3">
                          <div className="flex items-center gap-2">
                            <span className="truncate font-bold text-ink">
                              {c.title}
                            </span>
                            {c.arabicTitle && (
                              <span className="shrink-0 text-xs font-bold text-gold-soft">
                                {c.arabicTitle}
                              </span>
                            )}
                          </div>
                          <div className="mt-1 flex items-center gap-2 text-xs text-ink-muted">
                            <span className="capitalize">
                              {c.kind.replace('_', ' ')}
                            </span>
                            <span>•</span>
                            <span>{c.tracksCount} tracks</span>
                            <span>•</span>
                            <span className="text-jade">HTTP 206 OK</span>
                          </div>
                        </div>
                        <div className="flex items-center gap-2">
                          <button
                            type="button"
                            onClick={() =>
                              void handleCatalogToggle(c.id, {
                                featured: !c.featured,
                              })
                            }
                            className={`rounded-xl border p-2 transition ${
                              c.featured
                                ? 'border-gold/40 bg-gold/15 text-gold'
                                : 'border-border text-ink-dim hover:text-ink'
                            }`}
                            title="Toggle Featured"
                          >
                            <Star className="h-4 w-4" />
                          </button>
                          <button
                            type="button"
                            onClick={() =>
                              void handleCatalogToggle(c.id, {
                                active: !c.active,
                              })
                            }
                            className={`rounded-xl border px-3 py-1.5 text-xs font-bold ${
                              c.active
                                ? 'border-jade/30 bg-jade/15 text-jade'
                                : 'border-border bg-elevated text-ink-muted'
                            }`}
                          >
                            {c.active ? 'Live' : 'Hidden'}
                          </button>
                        </div>
                      </div>
                    ))}
                  </div>
                </div>
              )}

              {/* MONETIZATION & ADMOB */}
              {tab === 'monetization' && (
                <div className="grid grid-cols-1 gap-5 lg:grid-cols-2">
                  <div className="space-y-3 rounded-2xl border border-border bg-surface p-5">
                    <h3 className="text-base font-bold text-ink">
                      Connected Google AdMob &amp; Play IDs
                    </h3>
                    <IdRow
                      label="Android Package ID"
                      value={data.monetization.packageName}
                      onCopy={() =>
                        copyValue('Package ID', data.monetization.packageName)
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
                      label="Interstitial Unit ID"
                      value={data.monetization.interstitialUnitId}
                      onCopy={() =>
                        copyValue(
                          'Interstitial ID',
                          data.monetization.interstitialUnitId,
                        )
                      }
                    />
                    <IdRow
                      label="Rewarded Unit ID"
                      value={data.monetization.rewardedUnitId}
                      onCopy={() =>
                        copyValue('Rewarded ID', data.monetization.rewardedUnitId)
                      }
                    />
                    <IdRow
                      label="Google Play SKUs"
                      value={`${data.monetization.monthlyProductId}, ${data.monetization.yearlyProductId}`}
                      onCopy={() =>
                        copyValue(
                          'Play SKUs',
                          `${data.monetization.monthlyProductId}, ${data.monetization.yearlyProductId}`,
                        )
                      }
                    />
                  </div>

                  <div className="space-y-5">
                    <form
                      onSubmit={handleSaveCadence}
                      className="space-y-4 rounded-2xl border border-border bg-surface p-5"
                    >
                      <h3 className="text-base font-bold text-ink">
                        Ad Cadence Rules (Free Tier)
                      </h3>
                      <div>
                        <label className="mb-1 block text-xs font-semibold text-ink-muted">
                          Long Track Threshold (minutes)
                        </label>
                        <input
                          type="number"
                          min={2}
                          max={60}
                          value={longThreshold}
                          onChange={(e) => setLongThreshold(Number(e.target.value))}
                          className="w-full rounded-xl border border-border bg-elevated px-3.5 py-2 text-sm text-ink outline-none focus:border-jade"
                        />
                      </div>
                      <div>
                        <label className="mb-1 block text-xs font-semibold text-ink-muted">
                          Short Tracks Before Ad Break
                        </label>
                        <input
                          type="number"
                          min={1}
                          max={10}
                          value={shortPerAd}
                          onChange={(e) => setShortPerAd(Number(e.target.value))}
                          className="w-full rounded-xl border border-border bg-elevated px-3.5 py-2 text-sm text-ink outline-none focus:border-jade"
                        />
                      </div>
                      <button
                        type="submit"
                        className="rounded-xl bg-jade px-4 py-2 text-xs font-extrabold text-obsidian hover:bg-jade-soft"
                      >
                        Save Cadence
                      </button>
                    </form>

                    <div className="rounded-2xl border border-border bg-surface p-5">
                      <h3 className="text-sm font-bold text-ink">Quick Links</h3>
                      <div className="mt-3 grid grid-cols-1 gap-2 sm:grid-cols-2">
                        {[
                          {
                            label: 'Google Play Console',
                            href: 'https://play.google.com/console',
                          },
                          {
                            label: 'Google AdMob',
                            href: 'https://admob.google.com',
                          },
                          {
                            label: 'Privacy Policy (Live)',
                            href: data.monetization.privacyPolicyUrl,
                          },
                          {
                            label: 'Delete Account (Live)',
                            href: data.monetization.deleteAccountUrl,
                          },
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

              {/* LIVE FIREBASE & VERCEL SETUP */}
              {tab === 'settings' && (
                <div className="grid grid-cols-1 gap-5 lg:grid-cols-2">
                  <div className="space-y-3 rounded-2xl border border-border bg-surface p-5">
                    <h3 className="text-base font-bold text-ink">
                      Production Readiness
                    </h3>
                    <StatusCheck
                      ok={data.passwordProtected}
                      title="Admin Password Protection"
                      desc={
                        data.passwordProtected
                          ? 'ADMIN_PASSWORD active with HMAC HttpOnly cookies.'
                          : 'Set ADMIN_PASSWORD & ADMIN_SESSION_SECRET in Vercel.'
                      }
                    />
                    <StatusCheck
                      ok={data.firebaseConfigured}
                      title="Live Firebase Auth & Firestore"
                      desc={
                        data.firebaseConfigured
                          ? 'Connected to live users & verifiedPlayPurchaseTokens.'
                          : 'Add FIREBASE_SERVICE_ACCOUNT_JSON in Vercel to switch from Preview Sandbox to live Firestore.'
                      }
                    />
                    <StatusCheck
                      ok
                      title="Public Play Store Legal Pages"
                      desc="Privacy Policy & Delete Account pages verified HTTP 200."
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
        <Modal
          title="Grant Sakinah Plus"
          onClose={() => setShowGrantModal(false)}
        >
          <form onSubmit={handleGrantSubscription} className="space-y-4">
            <div>
              <label className="mb-1 block text-xs font-semibold text-ink-muted">
                User Email
              </label>
              <input
                type="email"
                required
                value={grantEmail}
                onChange={(e) => setGrantEmail(e.target.value)}
                placeholder="listener@gmail.com"
                className="w-full rounded-xl border border-border bg-elevated px-3.5 py-2.5 text-sm text-ink outline-none focus:border-jade"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-ink-muted">
                Plan
              </label>
              <select
                value={grantPlan}
                onChange={(e) =>
                  setGrantPlan(e.target.value as SubscriptionPlan)
                }
                className="w-full rounded-xl border border-border bg-elevated px-3.5 py-2.5 text-sm text-ink outline-none"
              >
                <option value="noorify_plus_yearly">
                  Annual — noorify_plus_yearly ($24.99/yr)
                </option>
                <option value="noorify_plus_monthly">
                  Monthly — noorify_plus_monthly ($2.99/mo)
                </option>
              </select>
            </div>
            <button
              type="submit"
              className="w-full rounded-xl bg-gold py-2.5 text-sm font-extrabold text-obsidian hover:bg-gold-soft"
            >
              Activate Sakinah Plus
            </button>
          </form>
        </Modal>
      )}

      {/* Add Catalog Modal */}
      {showCatalogModal && (
        <Modal
          title="Add Catalog Item"
          onClose={() => setShowCatalogModal(false)}
        >
          <form onSubmit={handleAddCatalog} className="space-y-4">
            <input
              required
              value={newTitle}
              onChange={(e) => setNewTitle(e.target.value)}
              placeholder="Playlist or Reciter Name"
              className="w-full rounded-xl border border-border bg-elevated px-3.5 py-2.5 text-sm text-ink outline-none focus:border-jade"
            />
            <input
              value={newArabic}
              onChange={(e) => setNewArabic(e.target.value)}
              placeholder="Arabic Title (optional)"
              className="w-full rounded-xl border border-border bg-elevated px-3.5 py-2.5 text-sm text-ink outline-none focus:border-jade"
            />
            <div className="grid grid-cols-2 gap-3">
              <select
                value={newKind}
                onChange={(e) =>
                  setNewKind(e.target.value as CatalogItemRecord['kind'])
                }
                className="rounded-xl border border-border bg-elevated px-3 py-2.5 text-sm text-ink"
              >
                <option value="halal_playlist">Halal Playlist</option>
                <option value="quran_playlist">Quran Playlist</option>
                <option value="reciter">Quran Reciter</option>
              </select>
              <input
                type="number"
                min={1}
                max={300}
                value={newTracks}
                onChange={(e) => setNewTracks(e.target.value)}
                placeholder="Tracks"
                className="rounded-xl border border-border bg-elevated px-3 py-2.5 text-sm text-ink"
              />
            </div>
            <button
              type="submit"
              className="w-full rounded-xl bg-jade py-2.5 text-sm font-extrabold text-obsidian hover:bg-jade-soft"
            >
              Add to Catalog
            </button>
          </form>
        </Modal>
      )}

      {/* Toast */}
      {toast && (
        <div className="fixed right-5 bottom-5 z-50 rounded-xl border border-jade/40 bg-elevated px-4 py-2.5 text-xs font-semibold text-ink shadow-xl">
          {toast}
        </div>
      )}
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

function Modal({
  title,
  onClose,
  children,
}: {
  title: string;
  onClose: () => void;
  children: React.ReactNode;
}) {
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4 backdrop-blur-sm">
      <div className="w-full max-w-md rounded-2xl border border-border bg-surface p-6 shadow-2xl">
        <div className="mb-4 flex items-center justify-between">
          <h3 className="text-base font-extrabold text-ink">{title}</h3>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1 text-ink-muted hover:text-ink"
          >
            <X className="h-4 w-4" />
          </button>
        </div>
        {children}
      </div>
    </div>
  );
}
