'use client';

import { useState } from 'react';
import type { DailyMetricPoint } from '@/lib/types';

interface Props {
  metrics: DailyMetricPoint[];
  monthlySubscribers: number;
  yearlySubscribers: number;
  topCountries: Array<{ country: string; sharePct: number; users: number }>;
}

export function AnalyticsCharts({
  metrics,
  monthlySubscribers,
  yearlySubscribers,
  topCountries,
}: Props) {
  const [chartView, setChartView] = useState<'streams' | 'revenue'>('streams');
  const [hoveredIdx, setHoveredIdx] = useState<number | null>(metrics.length - 1);

  const width = 680;
  const height = 220;
  const padX = 24;
  const padY = 20;
  const plotW = width - padX * 2;
  const plotH = height - padY * 2;

  const seriesA = metrics.map((m) =>
    chartView === 'streams' ? m.quranStreams : m.subscriptionRevUsd,
  );
  const seriesB = metrics.map((m) =>
    chartView === 'streams' ? m.halalStreams : m.admobRevUsd,
  );
  const maxVal = Math.max(...seriesA, ...seriesB, 1) * 1.15;

  const toCoords = (vals: number[]) =>
    vals.map((v, idx) => {
      const x =
        padX + (metrics.length > 1 ? (idx / (metrics.length - 1)) * plotW : 0);
      const y = padY + plotH - (v / maxVal) * plotH;
      return { x, y };
    });

  const coordsA = toCoords(seriesA);
  const coordsB = toCoords(seriesB);

  const buildLine = (pts: Array<{ x: number; y: number }>) =>
    pts.map((p, i) => `${i === 0 ? 'M' : 'L'} ${p.x.toFixed(1)} ${p.y.toFixed(1)}`).join(' ');

  const buildArea = (pts: Array<{ x: number; y: number }>) => {
    if (pts.length === 0) return '';
    const line = buildLine(pts);
    const last = pts[pts.length - 1]!;
    const first = pts[0]!;
    return `${line} L ${last.x.toFixed(1)} ${(padY + plotH).toFixed(1)} L ${first.x.toFixed(1)} ${(padY + plotH).toFixed(1)} Z`;
  };

  const activeIndex = hoveredIdx ?? metrics.length - 1;
  const activePoint = metrics[activeIndex];
  const totalSubs = Math.max(monthlySubscribers + yearlySubscribers, 1);
  const yearlyRatio = (yearlySubscribers / totalSubs) * 100;

  return (
    <div className="grid grid-cols-1 gap-4 xl:grid-cols-3">
      {/* Main interactive 14-day trend chart */}
      <div className="rounded-2xl border border-border bg-surface p-5 xl:col-span-2">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
          <div>
            <h3 className="text-base font-bold text-ink">
              {chartView === 'streams'
                ? 'Daily Streams (14 Days)'
                : 'Daily Revenue Breakdown (14 Days)'}
            </h3>
            <p className="text-xs text-ink-muted">
              {activePoint
                ? chartView === 'streams'
                  ? `${activePoint.label}: ${activePoint.quranStreams.toLocaleString()} Quran • ${activePoint.halalStreams.toLocaleString()} Halal`
                  : `${activePoint.label}: $${activePoint.subscriptionRevUsd.toFixed(2)} Plus • $${activePoint.admobRevUsd.toFixed(2)} AdMob`
                : 'Hover any point to inspect'}
            </p>
          </div>
          <div className="inline-flex rounded-xl border border-border bg-obsidian p-1 text-xs font-semibold">
            <button
              type="button"
              onClick={() => setChartView('streams')}
              className={`rounded-lg px-3 py-1.5 transition ${
                chartView === 'streams'
                  ? 'bg-jade text-obsidian'
                  : 'text-ink-muted hover:text-ink'
              }`}
            >
              Streams
            </button>
            <button
              type="button"
              onClick={() => setChartView('revenue')}
              className={`rounded-lg px-3 py-1.5 transition ${
                chartView === 'revenue'
                  ? 'bg-gold text-obsidian'
                  : 'text-ink-muted hover:text-ink'
              }`}
            >
              Revenue
            </button>
          </div>
        </div>

        <div className="relative w-full overflow-hidden">
          <svg
            viewBox={`0 0 ${width} ${height}`}
            className="h-56 w-full select-none"
            role="img"
            aria-label="Sakinah 14-day analytics chart"
          >
            <defs>
              <linearGradient id="gradJade" x1="0" y1="0" x2="0" y2="1">
                <stop offset="0%" stopColor="#22c58b" stopOpacity="0.34" />
                <stop offset="100%" stopColor="#22c58b" stopOpacity="0.01" />
              </linearGradient>
              <linearGradient id="gradGold" x1="0" y1="0" x2="0" y2="1">
                <stop offset="0%" stopColor="#e2c275" stopOpacity="0.28" />
                <stop offset="100%" stopColor="#e2c275" stopOpacity="0.01" />
              </linearGradient>
            </defs>

            {/* Subtle horizontal guide lines */}
            {[0, 0.25, 0.5, 0.75, 1].map((t) => {
              const y = padY + plotH * t;
              return (
                <line
                  key={t}
                  x1={padX}
                  x2={width - padX}
                  y1={y}
                  y2={y}
                  stroke="#1d2b26"
                  strokeDasharray="3 4"
                  strokeWidth="1"
                />
              );
            })}

            <path d={buildArea(coordsA)} fill="url(#gradJade)" />
            <path d={buildArea(coordsB)} fill="url(#gradGold)" />
            <path
              d={buildLine(coordsA)}
              fill="none"
              stroke="#22c58b"
              strokeWidth="2.5"
              strokeLinecap="round"
            />
            <path
              d={buildLine(coordsB)}
              fill="none"
              stroke="#e2c275"
              strokeWidth="2.2"
              strokeLinecap="round"
            />

            {/* Hover crosshair & interactive columns */}
            {coordsA.map((ptA, idx) => {
              const ptB = coordsB[idx]!;
              const isHot = idx === activeIndex;
              const colW = plotW / Math.max(metrics.length - 1, 1);
              return (
                <g key={metrics[idx]!.date}>
                  {isHot && (
                    <line
                      x1={ptA.x}
                      x2={ptA.x}
                      y1={padY}
                      y2={padY + plotH}
                      stroke="#ffffff26"
                      strokeWidth="1"
                    />
                  )}
                  <circle
                    cx={ptA.x}
                    cy={ptA.y}
                    r={isHot ? 5 : 2.5}
                    fill="#22c58b"
                    stroke="#070b0a"
                    strokeWidth="1.5"
                  />
                  <circle
                    cx={ptB.x}
                    cy={ptB.y}
                    r={isHot ? 4.5 : 2.2}
                    fill="#e2c275"
                    stroke="#070b0a"
                    strokeWidth="1.5"
                  />
                  <rect
                    x={ptA.x - colW / 2}
                    y={0}
                    width={colW}
                    height={height}
                    fill="transparent"
                    className="cursor-pointer"
                    onMouseEnter={() => setHoveredIdx(idx)}
                    onClick={() => setHoveredIdx(idx)}
                  />
                </g>
              );
            })}
          </svg>
        </div>

        <div className="mt-2 flex flex-wrap items-center justify-between gap-2 text-xs text-ink-muted">
          <div className="flex items-center gap-4">
            <span className="inline-flex items-center gap-1.5">
              <span className="h-2.5 w-2.5 rounded-full bg-jade" />
              {chartView === 'streams' ? 'Quran Recitations' : 'Sakinah Plus'}
            </span>
            <span className="inline-flex items-center gap-1.5">
              <span className="h-2.5 w-2.5 rounded-full bg-gold" />
              {chartView === 'streams' ? 'Halal Music & Nasheeds' : 'Google AdMob'}
            </span>
          </div>
          <div className="flex items-center gap-3 text-[11px] text-ink-dim">
            <span>{metrics[0]?.label}</span>
            <span>→</span>
            <span>{metrics[metrics.length - 1]?.label}</span>
          </div>
        </div>
      </div>

      {/* Right column: Plan mix + Audience geo */}
      <div className="flex flex-col gap-4">
        <div className="rounded-2xl border border-border bg-surface p-5">
          <h3 className="text-sm font-bold text-ink">Plus Plan Split</h3>
          <div className="mt-4 flex items-center gap-5">
            <div
              className="relative h-24 w-24 shrink-0 rounded-full"
              style={{
                background: `conic-gradient(#e2c275 0% ${yearlyRatio}%, #22c58b ${yearlyRatio}% 100%)`,
              }}
            >
              <div className="absolute inset-3 flex flex-col items-center justify-center rounded-full bg-surface">
                <span className="text-base font-extrabold text-ink">
                  {monthlySubscribers + yearlySubscribers}
                </span>
                <span className="text-[10px] text-ink-muted">Active</span>
              </div>
            </div>
            <div className="space-y-2 text-xs">
              <div className="flex items-center gap-2">
                <span className="h-2.5 w-2.5 rounded-full bg-gold" />
                <span className="text-ink-muted">Annual ($24.99/yr)</span>
                <span className="font-bold text-ink">{yearlySubscribers}</span>
              </div>
              <div className="flex items-center gap-2">
                <span className="h-2.5 w-2.5 rounded-full bg-jade" />
                <span className="text-ink-muted">Monthly ($2.99/mo)</span>
                <span className="font-bold text-ink">{monthlySubscribers}</span>
              </div>
            </div>
          </div>
        </div>

        <div className="flex-1 rounded-2xl border border-border bg-surface p-5">
          <h3 className="text-sm font-bold text-ink">Top Regions</h3>
          <div className="mt-3 space-y-2.5">
            {topCountries.slice(0, 5).map((c) => (
              <div key={c.country} className="space-y-1">
                <div className="flex justify-between text-xs">
                  <span className="font-medium text-ink">{c.country}</span>
                  <span className="text-ink-muted">
                    {c.sharePct}% ({c.users})
                  </span>
                </div>
                <div className="h-1.5 overflow-hidden rounded-full bg-elevated">
                  <div
                    className="h-full rounded-full bg-gradient-to-r from-jade to-gold"
                    style={{ width: `${c.sharePct}%` }}
                  />
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
