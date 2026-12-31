'use client';

import type { LiveHealthCheck, PlaylistRecord } from '@/lib/types';

interface Props {
  healthChecks: LiveHealthCheck[];
  playlists: PlaylistRecord[];
  recitersByCountry: Array<{ country: string; count: number }>;
  halalByArtist: Array<{ artist: string; tracks: number }>;
  totalReciters: number;
  totalHalalTracks: number;
}

export function AnalyticsCharts({
  healthChecks,
  playlists,
  recitersByCountry,
  halalByArtist,
  totalReciters,
  totalHalalTracks,
}: Props) {
  const maxLatency = Math.max(...healthChecks.map((h) => h.latencyMs), 100);
  const maxPlaylistTracks = Math.max(...playlists.map((p) => p.tracksCount), 1);

  return (
    <div className="grid grid-cols-1 gap-4 xl:grid-cols-3">
      {/* Left 2 columns: Live Endpoint Health + Real Playlist Distribution */}
      <div className="space-y-4 xl:col-span-2">
        {/* Live server-side HTTP health checks */}
        <div className="rounded-2xl border border-border bg-surface p-5">
          <div className="mb-4 flex items-center justify-between">
            <div>
              <h3 className="text-base font-bold text-ink">
                Live Endpoint &amp; Audio CDN Health
              </h3>
              <p className="text-xs text-ink-muted">
                Real-time HTTP probe from Vercel to your legal pages &amp; audio streams
              </p>
            </div>
            <span className="rounded-full border border-jade/30 bg-jade/12 px-2.5 py-0.5 text-[11px] font-bold text-jade">
              Live Probe
            </span>
          </div>

          <div className="space-y-3">
            {healthChecks.map((check) => {
              const widthPct = Math.max(
                8,
                Math.min(100, Math.round((check.latencyMs / maxLatency) * 100)),
              );
              return (
                <div
                  key={check.name}
                  className="rounded-xl border border-border/80 bg-elevated/50 p-3"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2 text-xs">
                    <a
                      href={check.url}
                      target="_blank"
                      rel="noreferrer"
                      className="font-semibold text-ink hover:text-jade hover:underline"
                    >
                      {check.name}
                    </a>
                    <div className="flex items-center gap-2">
                      <span className="font-mono text-[11px] text-ink-muted">
                        {check.latencyMs} ms
                      </span>
                      <span
                        className={`rounded-full border px-2 py-0.5 text-[10px] font-bold ${
                          check.ok
                            ? 'border-jade/30 bg-jade/15 text-jade'
                            : 'border-danger/30 bg-danger/15 text-danger'
                        }`}
                      >
                        {check.status > 0 ? `HTTP ${check.status}` : 'TIMEOUT'}
                      </span>
                    </div>
                  </div>
                  <div className="mt-2 h-1.5 overflow-hidden rounded-full bg-obsidian">
                    <div
                      className={`h-full rounded-full ${
                        check.ok
                          ? 'bg-gradient-to-r from-jade to-gold'
                          : 'bg-danger'
                      }`}
                      style={{ width: `${widthPct}%` }}
                    />
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        {/* Real Curated Playlist Track Counts */}
        <div className="rounded-2xl border border-border bg-surface p-5">
          <div className="mb-3 flex items-center justify-between">
            <h3 className="text-sm font-bold text-ink">
              Curated Playlists Composition ({playlists.length} Playlists)
            </h3>
            <div className="flex items-center gap-3 text-[11px] text-ink-muted">
              <span className="inline-flex items-center gap-1">
                <span className="h-2 w-2 rounded-full bg-jade" /> Quran
              </span>
              <span className="inline-flex items-center gap-1">
                <span className="h-2 w-2 rounded-full bg-gold" /> Halal
              </span>
            </div>
          </div>
          <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
            {playlists.map((pl) => {
              const pct = Math.round((pl.tracksCount / maxPlaylistTracks) * 100);
              return (
                <div key={pl.id} className="space-y-1">
                  <div className="flex justify-between gap-2 text-xs">
                    <span className="truncate font-medium text-ink">
                      {pl.title}
                    </span>
                    <span className="shrink-0 font-mono text-ink-muted">
                      {pl.tracksCount} tracks
                    </span>
                  </div>
                  <div className="h-1.5 overflow-hidden rounded-full bg-elevated">
                    <div
                      className={`h-full rounded-full ${
                        pl.kind === 'quran' ? 'bg-jade' : 'bg-gold'
                      }`}
                      style={{ width: `${pct}%` }}
                    />
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      </div>

      {/* Right column: Real Reciter Countries + Real Halal Artists */}
      <div className="flex flex-col gap-4">
        <div className="rounded-2xl border border-border bg-surface p-5">
          <h3 className="text-sm font-bold text-ink">
            Quran Reciters by Origin ({totalReciters})
          </h3>
          <div className="mt-3 space-y-2.5">
            {recitersByCountry.map((row) => {
              const pct = Math.round((row.count / Math.max(totalReciters, 1)) * 100);
              return (
                <div key={row.country} className="space-y-1">
                  <div className="flex justify-between text-xs">
                    <span className="font-medium text-ink">{row.country}</span>
                    <span className="text-ink-muted">
                      {row.count} ({pct}%)
                    </span>
                  </div>
                  <div className="h-1.5 overflow-hidden rounded-full bg-elevated">
                    <div
                      className="h-full rounded-full bg-jade"
                      style={{ width: `${pct}%` }}
                    />
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        <div className="flex-1 rounded-2xl border border-border bg-surface p-5">
          <h3 className="text-sm font-bold text-ink">
            Halal Tracks by Artist ({totalHalalTracks})
          </h3>
          <div className="mt-3 space-y-2.5">
            {halalByArtist.slice(0, 7).map((row) => {
              const pct = Math.round(
                (row.tracks / Math.max(totalHalalTracks, 1)) * 100,
              );
              return (
                <div key={row.artist} className="space-y-1">
                  <div className="flex justify-between gap-2 text-xs">
                    <span className="truncate font-medium text-ink">
                      {row.artist}
                    </span>
                    <span className="shrink-0 text-ink-muted">
                      {row.tracks} track{row.tracks > 1 ? 's' : ''}
                    </span>
                  </div>
                  <div className="h-1.5 overflow-hidden rounded-full bg-elevated">
                    <div
                      className="h-full rounded-full bg-gold"
                      style={{ width: `${pct}%` }}
                    />
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      </div>
    </div>
  );
}
