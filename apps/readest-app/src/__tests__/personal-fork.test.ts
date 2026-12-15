// @vitest-environment node
// Personal fork (Nina-17/readest): official account and cloud entry points are
// hidden when SELF_HOSTED is on. See docs/design/2026-12-15-personal-fork.md.
import { afterEach, describe, expect, it, vi } from 'vitest';

import { getBookContextMenuItemIds } from '@/app/library/utils/libraryUtils';
import { isTTSCacheAllowed } from '@/utils/access';
import { hideOfficialServices } from '@/utils/personal';
import { Book } from '@/types/book';

const book: Book = {
  hash: 'hash-1',
  format: 'EPUB',
  title: 'Test Book',
  author: 'Test Author',
  createdAt: 0,
  updatedAt: 0,
  downloadedAt: 1,
};

afterEach(() => vi.unstubAllEnvs());

describe('personal fork switch', () => {
  it('hides official services only when self-hosted', () => {
    vi.stubEnv('SELF_HOSTED', 'true');
    expect(hideOfficialServices()).toBe(true);
    vi.stubEnv('SELF_HOSTED', '');
    vi.stubEnv('NEXT_PUBLIC_SELF_HOSTED', '');
    expect(hideOfficialServices()).toBe(false);
  });

  it('drops Share Book from the book context menu when self-hosted', () => {
    vi.stubEnv('SELF_HOSTED', 'true');
    expect(getBookContextMenuItemIds(book)).not.toContain('share');
    vi.stubEnv('SELF_HOSTED', '');
    vi.stubEnv('NEXT_PUBLIC_SELF_HOSTED', '');
    expect(getBookContextMenuItemIds(book)).toContain('share');
  });

  it('allows offline TTS audio for a free plan when self-hosted', () => {
    vi.stubEnv('SELF_HOSTED', 'true');
    expect(isTTSCacheAllowed('free', false)).toBe(true);
  });
});
