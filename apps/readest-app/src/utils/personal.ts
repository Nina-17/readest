import { isWebAppPlatform } from '@/services/environment';
import { isSelfHosted } from '@/utils/access';

/**
 * Personal fork (Nina-17/readest): hide entry points that exist only for the
 * official Readest service (Premium, share links, Send to Readest, download
 * prompts, telemetry consent). The switch follows SELF_HOSTED.
 * See docs/design/2026-12-15-personal-fork.md (D-03, D-04, D-15).
 */
export const hideOfficialServices = (): boolean => isSelfHosted();

/**
 * Sign-in and Readest Cloud stay on the apps, which sync reading stats with the
 * official account (D-13). The self-hosted web build would send them to its
 * own server, so it hides them (D-14).
 */
export const hideOfficialAccount = (): boolean => isSelfHosted() && isWebAppPlatform();

/** Shown on the Account page in place of the account name and the plan name. */
export const PERSONAL_NAME = 'Nina';
export const PERSONAL_SIGNATURE = "Nina's Readest";

/** The red of the avatar's outline, with white text (4.5:1 contrast). */
export const PERSONAL_BADGE_COLOR = 'not-eink:bg-[#e42a1a] not-eink:text-white eink-bordered';

/** The fork's GitHub repository: the app checks its releases for updates. */
export const FORK_REPO = 'Nina-17/readest';
