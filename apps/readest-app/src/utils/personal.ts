import { isSelfHosted } from '@/utils/access';

/**
 * Personal fork (Nina-17/readest): hide entry points that exist only for the
 * official Readest account and cloud (sign-in, Premium, Readest Cloud, share
 * links, download prompts, telemetry consent). Self-hosted builds have no
 * account server, so the switch follows SELF_HOSTED.
 * See docs/design/2026-12-15-personal-fork.md (D-03, D-04).
 */
export const hideOfficialServices = (): boolean => isSelfHosted();
