// @vitest-environment node
// Personal fork: the iOS snapshot carries the reading-goal widget's daily seconds.
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { refreshBookshelfWidget } from '@/services/widget/bookshelfWidget';
import { updateBookshelfWidget } from '@/utils/bridge';
import type { AppService } from '@/types/system';

const days = [{ date: '2026-12-18', seconds: 120 }];

vi.mock('@/utils/bridge', () => ({
  updateBookshelfWidget: vi.fn().mockResolvedValue({ failed: 0 }),
  getBookshelfWidgetInstances: vi.fn().mockResolvedValue({ instances: [] }),
  setBookshelfWidgetCatalog: vi.fn().mockResolvedValue(undefined),
}));
vi.mock('@/services/widget/readingWidgetStats', () => ({
  loadRecentDailySeconds: vi.fn(async () => days),
}));
vi.mock('@/store/libraryStore', () => ({
  useLibraryStore: { getState: () => ({ library: [] }) },
}));
vi.mock('@/store/settingsStore', () => ({
  useSettingsStore: { getState: () => ({ settings: {} }) },
}));

const _ = (key: string) => key;
const appService = (isAndroidApp: boolean) =>
  ({
    isMobileApp: true,
    isAndroidApp,
    resolveFilePath: vi.fn().mockResolvedValue('/data/Books'),
  }) as unknown as AppService;

beforeEach(() => vi.mocked(updateBookshelfWidget).mockClear());

describe('refreshBookshelfWidget daily seconds', () => {
  it('iOS: sends the last days read with the snapshot', async () => {
    await refreshBookshelfWidget(appService(false), _);
    expect(vi.mocked(updateBookshelfWidget).mock.lastCall![0].dailySeconds).toEqual(days);
  });

  it('Android: sends none', async () => {
    const bridge = await import('@/utils/bridge');
    vi.mocked(bridge.getBookshelfWidgetInstances).mockResolvedValueOnce({
      instances: [{ appWidgetId: 7, shelfId: 'recent', gridRows: 1, gridColumns: 3 }],
    });
    await refreshBookshelfWidget(appService(true), _);
    expect(vi.mocked(updateBookshelfWidget).mock.lastCall![0]).not.toHaveProperty('dailySeconds');
  });
});
