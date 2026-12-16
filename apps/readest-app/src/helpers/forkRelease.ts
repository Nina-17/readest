import semver from 'semver';
import { FORK_REPO } from '@/utils/personal';

/**
 * Personal fork: updates come from the fork's own GitHub releases, tagged with
 * the build number (e.g. 0.12.26-21). iOS installs the release's IPA through
 * SideStore; macOS uses the Tauri updater with the fork's latest.json.
 * See docs/design/2026-12-15-personal-fork.md.
 */
export const FORK_LATEST_RELEASE_API = `https://api.github.com/repos/${FORK_REPO}/releases/latest`;

export interface ForkRelease {
  version: string;
  date: string;
  body: string;
  pageUrl: string;
  ipaUrl?: string;
}

interface GitHubRelease {
  tag_name: string;
  html_url: string;
  published_at: string;
  body: string | null;
  assets: { name: string; browser_download_url: string }[];
}

type FetchFn = (url: string, init?: RequestInit) => Promise<Response>;

export const fetchForkRelease = async (fetchFn: FetchFn): Promise<ForkRelease> => {
  const res = await fetchFn(FORK_LATEST_RELEASE_API, {
    headers: { Accept: 'application/vnd.github+json' },
  });
  if (!res.ok) throw new Error(`Failed to fetch the latest release: ${res.status}`);
  const data = (await res.json()) as GitHubRelease;
  return {
    version: data.tag_name,
    date: data.published_at,
    body: data.body ?? '',
    pageUrl: data.html_url,
    ipaUrl: data.assets.find((a) => a.name.endsWith('.ipa'))?.browser_download_url,
  };
};

export const isForkReleaseNewer = (candidate: string, current: string): boolean =>
  !!semver.valid(candidate) && !!semver.valid(current) && semver.gt(candidate, current);

/** The bullet lines of a release body, as plain notes. */
export const parseReleaseNotes = (body: string): string[] =>
  body
    .split('\n')
    .map((line) => line.match(/^\s*[*-]\s+(.+)$/)?.[1]?.trim())
    .filter((note): note is string => !!note);

export const sideStoreInstallUrl = (ipaUrl: string): string =>
  `sidestore://install?url=${encodeURIComponent(ipaUrl)}`;
