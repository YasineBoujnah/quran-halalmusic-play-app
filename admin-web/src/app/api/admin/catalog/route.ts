import { NextRequest, NextResponse } from 'next/server';
import { getActiveSession } from '@/lib/auth';
import {
  addCatalogItem,
  updateCatalogItem,
  updateMonetizationSettings,
} from '@/lib/data-store';
import type { CatalogItemRecord } from '@/lib/types';

export async function POST(req: NextRequest) {
  const session = await getActiveSession();
  if (!session.authenticated) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }

  const body = (await req.json()) as {
    title?: string;
    arabicTitle?: string;
    kind?: CatalogItemRecord['kind'];
    tracksCount?: number;
  };
  const validKinds = new Set(['reciter', 'quran_playlist', 'halal_playlist']);
  if (
    !body.title?.trim() ||
    !body.kind ||
    !validKinds.has(body.kind)
  ) {
    return NextResponse.json(
      { error: 'Valid title and kind are required.' },
      { status: 400 },
    );
  }

  const item = addCatalogItem({
    title: body.title,
    arabicTitle: body.arabicTitle,
    kind: body.kind,
    tracksCount: Number(body.tracksCount ?? 10),
  });
  return NextResponse.json({ ok: true, item });
}

export async function PATCH(req: NextRequest) {
  const session = await getActiveSession();
  if (!session.authenticated) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }

  const body = (await req.json()) as {
    id?: string;
    featured?: boolean;
    active?: boolean;
    longTrackThresholdMinutes?: number;
    shortTracksPerAd?: number;
  };

  if (
    typeof body.longTrackThresholdMinutes === 'number' ||
    typeof body.shortTracksPerAd === 'number'
  ) {
    const monetization = updateMonetizationSettings({
      longTrackThresholdMinutes: body.longTrackThresholdMinutes,
      shortTracksPerAd: body.shortTracksPerAd,
    });
    return NextResponse.json({ ok: true, monetization });
  }

  if (!body.id) {
    return NextResponse.json({ error: 'Missing catalog item id.' }, { status: 400 });
  }
  const updated = updateCatalogItem({
    id: body.id,
    featured: body.featured,
    active: body.active,
  });
  if (!updated) {
    return NextResponse.json({ error: 'Catalog item not found.' }, { status: 404 });
  }
  return NextResponse.json({ ok: true, item: updated });
}
