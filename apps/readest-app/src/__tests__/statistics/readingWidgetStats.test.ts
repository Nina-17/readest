// @vitest-environment node
import { describe, it, expect, vi, afterEach } from 'vitest';
import { NodeDatabaseService } from '@/services/database/nodeDatabaseService';
import { migrate } from '@/services/database/migrate';
import { getMigrations } from '@/services/database/migrations';
import { StatisticsDb } from '@/services/statistics/statisticsDb';
import type { AppService } from '@/types/system';
import {
  getRecentDailySeconds,
  loadRecentDailySeconds,
  trackStatsWrite,
} from '@/services/widget/readingWidgetStats';

// vitest.config.mts runs every test in Asia/Tokyo, so local days are not UTC days.
const unix = (local: string) => Math.floor(new Date(local).getTime() / 1000);
const quarter = (local: string, seconds: number) => ({
  quarter: Math.floor(unix(local) / 900),
  seconds,
});
const now = new Date('2026-12-18T15:00:00');
const appService = {} as AppService;

const openStats = async () => {
  const db = await NodeDatabaseService.open(':memory:');
  await migrate(db, getMigrations('statistics'));
  const stats = StatisticsDb.from(db);
  vi.spyOn(StatisticsDb, 'open').mockResolvedValue(stats);
  return stats;
};

afterEach(() => vi.restoreAllMocks());

describe('getRecentDailySeconds', () => {
  it('lists the last seven local days, oldest first, with 0 for days not read', () => {
    const days = getRecentDailySeconds(
      [
        quarter('2026-12-10T12:00:00', 999), // eight days ago: left out
        quarter('2026-12-12T08:00:00', 600),
        quarter('2026-12-18T09:00:00', 120),
        quarter('2026-12-18T09:15:00', 60),
      ],
      now,
    );
    expect(days).toEqual([
      { date: '2026-12-12', seconds: 600 },
      { date: '2026-12-13', seconds: 0 },
      { date: '2026-12-14', seconds: 0 },
      { date: '2026-12-15', seconds: 0 },
      { date: '2026-12-16', seconds: 0 },
      { date: '2026-12-17', seconds: 0 },
      { date: '2026-12-18', seconds: 180 },
    ]);
  });

  it('puts reading just after local midnight on the new day', () => {
    const days = getRecentDailySeconds(
      [quarter('2026-12-17T23:45:00', 300), quarter('2026-12-18T00:00:00', 200)],
      now,
    );
    expect(days.slice(-2)).toEqual([
      { date: '2026-12-17', seconds: 300 },
      { date: '2026-12-18', seconds: 200 },
    ]);
  });
});

describe('loadRecentDailySeconds', () => {
  it('reads the days from statistics.db', async () => {
    const stats = await openStats();
    const book = await stats.upsertBook({ bookMd5: 'a', title: 'A', authors: '' });
    await stats.insertPageEvent(book, {
      page: 1,
      startTime: unix('2026-12-18T10:00:00'),
      duration: 240,
      totalPages: 100,
    });
    const days = await loadRecentDailySeconds(appService, now);
    expect(days?.at(-1)).toEqual({ date: '2026-12-18', seconds: 240 });
  });

  it('waits for a stats write still in flight before reading', async () => {
    const stats = await openStats();
    const book = await stats.upsertBook({ bookMd5: 'a', title: 'A', authors: '' });
    // The tracker's flush on hide and the widget publish start together.
    trackStatsWrite(
      new Promise<void>((resolve) => setTimeout(resolve, 20)).then(() =>
        stats.insertPageEvent(book, {
          page: 1,
          startTime: unix('2026-12-18T10:00:00'),
          duration: 90,
          totalPages: 100,
        }),
      ),
    );
    const days = await loadRecentDailySeconds(appService, now);
    expect(days?.at(-1)).toEqual({ date: '2026-12-18', seconds: 90 });
  });

  it('gives undefined when the database cannot be opened', async () => {
    vi.spyOn(StatisticsDb, 'open').mockRejectedValue(new Error('no db'));
    vi.spyOn(console, 'warn').mockImplementation(() => {});
    expect(await loadRecentDailySeconds(appService, now)).toBeUndefined();
  });
});
