import type { AppService } from '@/types/system';
import { StatisticsDb } from '@/services/statistics/statisticsDb';
import { getDailySeconds, toDateKey } from '@/services/statistics/readingStats';

/**
 * Personal fork (Nina-17/readest): seconds read on each recent local day, for
 * the iOS reading-goal widget. See docs/design/2026-12-18-ios-reading-widget.md.
 */
export type DailySeconds = { date: string; seconds: number };

/** The last `days` local days up to `now`, oldest first; 0 for a day not read. */
export const getRecentDailySeconds = (
  quarters: { quarter: number; seconds: number }[],
  now: Date,
  days = 7,
): DailySeconds[] => {
  const daily = getDailySeconds(quarters);
  return Array.from({ length: days }, (_, i) => {
    const day = new Date(now);
    day.setDate(day.getDate() - (days - 1 - i));
    const date = toDateKey(day);
    return { date, seconds: daily.get(date) ?? 0 };
  });
};

const pendingWrites = new Set<Promise<unknown>>();

/**
 * The reader flushes its stats when the app is hidden, at the same moment the
 * widget snapshot is published; the snapshot waits for that write.
 */
export const trackStatsWrite = (write: Promise<unknown>): void => {
  const settled = write.catch(() => {});
  pendingWrites.add(settled);
  void settled.then(() => pendingWrites.delete(settled));
};

/** Reads statistics.db; undefined when it can't, so the book snapshot still goes out. */
export const loadRecentDailySeconds = async (
  appService: AppService,
  now = new Date(),
): Promise<DailySeconds[] | undefined> => {
  try {
    await Promise.all(pendingWrites);
    const db = await StatisticsDb.open(appService);
    return getRecentDailySeconds(await db.getQuarterHourDurations(), now);
  } catch (err) {
    console.warn('Failed to read reading stats for the widget', err);
    return undefined;
  }
};
