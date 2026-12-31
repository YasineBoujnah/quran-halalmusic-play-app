import { NextResponse } from 'next/server';
import { getActiveSession } from '@/lib/auth';
import {
  REAL_HALAL_TRACKS,
  REAL_PLAYLISTS,
  REAL_RECITERS,
} from '@/lib/real-catalog';

export async function GET() {
  const session = await getActiveSession();
  if (!session.authenticated) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }
  return NextResponse.json({
    reciters: REAL_RECITERS,
    playlists: REAL_PLAYLISTS,
    halalTracks: REAL_HALAL_TRACKS,
  });
}
