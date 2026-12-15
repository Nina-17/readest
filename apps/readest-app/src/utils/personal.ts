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

/** Shown on the Account page in place of the official plan name. */
export const PERSONAL_SIGNATURE = "Nina's Readest";
