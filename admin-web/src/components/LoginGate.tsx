'use client';

import { useState, type FormEvent } from 'react';
import { Lock, ShieldCheck, ArrowRight, Sparkles } from 'lucide-react';

interface Props {
  ownerEmail: string;
  passwordEnforced: boolean;
  onAuthenticated: () => void;
}

export function LoginGate({
  ownerEmail,
  passwordEnforced,
  onAuthenticated,
}: Props) {
  const [email, setEmail] = useState(ownerEmail);
  const [password, setPassword] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setLoading(true);
    setError(null);
    try {
      const res = await fetch('/api/auth/login', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email, password }),
      });
      const data = (await res.json()) as { ok?: boolean; error?: string };
      if (!res.ok || !data.ok) {
        setError(data.error ?? 'Sign-in failed.');
        return;
      }
      onAuthenticated();
    } catch {
      setError('Network error. Please try again.');
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="relative flex min-h-screen items-center justify-center overflow-hidden bg-obsidian px-4">
      <div className="pointer-events-none absolute -top-36 left-1/2 h-96 w-96 -translate-x-1/2 rounded-full bg-jade/12 blur-3xl" />
      <div className="relative w-full max-w-md rounded-3xl border border-border bg-surface/95 p-8 shadow-2xl backdrop-blur-xl">
        <div className="flex flex-col items-center text-center">
          <img
            src="/app-icon.png"
            alt="Sakinah"
            className="h-16 w-16 rounded-2xl border border-gold/40 shadow-lg"
          />
          <h1 className="mt-4 text-2xl font-extrabold tracking-tight text-ink">
            Sakinah Admin
          </h1>
          <p className="mt-1 text-sm text-ink-muted">
            Subscriptions, Accounts &amp; Analytics Control Center
          </p>
        </div>

        {!passwordEnforced && (
          <div className="mt-5 flex items-start gap-2.5 rounded-2xl border border-gold/35 bg-gold/10 p-3.5 text-xs text-gold-soft">
            <Sparkles className="mt-0.5 h-4 w-4 shrink-0 text-gold" />
            <span>
              <strong>Preview Mode active.</strong> Set{' '}
              <code className="rounded bg-obsidian/70 px-1 py-0.5 text-[11px]">
                ADMIN_PASSWORD
              </code>{' '}
              in Vercel Environment Variables to enforce password protection.
            </span>
          </div>
        )}

        <form onSubmit={handleSubmit} className="mt-6 space-y-4">
          <div>
            <label className="mb-1.5 block text-xs font-semibold text-ink-muted">
              Owner Email
            </label>
            <input
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="w-full rounded-xl border border-border bg-elevated px-3.5 py-2.5 text-sm text-ink outline-none transition focus:border-jade"
              placeholder="yassineboujnah567@gmail.com"
            />
          </div>

          {passwordEnforced && (
            <div>
              <label className="mb-1.5 block text-xs font-semibold text-ink-muted">
                Admin Password
              </label>
              <div className="relative">
                <Lock className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-ink-dim" />
                <input
                  type="password"
                  required
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  className="w-full rounded-xl border border-border bg-elevated py-2.5 pr-3.5 pl-10 text-sm text-ink outline-none transition focus:border-jade"
                  placeholder="••••••••••••"
                />
              </div>
            </div>
          )}

          {error && (
            <div className="rounded-xl border border-danger/40 bg-danger/10 px-3.5 py-2.5 text-xs text-danger">
              {error}
            </div>
          )}

          <button
            type="submit"
            disabled={loading}
            className="flex w-full items-center justify-center gap-2 rounded-xl bg-jade py-3 text-sm font-extrabold text-obsidian transition hover:bg-jade-soft disabled:opacity-60"
          >
            <span>
              {loading
                ? 'Opening...'
                : passwordEnforced
                  ? 'Sign In to Dashboard'
                  : 'Open Admin Dashboard'}
            </span>
            <ArrowRight className="h-4 w-4" />
          </button>
        </form>

        <div className="mt-6 flex items-center justify-center gap-1.5 text-[11px] text-ink-dim">
          <ShieldCheck className="h-3.5 w-3.5 text-jade" />
          <span>Signed HttpOnly session • com.noorify.app.quran_app</span>
        </div>
      </div>
    </div>
  );
}
