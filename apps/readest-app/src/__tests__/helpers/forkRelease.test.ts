// @vitest-environment node
// Personal fork: updates come from the fork's own GitHub releases.
// See docs/design/2026-12-15-personal-fork.md.
import { describe, expect, it, vi } from 'vitest';

import {
  FORK_LATEST_RELEASE_API,
  fetchForkRelease,
  isForkReleaseNewer,
  parseReleaseNotes,
  sideStoreInstallUrl,
} from '@/helpers/forkRelease';

const release = {
  tag_name: '0.12.26-21',
  html_url: 'https://github.com/Nina-17/readest/releases/tag/0.12.26-21',
  published_at: '2026-12-16T10:00:00Z',
  body: '## Release Highlights\n* Reading: faster\n- Sync: fonts\n\n**Full Changelog**: https://x',
  assets: [
    { name: 'Readest-0.12.26-21-macos-arm64.zip', browser_download_url: 'https://dl/mac.zip' },
    { name: 'Readest-0.12.26-21.ipa', browser_download_url: 'https://dl/Readest-0.12.26-21.ipa' },
  ],
};

describe('fork release', () => {
  it('reads the latest release from the fork', async () => {
    const fetchFn = vi.fn(async (_url: string) => new Response(JSON.stringify(release)));
    const r = await fetchForkRelease(fetchFn);
    expect(fetchFn.mock.calls[0]![0]).toBe(FORK_LATEST_RELEASE_API);
    expect(FORK_LATEST_RELEASE_API).toBe(
      'https://api.github.com/repos/Nina-17/readest/releases/latest',
    );
    expect(r).toEqual({
      version: '0.12.26-21',
      date: '2026-12-16T10:00:00Z',
      body: release.body,
      pageUrl: release.html_url,
      ipaUrl: 'https://dl/Readest-0.12.26-21.ipa',
    });
  });

  it('fails when GitHub does not answer', async () => {
    const fetchFn = vi.fn(async (_url: string) => new Response('', { status: 403 }));
    await expect(fetchForkRelease(fetchFn)).rejects.toThrow();
  });

  it('compares build numbers numerically and across upstream versions', () => {
    expect(isForkReleaseNewer('0.12.26-21', '0.12.26-20')).toBe(true);
    expect(isForkReleaseNewer('0.12.26-100', '0.12.26-99')).toBe(true);
    expect(isForkReleaseNewer('0.12.27-1', '0.12.26-30')).toBe(true);
    expect(isForkReleaseNewer('0.12.26-20', '0.12.26-20')).toBe(false);
    expect(isForkReleaseNewer('0.12.26-19', '0.12.26-20')).toBe(false);
    expect(isForkReleaseNewer('not-a-version', '0.12.26-20')).toBe(false);
  });

  it('keeps only the bullet lines of the release notes', () => {
    expect(parseReleaseNotes(release.body)).toEqual(['Reading: faster', 'Sync: fonts']);
    expect(parseReleaseNotes('')).toEqual([]);
  });

  it('builds a SideStore install link with the IPA address encoded', () => {
    expect(sideStoreInstallUrl('https://dl/a b.ipa?x=1&y=2')).toBe(
      'sidestore://install?url=https%3A%2F%2Fdl%2Fa%20b.ipa%3Fx%3D1%26y%3D2',
    );
  });
});
