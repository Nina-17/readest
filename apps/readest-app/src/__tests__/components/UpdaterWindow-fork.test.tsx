// @vitest-environment happy-dom
/**
 * UpdaterContent in the personal fork: updates come from the fork's GitHub
 * releases. iOS links to SideStore with the release's IPA; macOS keeps the
 * Tauri download-and-install flow. The notes come from the release body, never
 * the official changelog. See docs/design/2026-12-15-personal-fork.md.
 */
import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { render, screen, cleanup, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';

const { mockTauriFetch, mockCheck } = vi.hoisted(() => ({
  mockTauriFetch: vi.fn(),
  mockCheck: vi.fn(),
}));

let mockOS = 'ios';

vi.mock('@/utils/misc', async () => ({
  ...(await vi.importActual<typeof import('@/utils/misc')>('@/utils/misc')),
  getLocale: () => 'en',
}));
vi.mock('@/hooks/useTranslation', () => ({
  useTranslation: () => (s: string, vars?: Record<string, unknown>) =>
    vars ? s.replace(/\{\{(\w+)\}\}/g, (_match, key: string) => String(vars[key])) : s,
}));
vi.mock('@/hooks/useTranslator', () => ({
  useTranslator: () => ({ translate: vi.fn(), translator: null, translators: [], loading: false }),
}));
vi.mock('next/navigation', () => ({ useSearchParams: () => ({ get: () => null }) }));
vi.mock('@/context/EnvContext', () => ({
  useEnv: () => ({
    appService: {
      hasUpdater: true,
      isIOSApp: mockOS === 'ios',
      isMacOSApp: mockOS === 'macos',
      isAndroidApp: false,
    },
  }),
}));
vi.mock('@/services/environment', () => ({
  isTauriAppPlatform: () => true,
  isWebAppPlatform: () => false,
}));
vi.mock('@/utils/version', async () => {
  const actual = await vi.importActual<typeof import('@/utils/version')>('@/utils/version');
  return { ...actual, getAppVersion: () => '0.12.26-20' };
});
vi.mock('@/helpers/updater', () => ({
  setLastShownReleaseNotesVersion: vi.fn(),
  getAndroidPlatformKey: vi.fn(),
}));
vi.mock('@tauri-apps/plugin-os', () => ({ type: () => mockOS, arch: () => 'aarch64' }));
vi.mock('@tauri-apps/plugin-updater', () => ({ check: mockCheck, Update: class {} }));
vi.mock('@tauri-apps/plugin-process', () => ({ relaunch: vi.fn(), exit: vi.fn() }));
vi.mock('@tauri-apps/plugin-http', () => ({ fetch: mockTauriFetch }));
vi.mock('@tauri-apps/plugin-shell', () => ({ Command: { create: vi.fn() } }));
vi.mock('@tauri-apps/api/core', () => ({ invoke: vi.fn() }));
vi.mock('@tauri-apps/api/path', () => ({ desktopDir: vi.fn(), join: vi.fn() }));
vi.mock('@/utils/transfer', () => ({ tauriDownload: vi.fn() }));
vi.mock('@/utils/bridge', () => ({
  installPackage: vi.fn(),
  verifyUpdateSignature: vi.fn(),
  installNightlyUpdate: vi.fn(),
}));
vi.mock('next/image', () => ({ default: () => null }));
vi.mock('@/components/Link', () => ({
  default: ({
    href,
    children,
    className,
  }: {
    href: string;
    children: ReactNode;
    className?: string;
  }) => (
    <a href={href} className={className}>
      {children}
    </a>
  ),
}));

import { UpdaterContent } from '@/components/UpdaterWindow';

const IPA =
  'https://github.com/Nina-17/readest/releases/download/0.12.26-21/Readest-0.12.26-21.ipa';

beforeEach(() => {
  vi.stubEnv('NEXT_PUBLIC_SELF_HOSTED', 'true');
  mockOS = 'ios';
  mockTauriFetch.mockReset();
  mockCheck.mockReset();
  window.fetch = vi.fn() as unknown as typeof fetch;
  mockTauriFetch.mockResolvedValue(
    new Response(
      JSON.stringify({
        tag_name: '0.12.26-21',
        html_url: 'https://github.com/Nina-17/readest/releases/tag/0.12.26-21',
        published_at: '2026-12-16T10:00:00Z',
        body: '## Highlights\n* Reading: faster\n\n**Full Changelog**: https://x',
        assets: [{ name: 'Readest-0.12.26-21.ipa', browser_download_url: IPA }],
      }),
    ),
  );
});

afterEach(() => {
  cleanup();
  vi.unstubAllEnvs();
});

describe('UpdaterContent — personal fork', () => {
  it('on iOS links to SideStore with the release IPA and to the release page', async () => {
    render(<UpdaterContent latestVersion='0.12.26-21' />);

    const install = await screen.findByRole('link', { name: 'Install with SideStore' });
    expect(install.getAttribute('href')).toBe(`sidestore://install?url=${encodeURIComponent(IPA)}`);
    expect(screen.getByRole('link', { name: 'Open Release Page' }).getAttribute('href')).toBe(
      'https://github.com/Nina-17/readest/releases/tag/0.12.26-21',
    );
    expect(screen.queryByText('DOWNLOAD & INSTALL')).toBeNull();
    await waitFor(() => expect(screen.getByText('Reading: faster')).toBeTruthy());
    expect(window.fetch).not.toHaveBeenCalled();
  });

  it('on macOS shows the release notes of the fork update, not the official changelog', async () => {
    mockOS = 'macos';
    mockCheck.mockResolvedValue({
      currentVersion: '0.12.26-20',
      version: '0.12.26-21',
      date: '2026-12-16T10:00:00Z',
      body: '* Sync: fonts',
      downloadAndInstall: vi.fn(),
    });
    render(<UpdaterContent latestVersion='0.12.26-21' />);

    await waitFor(() => expect(screen.getByText('Sync: fonts')).toBeTruthy());
    expect(screen.getByText('DOWNLOAD & INSTALL')).toBeTruthy();
    expect(window.fetch).not.toHaveBeenCalled();
    expect(mockTauriFetch).not.toHaveBeenCalled();
  });
});
